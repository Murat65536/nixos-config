{
  inputs,
  pkgs,
  ...
}:

let
  system = pkgs.stdenv.hostPlatform.system;
  pkgsUnstable = inputs.nixpkgs-unstable.legacyPackages.${system};
  cliProxyApi = import ../../packages/cli-proxy-api.nix {
    inherit pkgs;
    llmAgents = inputs.llm-agents;
  };
  cyncLights = pkgs.callPackage ../../packages/cync-lights { };
  enCroissant = pkgs.symlinkJoin {
    name = "en-croissant";
    paths = [ pkgsUnstable.en-croissant ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/en-croissant \
        --prefix GIO_EXTRA_MODULES : "${pkgsUnstable.glib-networking}/lib/gio/modules"
    '';
  };
  hermesAgent = inputs.hermes-agent.packages.${system}.default;
  lightpanda = pkgs.callPackage ../../packages/lightpanda.nix { };
  opencode = inputs.llm-agents.packages.${system}.opencode;
  claudeCode = inputs.llm-agents.packages.${system}."claude-code";

  equibopWithoutVaapiEncoder = pkgs.equibop.overrideAttrs (old: {
    postFixup = (old.postFixup or "") + ''
      wrapProgram $out/bin/equibop \
        --add-flags "--disable-features=VaapiVideoEncoder"
    '';
  });
in
{
  imports = [
    ./apps.nix
    ./dev.nix
    ./fish.nix
    ./kitty.nix
    ./services.nix
  ];

  home = {
    username = "bob";
    homeDirectory = "/home/bob";
    stateVersion = "26.05";
    sessionPath = [ "$HOME/.local/bin" ];

    sessionVariables = {
      JAVA_HOME = "${pkgs.temurin-bin-17}";
      CUA_DRIVER_RS_ENABLE_WAYLAND = "1";
      QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
      QT_QPA_PLATFORMTHEME_QT6 = "xdgdesktopportal";
    };

    file = {
      "wpilib/2026/jdk".source = pkgs.symlinkJoin {
        name = "wpilib-jdk-17";
        paths = [ pkgs.temurin-bin-17 ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          rm $out/bin/java $out/bin/.java-wrapped*
          mkdir -p $out/libexec
          cp ${pkgs.temurin-bin-17}/bin/.java-wrapped $out/libexec/java
          makeWrapper $out/libexec/java $out/bin/java \
            --suffix LD_LIBRARY_PATH : "${
              pkgs.lib.makeLibraryPath [
                pkgs.stdenv.cc.cc.lib
                pkgs.libGL
                pkgs.vulkan-loader
                pkgs.glib
                pkgs.libxkbcommon
                pkgs.libx11
                pkgs.libxcursor
                pkgs.libxrandr
                pkgs.libxi
                pkgs.libxinerama
                pkgs.libxxf86vm
              ]
            }"
        '';
      };
      ".local/share/java/jdk21".source = pkgs.jdk21;
    };

    # Core CLI tools & background utilities
    packages =
      (with pkgs; [
        btop
        ddcutil
        fastfetch
        fd
        fuzzel
        fzf
        kitty
        libqalculate
        neovim
        ripgrep
        unzip
        zip
      ])
      ++ [
        cliProxyApi
        cyncLights
        hermesAgent
      ];
  };

  programs.home-manager.enable = true;
  xdg.enable = true;

  _module.args = {
    inherit
      claudeCode
      cliProxyApi
      cyncLights
      enCroissant
      hermesAgent
      equibopWithoutVaapiEncoder
      lightpanda
      opencode
      ;
  };
}
