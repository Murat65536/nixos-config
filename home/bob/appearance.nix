# Icons and colors for GTK apps, and btop's theme.
{ config, pkgs, ... }:

let
  link =
    file:
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/${file}";
  catppuccin = pkgs.catppuccin.override {
    variant = "mocha";
    themeList = [ "btop" ];
  };
in
{
  gtk = {
    enable = true;
    colorScheme = "dark";
    iconTheme.name = "Papirus-Dark";
  };

  xdg.configFile = {
    "gtk-3.0/gtk.css".source = link "gtk/gtk3.css";
    "gtk-4.0/gtk.css".source = link "gtk/gtk4.css";
    # btop writes to this file when settings change in the app.
    "btop/btop.conf".source = link "btop/btop.conf";
    "btop/themes/catppuccin_mocha.theme".source = "${catppuccin}/btop/catppuccin_mocha.theme";
  };
}
