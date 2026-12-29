{ pkgs, ... }:

{
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 10;
    };
    efi.canTouchEfiVariables = true;
  };

  networking.networkmanager.enable = true;
  networking.firewall = {
    allowedTCPPorts = [ 53317 ];
    allowedUDPPorts = [ 53317 ];
    # roboRIO over USB: robot is a DHCP client, NetworkManager "roborio-usb"
    # profile serves it 172.22.11.2. Name depends on which USB port is used.
    trustedInterfaces = [ "enp3s0f3u2" ];
  };
  # Private link to schoolpi (n8n, the Hub, Radicale) via `tailscale serve`.
  services.tailscale.enable = true;
  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";

  services.xserver.xkb = {
    layout = "us";
  };
  console = {
    useXkbConfig = true;
    # Catppuccin Mocha for the login screen, with its lavender in place of magenta.
    colors = [
      "1e1e2e"
      "f38ba8"
      "a6e3a1"
      "f9e2af"
      "89b4fa"
      "cba6f7"
      "94e2d5"
      "bac2de"
      "585b70"
      "f38ba8"
      "a6e3a1"
      "f9e2af"
      "89b4fa"
      "cba6f7"
      "94e2d5"
      "cdd6f4"
    ];
  };

  services.keyd = {
    enable = true;
    keyboards.default = {
      # Swap Esc/Caps on every keyboard except the Cradio (ZMK), which handles its own layout.
      ids = [ "*" "-1d50:615e" ];
      settings.main = {
        capslock = "escape";
        escape = "capslock";
      };
    };
  };

  users.users.bob = {
    isNormalUser = true;
    description = "Bob";
    extraGroups = [
      "dialout"
      "input"
      "networkmanager"
      "wheel"
    ];
    shell = pkgs.fish;
  };

  services.udev.extraRules = ''
    # REV Robotics USB devices using SLCan
    KERNEL=="ttyACM*", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="a30e", SYMLINK+="spark%n", TAG+="uaccess"
    KERNEL=="ttyACM*", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="a3b0", SYMLINK+="revhub%n", TAG+="uaccess"

    # REV Robotics STM32 DFU bootloader for firmware flashing/recovery
    SUBSYSTEMS=="usb", ATTR{idVendor}=="0483", ATTR{idProduct}=="df11", MODE:="0666"
    
    # Cradio keyboard (KeyPeek overlay), USB then Bluetooth
    KERNEL=="hidraw*", ATTRS{idVendor}=="1d50", ATTRS{idProduct}=="615e", GROUP="input", MODE="0660"
    KERNEL=="hidraw*", KERNELS=="0005:1D50:615E.*", GROUP="input", MODE="0660"
  '';

  programs.fish.enable = true;
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      vulkan-loader
      libGL
      wayland
      libxkbcommon
      libx11
      libxcursor
      libxi
      libxrandr
    ];
  };

  nixpkgs.config.allowUnfree = true;
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [
      "root"
      "@wheel"
    ];
    substituters = [
      "https://cache.nixos.org"
      "https://cache.numtide.com"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  services.envfs.enable = true;

  environment.systemPackages = with pkgs; [
    git
    uv
    valgrind
    vim
    wget
    zlib
  ];

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024;
    }
  ];
  zramSwap.enable = true;
}
