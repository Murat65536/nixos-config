# Asks for the password, in fuzzel, when a program needs admin rights.
{ lib, pkgs, ... }:

let
  prompt = pkgs.writeShellApplication {
    name = "polkit-prompt";
    runtimeInputs = with pkgs; [
      coreutils
      fuzzel
      jq
      procps
    ];
    # cmd-polkit sends one JSON message per line and reads the answers.
    text = ''
      # Always answer: later requests wait until this one is finished.
      trap 'echo "{\"action\":\"cancel\"}"' EXIT

      note=""
      while read -r request; do
        case "$(jq -r .action <<< "$request")" in
          "request password")
            message=$(jq -r .message <<< "$request")
            # Only one fuzzel can be open, so close the launcher first.
            pkill -x fuzzel && sleep 0.2
            fuzzel --dmenu --password --prompt-only="Password: " --width=60 \
              --mesg="$note$message" < /dev/null |
              jq -Rc '{action: "authenticate", password: .}'
            ;;
          "authorization response")
            if [ "$(jq .authorized <<< "$request")" = true ]; then
              trap - EXIT
              exit
            fi
            note=$'Wrong password, try again.\n'
            ;;
        esac
      done
    '';
  };
in
{
  systemd.user.services.polkit-agent = {
    Unit = {
      Description = "Admin password prompts";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
      # Only one program can handle prompts. Keep trying until it is this one.
      StartLimitIntervalSec = 0;
    };
    Service = {
      ExecStart = "${pkgs.cmd-polkit}/bin/cmd-polkit-agent --serial --command ${lib.getExe prompt}";
      # Send startup errors to the journal instead of a window.
      Environment = "GDK_BACKEND=none";
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
