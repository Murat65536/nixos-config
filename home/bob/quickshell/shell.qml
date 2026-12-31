//@ pragma Env QT_QUICK_BACKEND = software
// The volume and brightness popup. Edits apply when saved.
// Drawing it without the graphics card uses less memory.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland

ShellRoot {
  id: root

  property string icon
  property int percent
  property bool muted
  property string screen // Empty means every screen.
  property bool shown

  function show(icon, percent, muted, screen = "") {
    root.icon = icon;
    root.percent = percent;
    root.muted = muted;
    root.screen = screen;
    root.shown = true;
    hide.restart();
  }

  Timer {
    id: hide
    interval: 1000
    onTriggered: root.shown = false
  }

  // Volume

  readonly property PwNode speaker: Pipewire.defaultAudioSink
  readonly property PwNode microphone: Pipewire.defaultAudioSource

  // Connecting or switching devices also sets their volume, which isn't worth a popup.
  onSpeakerChanged: settling.restart()
  onMicrophoneChanged: settling.restart()
  Timer {
    id: settling
    interval: 1000
    running: true
  }

  // Quickshell only follows the volume of the devices listed here.
  PwObjectTracker {
    objects: [root.speaker, root.microphone]
  }

  function speakerPercent() {
    return Math.round(root.speaker.audio.volume * 100);
  }

  function showSpeaker(percent = root.speakerPercent()) {
    const muted = root.speaker.audio.muted;
    const icon = muted || percent === 0 ? "󰝟" : percent <= 33 ? "󰕿" : percent <= 66 ? "󰖀" : "󰕾";
    if (!settling.running)
      show(icon, percent, muted);
  }

  Connections {
    target: root.speaker?.audio ?? null
    function onVolumesChanged() {
      if (root.speakerPercent() !== headset.percent)
        changedHere.restart();
      root.showSpeaker();
    }
    function onMutedChanged() {
      root.showSpeaker();
    }
  }

  // PipeWire waits until 200 ms after the last press of a Bluetooth headset's volume buttons,
  // so this listens to the headset directly.
  Process {
    id: headset
    property int percent: -1
    running: true
    command: ["gdbus", "monitor", "--system", "--dest", "org.bluez"]
    stdout: SplitParser {
      onRead: line => {
        const volume = line.match(/MediaTransport1.*'Volume': <uint16 (\d+)>/)?.[1];
        if (!volume || changedHere.running || !root.speaker?.audio || !root.speaker.name.startsWith("bluez"))
          return;
        percent = Math.round(100 * volume / 127);
        root.showSpeaker(percent);
      }
    }
  }

  // The light on the mute key. On its own it only follows the laptop's speakers, so this makes
  // it follow whichever output is in use.
  readonly property bool speakerMuted: root.speaker?.audio?.muted ?? false
  onSpeakerMutedChanged: setMuteLight()
  Component.onCompleted: setMuteLight() // Turning the light off also stops it following the speakers.

  function setMuteLight() {
    Quickshell.execDetached(["brightnessctl", "--quiet", "--class=leds", "--device=hda::mute", "set", root.speakerMuted ? "1" : "0"]);
  }

  // The headset also repeats changes made on this computer, a little late. Showing those would
  // make the number jump back.
  Timer {
    id: changedHere
    interval: 500
  }

  // Apps adjust the microphone's volume by themselves, so only muting it shows the popup.
  Connections {
    target: root.microphone?.audio ?? null
    function onMutedChanged() {
      const audio = root.microphone.audio;
      if (!settling.running)
        root.show(audio.muted ? "󰍭" : "󰍬", Math.round(audio.volume * 100), audio.muted);
    }
  }

  // Brightness, of the screen that has the focus

  // The keys run `qs ipc call brightness up` and `down`.
  IpcHandler {
    target: "brightness"
    function up(): void {
      niri.changeBrightness(5);
    }
    function down(): void {
      niri.changeBrightness(-5);
    }
  }

  Socket {
    id: niri
    property var steps: []

    function changeBrightness(step) {
      steps.push(step);
      write('"FocusedOutput"\n');
      flush();
    }

    path: Quickshell.env("NIRI_SOCKET")
    connected: true
    parser: SplitParser {
      onRead: line => {
        const screen = JSON.parse(line).Ok?.FocusedOutput?.name;
        const step = niri.steps.shift();
        if (root.isLaptop(screen))
          Quickshell.execDetached(["brightnessctl", "--class=backlight", "--min-value=655", "set", Math.abs(step) + (step > 0 ? "%+" : "%-")]);
        else
          monitors.instances.find(monitor => monitor.name === screen)?.change(step);
      }
    }
  }

  function isLaptop(screen) {
    return screen?.startsWith("eDP") ?? false;
  }

  // The laptop's own screen: the popup follows the backlight's file.
  property string backlight
  Process {
    running: true
    command: ["/bin/sh", "-c", "set -- /sys/class/backlight/*; echo $1"]
    stdout: StdioCollector {
      onStreamFinished: root.backlight = text.trim()
    }
  }

  FileView {
    id: maxBrightness
    path: root.backlight && root.backlight + "/max_brightness"
  }

  FileView {
    path: root.backlight && root.backlight + "/brightness"
    watchChanges: true
    blockAllReads: true
    onFileChanged: {
      reload();
      const laptop = Quickshell.screens.find(screen => root.isLaptop(screen.name));
      root.show("󰃠", Math.round(100 * text() / maxBrightness.text()), false, laptop?.name);
    }
  }

  // External monitors take commands over the display cable. That's slow, so the popup doesn't
  // wait for them, and quick presses are sent as one change.
  Variants {
    id: monitors
    model: Quickshell.screens.filter(screen => !root.isLaptop(screen.name))

    Scope {
      id: monitor
      required property var modelData
      readonly property string name: modelData.name
      property int brightness: -1 // Until the monitor has answered.
      property int sent: -1
      property int max

      function change(step) {
        if (brightness < 0) {
          read.running = true;
          return;
        }
        brightness = Math.max(1, Math.min(100, brightness + step));
        root.show("󰃠", brightness, false, name);
        send();
      }

      function send() {
        if (write.running || sent === brightness)
          return;
        sent = brightness;
        write.command = ddcutil("--noverify", "setvcp", "10", Math.round(brightness * max / 100));
        write.running = true;
      }

      function ddcutil(...args) {
        const script = `cd /sys/class/drm/card*-"$1" && shift &&
          bus=$(ls -d i2c-* 2>/dev/null || readlink -f ddc) &&
          exec ddcutil --bus "\${bus##*-}" --sleep-multiplier 0.1 --skip-ddc-checks "$@"`;
        return ["/bin/sh", "-c", script, "sh", name, ...args.map(String)];
      }

      Process {
        id: read
        running: true
        command: monitor.ddcutil("getvcp", "10", "--brief")
        stdout: StdioCollector {
          onStreamFinished: {
            // Such as "VCP 10 C 16 100"
            const reply = text.trim().split(" ");
            if (reply.length !== 5)
              return;
            monitor.max = Number(reply[4]);
            monitor.brightness = monitor.sent = Math.round(100 * reply[3] / reply[4]);
          }
        }
      }

      Process {
        id: write
        onExited: monitor.send()
      }
    }
  }

  // Look

  Variants {
    model: Quickshell.screens

    PanelWindow {
      required property var modelData
      screen: modelData
      visible: root.shown && (!root.screen || root.screen === modelData.name)
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "osd"
      exclusionMode: ExclusionMode.Ignore
      mask: Region {} // Clicks go through it.

      anchors.bottom: true
      margins.bottom: screen.height * 0.13
      implicitWidth: 276
      implicitHeight: 68

      Rectangle {
        anchors.fill: parent
        color: "#1e1e2e"
        border.width: 2
        border.color: "#cba6f7"

        Row {
          anchors.centerIn: parent
          spacing: 12

          Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            horizontalAlignment: Text.AlignHCenter
            text: root.icon
            color: "#cba6f7"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 32
          }

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 150
            height: 6
            color: "#45475a"

            Rectangle {
              width: root.muted ? 0 : parent.width * Math.min(root.percent, 100) / 100
              height: parent.height
              color: "#cba6f7"
            }
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            horizontalAlignment: Text.AlignRight
            text: root.percent + "%"
            color: "#cdd6f4"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 16
          }
        }
      }
    }
  }
}
