# At 20% battery: notifies and turns on power saver until plugged in.
# At 10%: notifies again.
{ lib, pkgs, ... }:

let
  status = "/sys/class/power_supply/BAT0/status";
  capacity = "/sys/class/power_supply/BAT0/capacity";

  untilPluggedIn = pkgs.writeShellScript "until-plugged-in" ''
    while [ "$(< ${status})" = Discharging ]; do
      ${pkgs.coreutils}/bin/sleep 30
    done
  '';

  batterySaver = pkgs.writeShellApplication {
    name = "battery-saver";
    runtimeInputs = with pkgs; [
      coreutils
      power-profiles-daemon
    ];
    text = ''
      while true; do
        if [ "$(< ${status})" = Discharging ] && [ "$(< ${capacity})" -le 20 ]; then
          # The previous mode comes back when the launched script ends.
          powerprofilesctl launch --profile power-saver --reason "Low battery" ${untilPluggedIn}
        fi
        sleep 30
      done
    '';
  };
in
{
  services.batsignal = {
    enable = true;
    extraArgs = [
      "-w"
      "20"
      "-c"
      "10"
      "-d" # no separate "danger" level
      "0"
      "-m" # check every 30 seconds, whatever the level
      "+30"
    ];
  };

  systemd.user.services.battery-saver = {
    Unit = {
      Description = "Power saver at low battery";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.getExe batterySaver;
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
