# Icons and colors for GTK apps, btop, fastfetch, Discord, Obsidian and Helium.
{ config, pkgs, ... }:

let
  link =
    file:
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/${file}";
  catppuccin = pkgs.catppuccin.override {
    variant = "mocha";
    themeList = [ "btop" ];
  };
  # The NixOS snowflake with its blues swapped for Catppuccin's purples, and the
  # empty space above and below it cut off.
  snowflake = pkgs.runCommand "catppuccin-snowflake.png" { nativeBuildInputs = [ pkgs.librsvg ]; } ''
    sed -E 's/#(699ad7|7eb1dd|7ebae4)/#b4befe/g; s/#(415e9a|4a6baf|5277c3)/#cba6f7/g' \
      ${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg > logo.svg
    rsvg-convert -h 512 --page-width 512 --page-height 446 --top=-33 logo.svg -o $out
  '';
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
    "fastfetch/config.jsonc".source = link "fastfetch/config.jsonc";
    "fastfetch/logo.png".source = snowflake;
    "equibop/themes/system24.theme.css".source = link "equibop/system24.theme.css";
  };

  # Turned on in Obsidian under Appearance > CSS snippets. Edits show after "Reload app without saving".
  home.file."Obsidian Vault/.obsidian/snippets/catppuccin.css".source = link "obsidian/style.css";

  # Helium reads its theme when it starts. This is a copy, since Helium adds files to
  # a folder it can write to, so edits need a rebuild.
  xdg.configFile."helium-theme".source = ./helium;
  programs.helium.flags = [ "--load-extension=${config.xdg.configHome}/helium-theme" ];
}
