# fuzzel's config, linked to this checkout so edits apply without a rebuild.
{ config, ... }:

{
  xdg.configFile."fuzzel/fuzzel.ini".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/fuzzel/fuzzel.ini";
}
