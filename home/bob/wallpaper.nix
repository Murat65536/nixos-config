# The wallpaper, on empty workspaces and in niri's overview. The picture stays
# out of this public repo. It was made from a photo with ImageMagick:
#   magick Forest.jpg -resize 1920x1080^ -gravity center -extent 1920x1080 \
#     -colorspace gray -normalize \( xc:"#11111b" xc:"#2b2a45" xc:"#6d63a0" \
#     +append -filter triangle -resize 256x1! \) -clut forest-catppuccin.png
{ pkgs, ... }:

{
  systemd.user.services.wallpaper = {
    Unit = {
      Description = "Wallpaper";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.swaybg}/bin/swaybg --mode fill --image %h/Pictures/Wallpapers/forest-catppuccin.png";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
