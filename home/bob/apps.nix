{
  pkgs,
  claudeCode,
  enCroissant,
  equibopWithoutVaapiEncoder,
  hermesAgent,
  lightpanda,
  opencode,
  ...
}:

{
  home.packages = with pkgs; [
    anki
    chromium
    equibopWithoutVaapiEncoder
    hermesAgent.hermesDesktop
    obs-studio
    obsidian
    papirus-icon-theme
    sioyek
    slack
    vlc
    xwayland-satellite
    freecad
    ffmpeg
    imagemagick
    tesseract
    ocrmypdf
    poppler-utils
    kdePackages.okular
    avogadro2
    yt-dlp
    localsend
    cursor-cli
    qwen-code
    lightpanda
    enCroissant
    lc0
    taskwarrior3
    taskwarrior-tui
    timewarrior
    khal # calendar events; Dank Material Shell reads this store
    rclone
    translate-shell
    opencode
    claudeCode
    jq
    sqlite

    # FRC tools
    advantagescope
    choreo
    elastic-dashboard
    pathplanner
    wpilib.datalogtool
    wpilib.glass
    wpilib.outlineviewer
    wpilib.pathweaver
    wpilib.roborioteamnumbersetter
    wpilib.robotbuilder
    wpilib.shuffleboard
    wpilib.smartdashboard
    wpilib.sysid
    wpilib.wpical
    wpilib.wpilib-utility
  ];

  programs.vscode = {
    enable = true;
    mutableExtensionsDir = true;
    profiles.default.extensions = with pkgs.vscode-extensions; [
      wpilibsuite.vscode-wpilib
      redhat.java
    ];
  };
}
