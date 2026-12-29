{ pkgs, ... }:

# Sends the Codeforces solutions in ~/Competitive Programming to the stats page every hour, for the n8n workflow
# "Codeforces" on schoolpi, which reviews each new or changed solution (topic map, shortcuts, efficiency) and shows
# it at stats.muratbayraktar.dev/codeforces. Folders follow Competitive Companion's layout:
#   Codeforces/<contest name>/<A. Problem name>/main.cpp   with sample tests main_input<N>.txt / main_output<N>.txt
# The key is ~/.config/stats/screen-time-key (the same one ActivityWatch uses); without it the timer does nothing.
let
  sendSolutions = pkgs.writeShellApplication {
    name = "cp-send-solutions";
    runtimeInputs = with pkgs; [
      coreutils
      curl
      findutils
      jq
    ];
    text = ''
      root="$HOME/Competitive Programming"
      key_file="$HOME/.config/stats/screen-time-key"
      url="https://stats.muratbayraktar.dev/webhook/stats/cp-solutions"
      [ -d "$root/Codeforces" ] || exit 0
      cd "$root"

      files='[]'
      while IFS= read -r -d "" src; do
        dir=$(dirname "$src")
        samples='[]'
        for input in "$dir"/main_input*.txt; do
          [ -e "$input" ] || continue
          output="''${input/main_input/main_output}"
          [ -e "$output" ] || output=/dev/null
          samples=$(jq -c --rawfile i "$input" --rawfile o "$output" '. + [{input: $i, output: $o}]' <<< "$samples")
        done
        files=$(jq -c --arg path "''${src#./}" --rawfile code "$src" --argjson samples "$samples" \
          '. + [{path: $path, code: $code, samples: $samples}]' <<< "$files")
      done < <(find ./Codeforces -mindepth 3 -maxdepth 3 -type f -name 'main.*' ! -name '*.txt' -print0)

      # The key goes in a header read from a file descriptor, so it never shows in the process list.
      jq -c '{files: .}' <<< "$files" |
        curl -fsS -A dayplan -X POST -H 'Content-Type: application/json' \
          -H @<(printf 'X-Stats-Key: %s\n' "$(cat "$key_file")") \
          --data @- "$url"
      echo
    '';
  };
in
{
  systemd.user.services.cp-send-solutions = {
    Unit = {
      Description = "Send Codeforces solutions to the stats page for review";
      ConditionPathExists = "%h/.config/stats/screen-time-key";
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${sendSolutions}/bin/cp-send-solutions";
    };
  };

  systemd.user.timers.cp-send-solutions = {
    Unit.Description = "Send Codeforces solutions to the stats page every hour";
    Timer = {
      OnCalendar = "hourly";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };

  home.packages = [ sendSolutions ];
}
