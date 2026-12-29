# niri's config. The link points at this checkout rather than a store copy, so
# niri reloads as soon as niri/config.kdl is saved, without a rebuild.
{ config, ... }:

{
  xdg.configFile."niri/config.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/niri/config.kdl";
}
