# Anki's add-ons. The linked ones are read-only, so change their settings here
# instead of in Anki.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  folder = "share/anki/addons";
  theme = lib.importJSON "${pkgs.ankiAddons.recolor}/${folder}/recolor/themes/(dark) Catppuccin Mocha.json";
  # Each color is a list: its name, the light and dark versions, and where it's used.
  purple =
    lib.mapAttrs
      (name: color: lib.imap0 (i: old: if i == 1 || i == 2 then color else old) theme.colors.${name})
      {
        ACCENT_CARD = "#cba6f7";
        BORDER_FOCUS = "#cba6f7";
        BUTTON_PRIMARY_BG = "#8839ef";
        BUTTON_PRIMARY_DISABLED = "#45475a";
        BUTTON_PRIMARY_GRADIENT_END = "#8839ef";
        BUTTON_PRIMARY_GRADIENT_START = "#8839ef";
        FG_LINK = "#cba6f7";
        SHADOW_FOCUS = "#cba6f7";
      };
in
{
  xdg.dataFile =
    lib.mapAttrs'
      (name: addon: lib.nameValuePair "Anki2/addons21/${name}" { source = "${addon}/${folder}/${name}"; })
      {
        inherit (pkgs.ankiAddons) anki-connect review-heatmap;
        recolor = pkgs.ankiAddons.recolor.withConfig {
          config = theme // {
            colors = theme.colors // purple;
          };
        };
      };

  # Leaderboard keeps its login in its own folder and updates itself, so this only
  # downloads it when it's missing.
  home.activation.ankiLeaderboard = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    leaderboard="${config.xdg.dataHome}/Anki2/addons21/1338651223"
    if [ ! -e "$leaderboard" ]; then
      download=$(mktemp)
      ${lib.getExe pkgs.curl} -sfL --max-time 60 -o "$download" \
        "https://ankiweb.net/shared/download/1338651223?v=2.1&p=260903" &&
        run ${lib.getExe pkgs.unzip} -q "$download" -d "$leaderboard" ||
        warnEcho "Couldn't install Anki Leaderboard"
      rm "$download"
    fi
  '';
}
