{
  config,
  pkgs,
  lib,
  ...
}:

{
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };

  programs.blood.enable = true;

  # Let meson/pkg-config and the compiler find the C libraries installed below (dcat).
  # vk_enum_string_helper.h (vulkan-utility-libraries) has no .pc file, hence CPATH.
  home.sessionVariables = {
    PKG_CONFIG_PATH = "${config.home.profileDirectory}/lib/pkgconfig:${config.home.profileDirectory}/share/pkgconfig";
    CPATH = "${config.home.profileDirectory}/include";
  };

  home.packages = with pkgs; [
    # Compilers & toolchains
    (lib.setPrio 20 clang)
    clang-tools
    cmake
    gcc
    gnumake
    nodejs
    (python3.withPackages (
      ps: with ps; [
        pymupdf
        (ps.callPackage ../../packages/openevolve.nix { })
      ]
    ))
    git-lfs
    nim
    nimble
    rustup
    temurin-bin-17
    zig
    typst
    figma-linux
    (texlive.withPackages (
      ps: with ps; [
        scheme-medium
        standalone
      ]
    ))

    # Language servers
    haskell-language-server
    lua-language-server
    typescript-language-server
    wgsl-analyzer
    zls

    # Formatters & linters
    prettierd
    stylua
    vale

    # Cloud
    awscli2

    # C / Vulkan build tooling (dcat)
    meson
    ninja
    pkg-config
    shader-slang
    just
    gcovr
    vulkan-tools
    vulkan-validation-layers
    # Profiler viewer for `--features tracy` builds. dcat pins its Tracy client
    # to match this version (0.13.x); the protocol changes between minor releases.
    tracy

    # C libraries: .dev outputs carry the headers and pkg-config files
    vulkan-headers
    vulkan-loader
    vulkan-loader.dev
    vulkan-utility-libraries
    assimp.dev
    cglm
    vips.dev
    chafa.dev
    glib.dev
  ];
}
