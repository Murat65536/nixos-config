# mako shows the notification popups. Its config is linked to this checkout, so
# edits apply with `makoctl reload`, without a rebuild.
{ config, pkgs, ... }:

let
  hasOwner = "${pkgs.systemd}/bin/busctl --user status org.freedesktop.Notifications >/dev/null 2>&1";
in
{
  xdg.configFile."mako/config".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/mako/config";

  home.packages = [ pkgs.mako ];

  # Replaces the unit that mako ships: that one sets the same BusName as
  # dms.service, and systemd refuses to load two units that share one.
  systemd.user.services.mako = {
    Unit = {
      Description = "Notification popups";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "exec";
      # Skip quietly if DMS already shows notifications, as on the first switch.
      ExecCondition = pkgs.writeShellScript "mako-can-start" "! ${hasOwner}";
      ExecStart = "${pkgs.mako}/bin/mako";
      # Count as started only once mako owns notifications, since DMS waits for it.
      ExecStartPost = pkgs.writeShellScript "mako-ready" ''
        for _ in {1..50}; do
          ${hasOwner} && exit
          ${pkgs.coreutils}/bin/sleep 0.1
        done
        exit 1
      '';
      ExecReload = "${pkgs.mako}/bin/makoctl reload";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
