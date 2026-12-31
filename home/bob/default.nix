{
  inputs,
  pkgs,
  ...
}:

let
  system = pkgs.stdenv.hostPlatform.system;
  pkgsUnstable = inputs.nixpkgs-unstable.legacyPackages.${system};
  cliProxyApi = inputs.llm-agents.packages.${system}.cli-proxy-api;
  bloodshot = pkgs.callPackage ../../packages/bloodshot.nix { };
  cyncLights = pkgs.callPackage ../../packages/cync-lights { };
  anki = pkgs.symlinkJoin {
    name = "anki";
    paths = [ pkgs.anki ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/anki \
        --prefix LD_LIBRARY_PATH : "${pkgs.qt6.qtmultimedia}/lib" \
        --prefix QT_PLUGIN_PATH : "${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtPluginPrefix}" \
        --prefix NIXPKGS_QT6_QML_IMPORT_PATH : "${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtQmlPrefix}"
    '';
  };
  enCroissant = pkgs.symlinkJoin {
    name = "en-croissant";
    paths = [ pkgsUnstable.en-croissant ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/en-croissant \
        --prefix GIO_EXTRA_MODULES : "${pkgsUnstable.glib-networking}/lib/gio/modules"
    '';
  };
  lightpanda = pkgs.callPackage ../../packages/lightpanda.nix { };
  revHardwareClient2 = pkgs.callPackage ../../packages/rev-hardware-client-2.nix { };
  # llm-agents.nix tracks OpenCode v1 as `opencode`; v2 is `opencode2`.
  # Keep the `opencode` command name so existing scripts and habits work.
  opencode = inputs.llm-agents.packages.${system}.opencode2.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      ln -s opencode2 $out/bin/opencode
    '';
  });
  claudeCode = inputs.llm-agents.packages.${system}."claude-code";
  codex = inputs.llm-agents.packages.${system}.codex;
  pi = inputs.llm-agents.packages.${system}.pi;
  orcaSlicer = pkgsUnstable.orca-slicer;
  # KeyPeek's Bluetooth scan waits two minutes for connected devices that never
  # list their GATT services, such as headphones. Use the UUIDs BlueZ already has.
  # Drop this once bluest is fixed upstream (connected_devices_with_services).
  bluest = pkgs.applyPatches {
    src = pkgs.fetchCrate {
      pname = "bluest";
      version = "0.6.9";
      hash = "sha256-8MMVeC/Zu7U+Ojr+fX3jJP4znvwxWY1TN4j6qDXDW2o=";
    };
    postPatch = ''
      substituteInPlace src/bluer/adapter.rs \
        --replace-fail 'for service in device.0.inner.services().await?' \
          'for uuid in device.0.inner.uuids().await?.unwrap_or_default()' \
        --replace-fail 'services.contains(&service.uuid().await?)' 'services.contains(&uuid)'
    '';
  };
  keypeek = inputs.keypeek.packages.${system}.default.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      printf '\n[patch.crates-io]\nbluest = { path = "%s" }\n' ${bluest} >> Cargo.toml
      sed -i '/^name = "bluest"$/,/^dependencies/{/^source/d;/^checksum/d}' Cargo.lock
    '';
  });

  equibopWithoutVaapiEncoder = pkgs.equibop.overrideAttrs (old: {
    postFixup = (old.postFixup or "") + ''
      wrapProgram $out/bin/equibop \
        --add-flags "--disable-features=VaapiVideoEncoder"
    '';
  });
in
{
  imports = [
    inputs.helium-browser.homeModules.default
    inputs.blood-nix.homeManagerModules.default
    ./activitywatch.nix
    ./anki.nix
    ./appearance.nix
    ./apps.nix
    ./battery.nix
    ./clipboard.nix
    ./competitive-programming.nix
    ./dev.nix
    ./fish.nix
    ./fuzzel.nix
    ./ghostty.nix
    ./lock.nix
    ./mako.nix
    ./night-light.nix
    ./niri.nix
    ./nvim.nix
    ./polkit.nix
    ./power-menu.nix
    ./quickshell.nix
    ./services.nix
    ./super-productivity.nix
    ./wallpaper.nix
    ./waybar.nix
    ./yazi.nix
  ];

  home = {
    username = "bob";
    homeDirectory = "/home/bob";
    stateVersion = "26.05";
    sessionPath = [
      "$HOME/.local/bin"
      # Programs installed with cargo install or Rust installer scripts
      "$HOME/.cargo/bin"
    ];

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

      ".aider.conf.yml" = {
        force = true;
        text = ''
          openai-api-base: http://127.0.0.1:8317/v1
          openai-api-key: dummy
          model: openai/claude-sonnet-4-6
          edit-format: diff
          weak-model: openai/gemini-3.8-flash-high
          editor-model: openai/claude-sonnet-4-6
          editor-edit-format: editor-diff
          map-tokens: 2048
          auto-commits: true
          attribute-author: false
          attribute-committer: false
          attribute-commit-message-author: false
          attribute-commit-message-committer: false
          attribute-co-authored-by: false
          dark-mode: true
          stream: true
          show-model-warnings: false
          check-update: false
          analytics-disable: true
          gitignore: false
          yes-always: true
          disable-playwright: true
          set-env:
            - LITELLM_LOG=ERROR
        '';
      };

      ".aider.model.settings.yml" = {
        force = true;
        text = ''
          - name: openai/claude-sonnet-4-6
            edit_format: diff
            weak_model_name: openai/gemini-3.8-flash-high
            use_repo_map: true
            examples_as_sys_msg: true
            reminder: user
            editor_model_name: openai/claude-sonnet-4-6
            editor_edit_format: editor-diff

          - name: openai/claude-opus-4-6
            edit_format: diff
            weak_model_name: openai/gemini-3.8-flash-high
            use_repo_map: true
            examples_as_sys_msg: true
            reminder: user
            editor_model_name: openai/claude-opus-4-6
            editor_edit_format: editor-diff

          - name: openai/gemini-3.8-flash-high
            edit_format: diff
            weak_model_name: openai/gemini-3.8-flash-high
            use_repo_map: true
            examples_as_sys_msg: true
            reminder: user
        '';
      };

      ".aider.model.metadata.json" = {
        force = true;
        text = ''
          {
            "openai/claude-sonnet-4-6": {
              "max_tokens": 8192,
              "max_input_tokens": 200000,
              "max_output_tokens": 8192,
              "input_cost_per_token": 0.0,
              "output_cost_per_token": 0.0,
              "litellm_provider": "openai",
              "mode": "chat",
              "supports_prompt_caching": true
            },
            "openai/claude-opus-4-6": {
              "max_tokens": 8192,
              "max_input_tokens": 200000,
              "max_output_tokens": 8192,
              "input_cost_per_token": 0.0,
              "output_cost_per_token": 0.0,
              "litellm_provider": "openai",
              "mode": "chat",
              "supports_prompt_caching": true
            },
            "openai/gemini-3.8-flash-high": {
              "max_tokens": 8192,
              "max_input_tokens": 1000000,
              "max_output_tokens": 8192,
              "input_cost_per_token": 0.0,
              "output_cost_per_token": 0.0,
              "litellm_provider": "openai",
              "mode": "chat",
              "supports_prompt_caching": true
            }
          }
        '';
      };
    };

    # Core CLI tools & background utilities
    packages =
      (with pkgs; [
        btop
        cloudflared
        ddcutil
        fastfetch
        fd
        fuzzel
        fzf
        libqalculate
        neovim
        ripgrep
        unzip
        wl-clipboard
        zip
      ])
      ++ [
        cliProxyApi
        cyncLights
      ];
  };

  programs.home-manager.enable = true;
  xdg = {
    enable = true;
    dataFile."flatpak/overrides/global".text = ''
      [Environment]
      TZ=America/New_York
    '';
  };

  _module.args = {
    inherit
      anki
      bloodshot
      claudeCode
      cliProxyApi
      codex
      cyncLights
      enCroissant
      equibopWithoutVaapiEncoder
      keypeek
      lightpanda
      opencode
      orcaSlicer
      pi
      revHardwareClient2
      ;
  };
}
