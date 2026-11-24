# Super Productivity (Flatpak) look, without uploading a theme in the app: it loads
# styles.css from its data folder and re-applies it whenever the file changes.
{ ... }:
{
  home.file.".var/app/com.super_productivity.SuperProductivity/config/superProductivity/styles.css".source =
    ./super-productivity/styles.css;
}
