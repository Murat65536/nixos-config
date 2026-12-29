# Lock screen (Mod+Alt+L). Its config is linked to this checkout, so edits apply
# the next time it locks. programs.niri sets up its password check (PAM).
{ config, pkgs, ... }:

{
  xdg.configFile."swaylock/config".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/swaylock/config";

  home.packages = [ pkgs.swaylock ];
}
