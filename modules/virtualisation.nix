{ pkgs, ... }:

{
  # Docker daemon and container engine
  virtualisation.docker = {
    enable = true;
    autoPrune = {
      enable = true;
      dates = "weekly";
    };
  };

  # QEMU/KVM virtualisation for test VMs.
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      runAsRoot = false;
      swtpm.enable = true; # TPM 2.0 — required by Windows 11
      # OVMF/UEFI firmware now ships with QEMU by default; the old
      # `ovmf` submodule was removed upstream.
    };
  };

  # USB redirection / spice clipboard support for VM guests.
  virtualisation.spiceUSBRedirection.enable = true;

  programs.virt-manager.enable = true;

  users.users.bob.extraGroups = [
    "libvirtd"
    "kvm"
    "docker"
  ];

  environment.systemPackages = with pkgs; [
    virt-viewer
    spice-gtk
    virtio-win # virtio drivers ISO for Windows guests
    docker-compose
  ];
}
