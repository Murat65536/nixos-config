# niri's config. The link points at this checkout rather than a store copy, so
# niri reloads as soon as niri/config.kdl is saved, without a rebuild.
{ config, pkgs, ... }:

{
  xdg.configFile."niri/config.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/niri/config.kdl";

  home.packages = with pkgs; [
    # Used by the media and brightness keys.
    brightnessctl
    playerctl

    # Ctrl+Shift+R.
    (writeShellApplication {
      name = "rename-workspace";
      runtimeInputs = [
        fuzzel
        procps
      ];
      text = ''
        pkill -x fuzzel && exit # a second press closes the box
        # Typed text is compared with the second column, so it never matches the
        # row and comes back as typed. Enter with nothing typed picks the row.
        row=$'Remove name\t\u2063'
        name=$(fuzzel --dmenu --prompt="Workspace name: " --lines=1 \
          --with-nth=1 --match-nth=2 <<< "$row") || exit 0
        if [ "$name" = "$row" ]; then
          niri msg action unset-workspace-name
        else
          niri msg action set-workspace-name -- "$name"
        fi
      '';
    })
  ];

  # Makes playerctl control the most recently used player.
  services.playerctld.enable = true;
}
