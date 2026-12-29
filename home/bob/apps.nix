{
  pkgs,
  anki,
  claudeCode,
  codex,
  enCroissant,
  equibopWithoutVaapiEncoder,
  keypeek,
  lightpanda,
  opencode,
  orcaSlicer,
  pi,
  revHardwareClient2,
  ...
}:

{
  home.packages = with pkgs; [
    vdirsyncer # dayplan: syncs khal calendars + task lists with Radicale
    anki
    google-chrome
    tor-browser
    equibopWithoutVaapiEncoder
    obs-studio
    obsidian
    papirus-icon-theme
    sioyek
    slack
    termusic
    xwayland-satellite
    freecad
    orcaSlicer
    ffmpeg
    imagemagick
    vhs
    tmux
    asciinema
    asciinema-agg
    cava
    cbonsai
    pipes-rs
    yazi
    lazygit
    eza
    bat
    zoxide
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
    aider-chat
    claudeCode
    codex
    pi
    keypeek # on-screen overlay of the Cradio keyboard's active layer
    ttyper
    jq
    sqlite
    vlc

    # FRC tools
    advantagescope
    choreo
    elastic-dashboard
    pathplanner
    revHardwareClient2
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

  programs.helium.enable = true;

  programs.vscode = {
    enable = true;
    mutableExtensionsDir = true;
    profiles.default.extensions = with pkgs.vscode-extensions; [
      wpilibsuite.vscode-wpilib
      redhat.java
    ];
  };
}
