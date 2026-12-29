# The volume and brightness popup, in quickshell/shell.qml.
{ config, pkgs, ... }:

{
  programs.quickshell = {
    enable = true;
    systemd.enable = true;
  };
  home.packages = [ pkgs.glib ]; # for gdbus
  systemd.user.services.quickshell.Unit.PartOf = [ "graphical-session.target" ];

  xdg.configFile."quickshell".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/quickshell";
}
