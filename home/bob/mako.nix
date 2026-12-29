# mako shows the notification popups. Its config is linked to this checkout, so
# edits apply with `makoctl reload`, without a rebuild.
{ config, pkgs, ... }:

{
  xdg.configFile."mako/config".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/mako/config";

  home.packages = [ pkgs.mako ];

  systemd.user.services.mako = {
    Unit = {
      Description = "Notification popups";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.mako}/bin/mako";
      ExecReload = "${pkgs.mako}/bin/makoctl reload";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
