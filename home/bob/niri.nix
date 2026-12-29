# niri's config. The link points at this checkout rather than a store copy, so
# niri reloads as soon as niri/config.kdl is saved, without a rebuild.
{ config, pkgs, ... }:

{
  xdg.configFile."niri/config.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/niri/config.kdl";

  # Used by the media and brightness keys.
  home.packages = with pkgs; [
    brightnessctl
    playerctl
  ];

  # Makes playerctl control the most recently used player.
  services.playerctld.enable = true;
}
