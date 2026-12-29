# mako shows the notification popups, and starts with the first one. Its config is
# linked to this checkout, so edits apply with `makoctl reload`, without a rebuild.
{ config, ... }:

{
  services.mako.enable = true;

  xdg.configFile."mako/config".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/mako/config";
}
