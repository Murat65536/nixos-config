{
  description = "Bob's NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    dms.url = "github:AvengeMedia/DankMaterialShell";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    frc-nix = {
      url = "github:frc4451/frc-nix/season/2026";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Updated by `nix flake update`. The suspend-aware refresh patch tracks the
    # upstream cli-proxy-api selector; rebase it when a CLIProxyAPI bump moves
    # the patched code.
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      dms,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      cyncLights = pkgs.callPackage ./packages/cync-lights { };
      cliProxyApi = import ./packages/cli-proxy-api.nix {
        inherit pkgs;
        llmAgents = inputs.llm-agents;
      };
      lightpanda = pkgs.callPackage ./packages/lightpanda.nix { };
      revHardwareClient2 = pkgs.callPackage ./packages/rev-hardware-client-2.nix { };
    in
    {
      packages.${system} = {
        cync-lights = cyncLights;
        cli-proxy-api = cliProxyApi;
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
          dms.nixosModules.dank-material-shell
          home-manager.nixosModules.home-manager
          ./hosts/nixos
        ];
      };
    };
}
