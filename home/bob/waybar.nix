# A bar that shows only while niri's overview is open. Its files are linked to
# this checkout; apply edits with `systemctl --user restart waybar`.
{ config, pkgs, ... }:

let
  link =
    file:
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/waybar/${file}";

  overviewBar = pkgs.writeShellApplication {
    name = "overview-bar";
    runtimeInputs = with pkgs; [
      jq
      waybar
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
  home.packages = [ pkgs.bluetui ]; # opens from the Bluetooth item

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
