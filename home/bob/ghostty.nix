# Terminal. It keeps running in the background, so new windows open quickly.
{ config, ... }:

{
  programs.ghostty.enable = true;

  xdg.configFile = {
    # Links to this checkout rather than a store copy, so edits apply without a rebuild.
    "ghostty/config.ghostty".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/ghostty/config";

    # Starts it at login instead of with the first window.
    "systemd/user/graphical-session.target.wants/app-com.mitchellh.ghostty.service".source =
      "${config.programs.ghostty.package}/share/systemd/user/app-com.mitchellh.ghostty.service";
  };
}
