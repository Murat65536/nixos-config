{ inputs, ... }:

{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup";
    extraSpecialArgs = { inherit inputs; };
    users.bob = import ../home/bob;
  };

  # useUserPackages installs home.packages into the NixOS per-user profile, which only
  # links pathsToLink. Link headers too, so CPATH (home/bob/dev.nix) can find ones that
  # ship without a pkg-config file, like vulkan-utility-libraries.
  environment.pathsToLink = [ "/include" ];
}
