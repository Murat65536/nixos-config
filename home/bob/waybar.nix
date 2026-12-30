# A bar that shows only while niri's overview is open. Its files are linked to
# this checkout; apply edits with `systemctl --user restart waybar`.
{ config, pkgs, ... }:

let
  link =
    file:
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/waybar/${file}";

  # A small menu under the right end of the bar, which closes when something else
  # is clicked. Reads the lines to show and prints the number of the chosen one,
  # counting from 0. `bar-menu password` asks for a password instead.
  barMenu = pkgs.writeShellApplication {
    name = "bar-menu";
    runtimeInputs = with pkgs; [
      fuzzel
      procps
    ];
    text = ''
      style=(--index --only-match --hide-prompt --minimal-lines)
      [ "''${1-}" = password ] && style=(--password --prompt-only="Password: ")

      # Only one fuzzel can be open, so wait for another one to close.
      pkill -x fuzzel || true
      while pgrep -x fuzzel > /dev/null; do sleep 0.02; done

      fuzzel --dmenu --keyboard-focus=on-demand --width=32 \
        --anchor=top-right --x-margin=8 --y-margin=40 "''${style[@]}" || {
        sleep 0.3 # still counts as open for the click that closed it
        exit 1
      }
    '';
  };

  # A command for an item in the bar. Clicking the item while its menu is open
  # only closes the menu: the second copy can't get the lock.
  barItem =
    name: runtimeInputs: text:
    pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = [
        barMenu
        pkgs.util-linux
      ]
      ++ runtimeInputs;
      text = ''
        exec 9> "$XDG_RUNTIME_DIR/${name}.lock"
        flock -n 9 || exit 0

      ''
      + text;
    };

  # Paired devices. Choosing one connects or disconnects it.
  bluetoothMenu = barItem "bluetooth-menu" [ pkgs.libnotify ] ''
    if [[ $(bluetoothctl show) == *"Powered: no"* ]]; then
      echo "  Turn on" | bar-menu && bluetoothctl power on
      exit
    fi

    mapfile -t devices < <(bluetoothctl devices Paired | cut -d" " -f2-)
    connected=$(bluetoothctl devices Connected)
    choice=$(
      {
        for device in "''${devices[@]}"; do
          address=''${device%% *}
          mark=" "
          battery=
          if [[ $connected == *"$address"* ]]; then
            mark="󰄬"
            [[ $(bluetoothctl info "$address") =~ Battery.*\(([0-9]+)\) ]] && battery="  ''${BASH_REMATCH[1]}%"
          fi
          echo "$mark ''${device#* }$battery"
        done
        echo "  Pair a new device"
        echo "  Turn off"
      } | bar-menu
    ) || exit 0
    exec 9>&- # connecting can take a while

    case $((choice - ''${#devices[@]})) in
      0) niri msg action close-overview && ghostty +new-window -e bluetui ;;
      1) bluetoothctl power off ;;
      *)
        address=''${devices[choice]%% *}
        name=''${devices[choice]#* }
        if [[ $connected == *"$address"* ]]; then
          bluetoothctl disconnect "$address"
        else
          timeout 20 bluetoothctl connect "$address" || notify-send "Couldn't connect to $name"
        fi
        ;;
    esac
  '';

  # Speakers and headphones, which each keep their own volume. Choosing one plays
  # the sound there.
  soundMenu = barItem "sound-menu" [ pkgs.jq ] ''
    # Lines such as "55 󰄬 Speaker  40%", with a check mark for the current one.
    mapfile -t outputs < <(pw-dump | jq -r '
      (first(.[].metadata[]? | select(.key == "default.audio.sink")).value.name // "") as $current
      | .[] | select(.info.props["media.class"]? == "Audio/Sink") | .id as $id
      | first(.info.params.Props[] | select(has("mute"))) as $sound | .info.props
      | (."device.profile.description" // ."node.description" | sub(" Output$"; "")) as $name
      | (if $sound.mute then "muted" else "\($sound.channelVolumes | max | cbrt * 100 | round)%" end) as $volume
      | "\($id) \(if ."node.name" == $current then "󰄬" else " " end) \($name)  \($volume)"
    ')

    mute="Mute"
    others=()
    for output in "''${outputs[@]}"; do
      case $output in
        *" 󰄬 "*"  muted") mute="Unmute" ;;
        *" 󰄬 "* | *"  muted") ;;
        *) others+=("''${output%% *}") ;;
      esac
    done
    actions=("  $mute")
    [ "''${#others[@]}" -gt 0 ] && actions+=("  Mute the others")

    choice=$(printf "%s\n" "''${outputs[@]#* }" "''${actions[@]}" | bar-menu) || exit 0
    case $((choice - ''${#outputs[@]})) in
      0) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
      1) for id in "''${others[@]}"; do wpctl set-mute "$id" 1; done ;;
      *) wpctl set-default "''${outputs[choice]%% *}" ;;
    esac
  '';

  # The strongest networks. Choosing one connects to it.
  wifiMenu = barItem "wifi-menu" [ pkgs.libnotify ] ''
    if [ "$(nmcli radio wifi)" = disabled ]; then
      echo "  Turn on" | bar-menu && nmcli radio wifi on
      exit
    fi

    # Lines such as "*:WPA2:name", with a star for the current network. If the
    # last scan is older than 30 seconds, this makes a new one, which takes a while.
    exec 8< <(
      exec 9>&-
      nmcli -t -e no -f IN-USE,SECURITY,SSID device wifi list --rescan auto |
        LC_ALL=C sort -s -r -k1.1,1.1 | # the current one first
        awk -F: '{ name = substr($0, length($1 $2) + 3) } name && !seen[name]++' | head -n 8
    )
    networks=()
    searching=
    if IFS= read -r -t 0.5 -u 8 first; then
      networks=("$first")
    elif [ $? -gt 128 ]; then
      # Closing this one cancels the whole menu.
      (echo "  Searching…" | bar-menu > /dev/null || true; kill $$) &
      searching=$!
    fi
    mapfile -t -u 8 -O "''${#networks[@]}" networks
    [ -n "$searching" ] && kill "$searching"

    choice=$(
      {
        for network in "''${networks[@]}"; do
          mark=" "
          [[ $network == "*"* ]] && mark="󰄬"
          echo "$mark ''${network#*:*:}"
        done
        echo "  More settings"
        echo "  Turn off"
      } | bar-menu
    ) || exit 0

    case $((choice - ''${#networks[@]})) in
      0) niri msg action close-overview && ghostty +new-window -e nmtui ;;
      1) nmcli radio wifi off ;;
      *)
        IFS=: read -r current security name <<< "''${networks[choice]}"
        [ "$current" = "*" ] && exit
        saved_networks() { nmcli -t -f UUID,TYPE connection show | sed -n "s/:802-11-wireless$//p"; }
        mapfile -t saved < <(saved_networks)
        new=true
        for id in "''${saved[@]}"; do
          [ "$(nmcli -e no -g 802-11-wireless.ssid connection show "$id")" = "$name" ] && new=false
        done
        password=()
        if $new && [ -n "$security" ]; then
          password=(password "$(bar-menu password)") || exit 0
        fi
        exec 9>&- # connecting can take a while

        if ! nmcli --wait 30 device wifi connect "$name" "''${password[@]}"; then
          notify-send "Couldn't connect to $name"
          # Forget a wrong password, to be asked again next time.
          if $new; then
            saved_networks | grep -vxF "$(printf "%s\n" "''${saved[@]}")" | xargs -r nmcli connection delete uuid
          fi
        fi
        ;;
    esac
  '';

  # The weather from Open-Meteo, for the night light's location rounded to about
  # 10 km. Prints nothing while offline, which hides it.
  weather = pkgs.writeShellApplication {
    name = "bar-weather";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      # shellcheck source=/dev/null
      source ~/.config/wlsunset/location
      printf -v place "latitude=%.1f&longitude=%.1f" "$LAT" "$LON"
      curl -sf --max-time 10 --retry 8 --retry-all-errors "https://api.open-meteo.com/v1/forecast?$place\
      &current=temperature_2m,apparent_temperature,weather_code,is_day\
      &daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max\
      &temperature_unit=fahrenheit&timezone=auto&forecast_days=2" | jq -c '
        def day($i): "\(.temperature_2m_min[$i] | round)–\(.temperature_2m_max[$i] | round)°  󰖗 \(.precipitation_probability_max[$i])%";
        .current as $now | $now.weather_code as $code
        | (if $code == 0 then ["󰖙", "󰖔", "Clear"]
          elif $code <= 2 then ["󰖕", "󰼱", "Partly cloudy"]
          elif $code == 3 then ["󰖐", "󰖐", "Cloudy"]
          elif $code <= 48 then ["󰖑", "󰖑", "Fog"]
          elif $code <= 67 then ["󰖗", "󰖗", "Rain"]
          elif $code <= 77 then ["󰖘", "󰖘", "Snow"]
          elif $code <= 82 then ["󰖗", "󰖗", "Showers"]
          elif $code <= 86 then ["󰖘", "󰖘", "Snow showers"]
          else ["󰖓", "󰖓", "Thunderstorm"] end) as [$day, $night, $sky]
        | {
            text: "\(if $now.is_day == 1 then $day else $night end) \($now.temperature_2m | round)°",
            tooltip: "\($sky), feels like \($now.apparent_temperature | round)°\nToday     \(.daily | day(0))\nTomorrow  \(.daily | day(1))"
          }'
    '';
  };

  overviewBar = pkgs.writeShellApplication {
    name = "overview-bar";
    runtimeInputs = with pkgs; [
      bluetoothMenu
      jq
      soundMenu
      waybar
      weather
      wifiMenu
    ];
    text = ''
      # A signal that arrives before waybar is ready would kill it, so ignore them until then.
      (trap "" USR1 USR2 && exec waybar) &
      bar=$!
      trap 'kill "$bar"' EXIT

      niri msg --json event-stream |
        jq --unbuffered 'select(.OverviewOpenedOrClosed).OverviewOpenedOrClosed.is_open' |
        while read -r open; do
          if [ "$open" = true ]; then
            kill -USR1 "$bar"
          else
            kill -USR2 "$bar"
          fi
        done
    '';
  };
in
{
  home.packages = [ pkgs.bluetui ]; # opens from the Bluetooth menu to pair devices

  xdg.configFile."waybar/config.jsonc".source = link "config.jsonc";
  xdg.configFile."waybar/style.css".source = link "style.css";

  systemd.user.services.waybar = {
    Unit = {
      Description = "Bar for niri's overview";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${overviewBar}/bin/overview-bar";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
