"""Persistent state for the Linux Cync room-light bridge."""

import json
import os
import stat
from dataclasses import asdict, dataclass
from datetime import datetime, timedelta
from pathlib import Path


DATA_DIR = Path(os.getenv("XDG_STATE_HOME", Path.home() / ".local/state")) / "cync-lights"
MESH_FILE = DATA_DIR / "mesh.json"
STATE_FILE = DATA_DIR / "state.json"
WAKE_FILE = DATA_DIR / "wake.json"

VALID_CURVES = {"smooth", "linear", "late", "early", "custom"}


@dataclass
class RuntimeState:
    brightness: int = 100
    day_kelvin: int = 6500
    night_kelvin: int = 2000
    curve: str = "smooth"
    custom_formula: str = "t"
    morning: str = "07:00"
    kelvin: int | None = None
    bulb_kelvin: int | None = None
    lights_on: bool = True
    wake_at: datetime | None = None

    def public(self, online=False):
        return {
            "online": online,
            "lights_on": self.lights_on,
            "wake_at": self.wake_at.isoformat() if self.wake_at else None,
            "kelvin": self.bulb_kelvin or self.kelvin,
            "dms_kelvin": self.kelvin,
            "brightness": self.brightness,
            "day_kelvin": self.day_kelvin,
            "night_kelvin": self.night_kelvin,
            "curve": self.curve,
        }


def validate_settings(data):
    try:
        brightness = round(float(data["brightness"]))
        if "day_kelvin" in data and "night_kelvin" in data:
            day_kelvin = round(float(data["day_kelvin"]))
            night_kelvin = round(float(data["night_kelvin"]))
            curve = str(data.get("curve", data.get("transitionFunction", "smooth")))
            custom_formula = str(data.get("custom_formula", data.get("customFormula", "t")))
        elif "dayKelvin" in data and "nightKelvin" in data:
            day_kelvin = round(float(data["dayKelvin"]))
            night_kelvin = round(float(data["nightKelvin"]))
            curve = str(data.get("transitionFunction", data.get("curve", "smooth")))
            custom_formula = str(data.get("customFormula", data.get("custom_formula", "t")))
        elif "warmth" in data:
            warmth = round(float(data["warmth"]))
            day_kelvin = round(min(max(6500 - warmth, 2000), 6500))
            night_kelvin = 2000
            curve = "smooth"
            custom_formula = "t"
        else:
            day_kelvin = 6500
            night_kelvin = 2000
            curve = "smooth"
            custom_formula = "t"
        morning = datetime.strptime(data.get("morning", "07:00"), "%H:%M").strftime("%H:%M")
    except (KeyError, TypeError, ValueError, OverflowError) as error:
        raise ValueError("brightness, day/night kelvin, or morning time is invalid") from error

    if not 0 <= brightness <= 100:
        raise ValueError("brightness must be 0-100")
    if not 2000 <= day_kelvin <= 6500 or not 2000 <= night_kelvin <= 6500:
        raise ValueError("day_kelvin and night_kelvin must be 2000 to 6500")
    if curve not in VALID_CURVES:
        raise ValueError(f"curve must be one of {sorted(VALID_CURVES)}")
    return brightness, day_kelvin, night_kelvin, curve, custom_formula, morning


def next_morning(morning, now=None):
    now = now or datetime.now().astimezone()
    hour, minute = map(int, morning.split(":"))
    wake_at = now.replace(hour=hour, minute=minute, second=0, microsecond=0)
    return wake_at + timedelta(days=1) if wake_at <= now else wake_at


def _parse_datetime(value):
    if not value:
        return None
    parsed = datetime.fromisoformat(value)
    return parsed.astimezone() if parsed.tzinfo is None else parsed


def load_state():
    try:
        data = json.loads(STATE_FILE.read_text(encoding="utf-8"))
        brightness, day_kelvin, night_kelvin, curve, custom_formula, morning = validate_settings(data)
        kelvin = data.get("kelvin")
        kelvin = round(float(kelvin)) if kelvin is not None else None
        bulb_kelvin = data.get("bulb_kelvin")
        bulb_kelvin = round(float(bulb_kelvin)) if bulb_kelvin is not None else None
        wake_at = _parse_datetime(data.get("wake_at"))
        lights_on = bool(data.get("lights_on", not wake_at))
        return RuntimeState(
            brightness,
            day_kelvin,
            night_kelvin,
            curve,
            custom_formula,
            morning,
            kelvin,
            bulb_kelvin,
            lights_on,
            wake_at,
        )
    except (OSError, json.JSONDecodeError, TypeError, ValueError, OverflowError):
        return RuntimeState()


def save_state(current):
    payload = asdict(current)
    payload["wake_at"] = current.wake_at.isoformat() if current.wake_at else None
    _atomic_json(STATE_FILE, payload)


def save_wake_deadline(wake_at):
    payload = {"wake_at": wake_at.isoformat() if wake_at else None}
    _atomic_json(WAKE_FILE, payload)


def load_meshes():
    try:
        meshes = json.loads(MESH_FILE.read_text(encoding="utf-8"))
        if not isinstance(meshes, list) or not meshes:
            raise ValueError("empty mesh cache")
        for mesh in meshes:
            if not isinstance(mesh, dict) or not {"mac", "access_key", "bulbs"} <= mesh.keys():
                raise ValueError("invalid mesh cache")
            if not isinstance(mesh["bulbs"], list) or not mesh["bulbs"]:
                raise ValueError("invalid bulb cache")
            for bulb in mesh["bulbs"]:
                if not isinstance(bulb, dict) or not {"id", "mac"} <= bulb.keys():
                    raise ValueError("invalid bulb cache")
        return meshes
    except (OSError, json.JSONDecodeError, TypeError, ValueError):
        return None


def save_meshes(meshes):
    if not meshes:
        raise ValueError("empty mesh cache")
    _atomic_json(MESH_FILE, meshes)


def _atomic_json(path, payload):
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    DATA_DIR.chmod(stat.S_IRWXU)
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(payload, separators=(",", ":")) + "\n", encoding="utf-8")
    temporary.chmod(stat.S_IRUSR | stat.S_IWUSR)
    temporary.replace(path)
