# Terminal. It keeps running in the background, so new windows open quickly.
{ config, pkgs, ... }:

{
  # Links to this checkout rather than a store copy, so edits apply without a rebuild.
  xdg.configFile."ghostty/config.ghostty".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/bob/ghostty/config";

  # Lets `ghostty +new-window` start Ghostty when it isn't running.
  dbus.packages = [ pkgs.ghostty ];

  systemd.user.services."app-com.mitchellh.ghostty" = {
    Unit = {
      Description = "Ghostty";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
      # A restart during a rebuild would close every terminal window.
      X-SwitchMethod = "keep-old";
    };
    Service = {
      Type = "notify-reload";
      ReloadSignal = "SIGUSR2";
      BusName = "com.mitchellh.ghostty";
      ExecStart = "${pkgs.ghostty}/bin/ghostty --gtk-single-instance=true --initial-window=false --quit-after-last-window-closed=false";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
