{
  description = "Bob's NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    frc-nix = {
      url = "github:frc4451/frc-nix/season/2026";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents.url = "github:numtide/llm-agents.nix";

    keypeek.url = "github:srwi/keypeek";

    helium-browser = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    blood-nix = {
      url = "github:grisetio/blood-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      bloodshot = pkgs.callPackage ./packages/bloodshot.nix { };
      cyncLights = pkgs.callPackage ./packages/cync-lights { };
      lightpanda = pkgs.callPackage ./packages/lightpanda.nix { };
      revHardwareClient2 = pkgs.callPackage ./packages/rev-hardware-client-2.nix { };
    in
    {
      packages.${system} = {
        bloodshot = bloodshot;
        cync-lights = cyncLights;
        lightpanda = lightpanda;
        rev-hardware-client-2 = revHardwareClient2;
        default = cyncLights;
      };

      checks.${system}.cync-lights = cyncLights.tests;
      formatter.${system} = pkgs.nixfmt-tree;

      # Development shell for ~/programs/dcat, used from its .envrc
      devShells.${system}.dcat = pkgs.mkShell {
        packages = with pkgs; [
          rustup
          pkg-config
          cmake
          gnumake
          clang
          vulkan-tools
          # Statically linked Assimp needs zlib at link time
          zlib
        ];

        # wgpu loads these at runtime
        LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath (
          with pkgs;
          [
            vulkan-loader
            zlib
            libGL
            wayland
            libxkbcommon
            libx11
            libxcursor
            libxi
            libxrandr
          ]
        );
      };

      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          home-manager.nixosModules.home-manager
          ./hosts/nixos
        ];
      };
    };
}
