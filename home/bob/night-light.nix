# Warms the screen from sunset to sunrise. The coordinates stay out of this
# public repo, in ~/.config/wlsunset/location: LAT=<degrees> and LON=<degrees>.
# The bar's weather reads them too.
{ pkgs, ... }:

{
  systemd.user.services.wlsunset = {
    Unit = {
      Description = "Night light";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      EnvironmentFile = "%h/.config/wlsunset/location";
      ExecStart = "${pkgs.wlsunset}/bin/wlsunset -l \${LAT} -L \${LON} -T 6000 -t 1500";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
