# Clipboard history (Mod+V). Copies that a password manager marks as secret are
# not saved. Clear the history with `cliphist wipe`.
{ pkgs, ... }:

{
  services.cliphist = {
    enable = true;
    extraOptions = [
      "-max-items"
      "100"
    ];
  };

  home.packages = [
    (pkgs.writeShellApplication {
      name = "clipboard-menu";
      runtimeInputs = with pkgs; [
        cliphist
        fuzzel
        procps
        wl-clipboard
      ];
      text = ''
        pkill -x fuzzel && exit # a second press closes the menu
        choice=$(cliphist list | fuzzel --dmenu --only-match --with-nth=2 --width=80) || exit 0
        cliphist decode <<< "$choice" | wl-copy
      '';
    })
  ];
}
