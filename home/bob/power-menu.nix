# Power menu (Super+X).
{ pkgs, ... }:

{
  home.packages = [
    (pkgs.writeShellApplication {
      name = "power-menu";
      runtimeInputs = with pkgs; [
        fuzzel
        procps
      ];
      text = ''
        pkill -x fuzzel && exit # a second press closes the menu
        choice=$(printf '%s\n' "Lock" "Log out" "Suspend" "Restart" "Shut down" |
          fuzzel --dmenu --only-match --lines=5 --width=20) || exit 0
        case "$choice" in
          "Lock") dms ipc call lock lock ;;
          "Log out") niri msg action quit --skip-confirmation ;;
          "Suspend") systemctl suspend ;;
          "Restart") systemctl reboot ;;
          "Shut down") systemctl poweroff ;;
        esac
      '';
    })
  ];
}
