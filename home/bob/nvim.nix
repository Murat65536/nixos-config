# Neovim's config. The link points at this checkout rather than a store copy, so
# edits apply without a rebuild and lazy.nvim can update nvim/lazy-lock.json.
{ config, ... }:

{
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/nvim";
}
