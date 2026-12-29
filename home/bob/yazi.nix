# File manager. The links point at this checkout rather than a store copy, so
# edits apply without a rebuild.
{ config, pkgs, ... }:

let
  link =
    file:
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/yazi/${file}";
in
{
  home.packages = with pkgs; [
    ripdrag
    trash-cli
    udiskie
  ];

  xdg.configFile = {
    "yazi/yazi.toml".source = link "yazi.toml";
    "yazi/keymap.toml".source = link "keymap.toml";
    "yazi/theme.toml".source = link "theme.toml";
    "yazi/plugins/compress.yazi".source = pkgs.yaziPlugins.compress;
    "yazi/plugins/restore.yazi".source = pkgs.yaziPlugins.restore;
  };

  # Opens folders from other apps in a terminal window.
  xdg.desktopEntries.yazi = {
    name = "Yazi";
    icon = "yazi";
    exec = "ghostty +new-window -e yazi %f";
    mimeType = [ "inode/directory" ];
    categories = [
      "System"
      "FileManager"
    ];
  };

  # Mounts USB drives under /run/media/bob when they are plugged in.
  services.udiskie = {
    enable = true;
    tray = "never";
  };
}
