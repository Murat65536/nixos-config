{
  config,
  pkgs,
  ...
}:

{
  programs.niri = {
    enable = true;
    useNautilus = false;

    # Avoid the deprecated no-argument systemd environment import in the
    # upstream niri-session wrapper. --replace-fail makes upstream drift fail
    # at build time instead of silently losing the workaround.
    package = pkgs.niri.overrideAttrs (old: {
      postFixup = (old.postFixup or "") + ''
        substituteInPlace $out/bin/niri-session \
          --replace-fail \
            "systemctl --user import-environment" \
            "systemctl --user import-environment PATH XDG_RUNTIME_DIR XDG_CURRENT_DESKTOP XDG_SESSION_TYPE"
      '';
    });
  };

  xdg.portal.config.niri = {
    "org.freedesktop.impl.portal.Print" = "gtk";
  };

  systemd.user.extraConfig = ''
    DefaultTimeoutStopSec=10s
  '';

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --asterisks --cmd ${config.programs.niri.package}/bin/niri-session";
        user = "greeter";
      };
    };
  };

  programs.dconf.enable = true;
  security.polkit.enable = true;
  security.rtkit.enable = true;

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
  ];

  services = {
    upower.enable = true;
    power-profiles-daemon.enable = true;
    flatpak.enable = true;
    cloudflare-warp.enable = true;
    gvfs.enable = true;
    udisks2.enable = true;
    tumbler.enable = true;
    printing.enable = true;
    avahi = {
      enable = true;
      nssmdns4 = true;
    };
    logind.settings.Login = {
      HandleLidSwitch = "ignore";
      HandleLidSwitchExternalPower = "ignore";
    };
  };

  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };

  hardware = {
    graphics = {
      enable = true;
      extraPackages = with pkgs; [
        vulkan-loader
      ];
    };
    i2c.enable = true;
    bluetooth.enable = true;

    # Xbox controller over Bluetooth: the in-kernel hid-microsoft driver maps
    # the right stick onto ABS_GAS/ABS_BRAKE, which rest at -32767 instead of 0.
    # WPILib reads those as RightX/RightY pinned to -1.0, so a swerve drive spins
    # constantly with the sticks untouched. xpadneo exposes the correct FRC axis
    # layout (and the expected 10 buttons rather than 15).
    # Re-pair the controller after enabling so it re-enumerates under this driver.
    xpadneo.enable = true;
  };

  # This machine only uses Bluetooth as an A2DP source (for audio playback).
  # Add hfp_hf if a Bluetooth headset microphone is needed later.
  services.pipewire.wireplumber.extraConfig."10-bluetooth" = {
    "monitor.bluez.properties" = {
      "bluez5.roles" = [ "a2dp_source" ];
    };
  };

  programs.dank-material-shell = {
    enable = true;
    systemd.enable = true;
    enableSystemMonitoring = true;
    enableVPN = true;
    enableDynamicTheming = true;
    enableAudioWavelength = true;
    enableCalendarEvents = true;
  };

  systemd.user.services.dms = {
    # DMS leaves notifications alone if mako (home/bob/mako.nix) has them first.
    wants = [ "mako.service" ];
    after = [ "mako.service" ];
    partOf = [ "mako.service" ];
    environment = {
      DMS_DISABLE_POLKIT = "1"; # home/bob/polkit.nix handles the prompts
      QS_ICON_THEME = "Papirus";
      QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
      QT_QPA_PLATFORMTHEME_QT6 = "xdgdesktopportal";
      QML_XHR_ALLOW_FILE_READ = "1";
    };
  };

  environment.sessionVariables = {
    QS_ICON_THEME = "Papirus";
    QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
    QT_QPA_PLATFORMTHEME_QT6 = "xdgdesktopportal";
    QML_XHR_ALLOW_FILE_READ = "1";
  };
}
