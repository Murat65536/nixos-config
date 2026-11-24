{ inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./hardware-workarounds.nix
    ../../modules/core.nix
    ../../modules/desktop.nix
    ../../modules/home-manager.nix
    ../../modules/maintenance.nix
    ../../modules/virtualisation.nix
  ];

  nixpkgs.overlays = [
    inputs.frc-nix.overlays.default
  ];

  networking.hostName = "nixos";
  system.stateVersion = "26.05";
}
