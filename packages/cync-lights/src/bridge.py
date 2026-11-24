"""Linux/DMS-native HTTP bridge for a Cync Bluetooth light mesh."""

import asyncio
import json
import math
import os
import signal
from contextlib import suppress
from datetime import datetime
from pathlib import Path

from aiohttp import web

from cync_ble import CyncBluetoothError, CyncBluetoothMesh
from state import (
    RuntimeState,
    load_meshes,
    load_state,
    next_morning,
    save_state,
    save_wake_deadline,
    validate_settings,
)


HOST = "127.0.0.1"
PORT = int(os.getenv("CYNC_PORT", "8760"))
WARM_KELVIN = 2000
COOL_KELVIN = 6500
WAKE_ACK_FILE = Path("/run/cync-lights-wake.ack")
WAKE_ACK_TIMEOUT = 10
# CYNC_SYSTEM_WAKE=0 on an always-on host (schoolpi): no RTC wake timer to
# confirm, since the bridge's own wake loop is always running.
SYSTEM_WAKE = os.getenv("CYNC_SYSTEM_WAKE", "1") != "0"


def kelvin_to_cync(kelvin):
    kelvin = min(max(kelvin, WARM_KELVIN), COOL_KELVIN)
    return round(1 + (kelvin - WARM_KELVIN) * 99 / (COOL_KELVIN - WARM_KELVIN))


def validate_kelvin(value):
    try:
        value = round(float(value))
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("kelvin must be a number") from error
    if not math.isfinite(value) or not 1000 <= value <= 10000:
        raise ValueError("kelvin must be between 1000 and 10000")
    return value


def evaluate_curve(curve, custom_formula, t):
    t = min(max(float(t), 0.0), 1.0)
    if curve == "linear":
        return t
    elif curve == "smooth":
        return t * t * (3.0 - 2.0 * t)
    elif curve == "late":
        return t * t
    elif curve == "early":
        return math.sqrt(t)
    elif curve == "custom" and custom_formula:
        try:
            allowed_globals = {"__builtins__": None}
            allowed_locals = {
                "t": t,
                "math": math,
                "sin": math.sin,
                "cos": math.cos,
                "pi": math.pi,
                "sqrt": math.sqrt,
                "pow": pow,
                "min": min,
                "max": max,
            }
            res = float(eval(custom_formula, allowed_globals, allowed_locals))
            return min(max(res, 0.0), 1.0)
        except Exception:
            return t
    return t * t * (3.0 - 2.0 * t)


def calculate_bulb_kelvin(
    dms_kelvin,
    day_kelvin,
    night_kelvin,
    curve="smooth",
    custom_formula="t",
    dms_high=6000,
    dms_low=1000,
):
    try:
        dms_high = float(dms_high)
        dms_low = float(dms_low)
    except (TypeError, ValueError):
        dms_high, dms_low = 6000.0, 1000.0

    if dms_high <= dms_low:
        t = 0.0
    else:
        t = (dms_high - dms_kelvin) / (dms_high - dms_low)
    t = min(max(t, 0.0), 1.0)
    progress = evaluate_curve(curve, custom_formula, t)
    target = day_kelvin + (night_kelvin - day_kelvin) * progress
    return round(min(max(target, WARM_KELVIN), COOL_KELVIN))


class RoomLights:
    def __init__(self, meshes, current=None):
        self.current = current or RuntimeState()
        self.targets = [
            (
                CyncBluetoothMesh(
                    [bulb["mac"] for bulb in mesh["bulbs"]], mesh["mac"], mesh["access_key"]
                ),
                mesh["bulbs"],
            )
            for mesh in meshes
        ]
        self.lock = asyncio.Lock()
        self.wake_task = None
        self.last_applied = None
        self.last_connect_fail = 0.0
        self.connect_cooldown = 15.0

    @property
    def online(self):
        if self.current.wake_at:
            return True
        return bool(self.targets) and all(transport.connected for transport, _bulbs in self.targets)

    def status(self):
        return self.current.public(self.online)

    async def sync(self, kelvin, dms_high=6000, dms_low=1000, raise_on_error=False):
        kelvin = validate_kelvin(kelvin)
        bulb_temp = calculate_bulb_kelvin(
            kelvin,
            self.current.day_kelvin,
            self.current.night_kelvin,
            self.current.curve,
            self.current.custom_formula,
            dms_high=dms_high,
            dms_low=dms_low,
        )
        desired = (
            kelvin,
            bulb_temp,
            self.current.brightness,
            self.current.day_kelvin,
            self.current.night_kelvin,
            self.current.curve,
            self.current.custom_formula,
        )
        if desired == self.last_applied and self.online and self.current.lights_on:
            return
        self.current.kelvin = kelvin
        self.current.bulb_kelvin = bulb_temp
        save_state(self.current)
        if not self.current.lights_on or self.current.wake_at:
            return
        temperature = kelvin_to_cync(bulb_temp)
        async with self.lock:
            for transport, bulbs in self.targets:
                try:
                    await self._apply(transport, bulbs, temperature, self.current.brightness)
                except CyncBluetoothError as error:
                    self.last_applied = None
                    if raise_on_error:
                        raise
                    print(f"DMS sync deferred (mesh offline): {error}", flush=True)
                    return
        self.last_applied = desired
        print(
            f"DMS: {self.current.kelvin}K -> {bulb_temp}K, "
            f"{self.current.brightness}% brightness ({self.current.curve})",
            flush=True,
        )

    async def update_settings(self, data):
        brightness, day_kelvin, night_kelvin, curve, custom_formula, morning = validate_settings(data)
        changed = (brightness, day_kelvin, night_kelvin, curve, custom_formula, morning) != (
            self.current.brightness,
            self.current.day_kelvin,
            self.current.night_kelvin,
            self.current.curve,
            self.current.custom_formula,
            self.current.morning,
        )
        if not changed:
            return
        self.current.brightness = brightness
        self.current.day_kelvin = day_kelvin
        self.current.night_kelvin = night_kelvin
        self.current.curve = curve
        self.current.custom_formula = custom_formula
        self.current.morning = morning
        if self.current.wake_at:
            self.current.wake_at = next_morning(morning)
            save_wake_deadline(self.current.wake_at)
            self._schedule_wake()
        save_state(self.current)
        if self.current.kelvin is not None and self.current.lights_on:
            await self.sync(self.current.kelvin)

    async def turn_off_until_morning(self):
        wake_at = next_morning(self.current.morning)
        previous_wake = self.current.wake_at
        self.current.wake_at = wake_at
        save_state(self.current)
        save_wake_deadline(wake_at)
        self._schedule_wake()
        try:
            await self._wait_for_wake_ack(wake_at)
        except CyncBluetoothError:
            self.current.wake_at = previous_wake
            save_state(self.current)
            save_wake_deadline(previous_wake)
            if previous_wake:
                self._schedule_wake()
            else:
                self._cancel_wake_task()
            print(
                "System wake timer was not verified; leaving the lights on.",
                flush=True,
            )
            raise

        print(f"System wake timer armed for {wake_at.isoformat()}.", flush=True)
        try:
            await self._set_power(False)
        except CyncBluetoothError:
            self.current.lights_on = False
            save_state(self.current)
            print(
                "Bluetooth shutdown was incomplete; the morning wake remains armed.",
                flush=True,
            )
            raise
        self.current.lights_on = False
        save_state(self.current)
        print("Lights are off; the morning wake remains armed.", flush=True)

    async def wake(self, only_if_due=False):
        if only_if_due and (
            not self.current.wake_at or self.current.wake_at > datetime.now().astimezone()
        ):
            return
        await self._set_power(True)
        self.current.lights_on = True
        self.current.wake_at = None
        self.last_applied = None
        save_state(self.current)
        save_wake_deadline(None)
        self._cancel_wake_task()
        if self.current.kelvin is not None:
            await self.sync(self.current.kelvin)

    async def restore(self):
        if self.current.wake_at:
            if self.current.wake_at <= datetime.now().astimezone():
                await self.wake()
            else:
                self.current.lights_on = False
                self._schedule_wake()
        elif self.current.lights_on and self.current.kelvin is not None:
            await self.sync(self.current.kelvin, raise_on_error=True)

    async def _set_power(self, is_on):
        async with self.lock:
            for transport, bulbs in self.targets:
                await self._apply(transport, bulbs, power=is_on, force=True)

    async def _wait_for_wake_ack(self, wake_at):
        if not SYSTEM_WAKE:
            return
        expected = wake_at.isoformat()
        deadline = asyncio.get_running_loop().time() + WAKE_ACK_TIMEOUT
        while asyncio.get_running_loop().time() < deadline:
            try:
                if WAKE_ACK_FILE.read_text(encoding="utf-8").strip() == expected:
                    return
            except OSError:
                pass
            await asyncio.sleep(0.1)
        raise CyncBluetoothError(
            "system wake timer could not be verified; lights were left on"
        )

    async def _apply(
        self,
        transport,
        bulbs,
        temperature=None,
        brightness=None,
        power=None,
        force=False,
    ):
        last_error = None
        for _attempt in range(2):
            try:
                if not transport.connected:
                    now = asyncio.get_running_loop().time()
                    if not force and (now - self.last_connect_fail < self.connect_cooldown):
                        raise CyncBluetoothError("Bluetooth connection cooldown active")
                    try:
                        address = await transport.connect()
                        self.last_connect_fail = 0.0
                        print(f"Connected to Cync mesh through {address}.", flush=True)
                    except Exception:
                        self.last_connect_fail = asyncio.get_running_loop().time()
                        raise
                for bulb in bulbs:
                    if power is None:
                        await transport.set_temperature(bulb["id"], temperature)
                        await asyncio.sleep(0.05)
                        await transport.set_brightness(bulb["id"], brightness)
                    else:
                        await transport.set_power(bulb["id"], power)
                return
            except Exception as error:
                last_error = error
                await transport.disconnect()
        raise CyncBluetoothError(str(last_error) or "Cync Bluetooth operation failed")

    def _schedule_wake(self):
        self._cancel_wake_task()
        self.wake_task = asyncio.create_task(self._wake_loop())

    def _cancel_wake_task(self):
        if self.wake_task and self.wake_task is not asyncio.current_task():
            self.wake_task.cancel()
        self.wake_task = None

    async def _wake_loop(self):
        while self.current.wake_at:
            delay = (self.current.wake_at - datetime.now().astimezone()).total_seconds()
            if delay > 0:
                await asyncio.sleep(min(delay, 30))
                continue
            try:
                await self.wake()
            except Exception as error:
                print(f"Morning wake retry: {error}", flush=True)
                await asyncio.sleep(60)

    async def close(self):
        self._cancel_wake_task()
        for transport, _bulbs in self.targets:
            with suppress(Exception):
                await transport.disconnect()


@web.middleware
async def errors(request, handler):
    try:
        return await handler(request)
    except (json.JSONDecodeError, KeyError, TypeError, ValueError) as error:
        raise web.HTTPBadRequest(text=str(error)) from error
    except CyncBluetoothError as error:
        print(
            f"Request {request.method} {request.path} failed: {error}",
            flush=True,
        )
        raise web.HTTPServiceUnavailable(text=str(error)) from error


def create_app(lights):
    async def status(_request):
        return web.json_response(lights.status())

    async def sync(request):
        data = await request.json()
        dms_high = data.get("dms_high", 6000)
        dms_low = data.get("dms_low", 1000)
        await lights.sync(data["kelvin"], dms_high=dms_high, dms_low=dms_low)
        return web.json_response(lights.status())

    async def settings(request):
        await lights.update_settings(await request.json())
        return web.json_response(lights.status())

    async def power(request):
        action = (await request.json())["action"]
        if action == "off_until_morning":
            await lights.turn_off_until_morning()
        elif action == "on":
            await lights.wake()
        elif action == "wake_if_due":
            await lights.wake(only_if_due=True)
        else:
            raise ValueError("unknown power action")
        return web.json_response(lights.status())

    app = web.Application(middlewares=[errors])
    app.router.add_get("/api/status", status)
    app.router.add_post("/api/sync", sync)
    app.router.add_post("/api/settings", settings)
    app.router.add_post("/api/power", power)
    return app


async def run():
    meshes = load_meshes()
    if meshes is None:
        raise SystemExit("No mesh credentials. Run ./setup-linux first.")

    current = load_state()
    save_state(current)
    save_wake_deadline(current.wake_at)
    lights = RoomLights(meshes, current)
    app = create_app(lights)
    runner = web.AppRunner(app, access_log=None)
    stop = asyncio.Event()
    loop = asyncio.get_running_loop()
    for signum in (signal.SIGINT, signal.SIGTERM):
        loop.add_signal_handler(signum, stop.set)

    await runner.setup()
    site = web.TCPSite(runner, HOST, PORT)
    await site.start()
    print(f"DMS room-light bridge listening on http://{HOST}:{PORT}/api", flush=True)

    async def restore_desired_state():
        try:
            await lights.restore()
        except CyncBluetoothError as error:
            print(f"Initial Bluetooth sync failed: {error}", flush=True)

    restore_task = asyncio.create_task(restore_desired_state())

    async def reconnect_when_available():
        backoff = 30
        while True:
            await asyncio.sleep(backoff)
            if lights.current.lights_on and lights.current.kelvin is not None and not lights.online:
                try:
                    await lights.sync(lights.current.kelvin, raise_on_error=True)
                    backoff = 30
                except CyncBluetoothError as error:
                    print(f"Bluetooth reconnect retry: {error}", flush=True)
                    backoff = min(backoff * 2, 300)
            else:
                backoff = 30

    reconnect_task = asyncio.create_task(reconnect_when_available())
    try:
        await stop.wait()
    finally:
        for task in (restore_task, reconnect_task):
            task.cancel()
            with suppress(asyncio.CancelledError, CyncBluetoothError):
                await task
        await runner.cleanup()
        with suppress(Exception):
            await lights.close()


if __name__ == "__main__":
    try:
        asyncio.run(run())
    except KeyboardInterrupt:
        pass
