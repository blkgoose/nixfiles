{ pkgs, nixos-hardware, ... }: {
  imports = [
    ./hardware-configuration.nix
    nixos-hardware.nixosModules.common-cpu-intel

    ../../modules/base.nix
    ../../modules/systemd-boot.nix
    ../../modules/dashboard-common.nix
    ../../modules/home-assistant
    ../../modules/calorie-tracker
    ../../modules/media-server
    ../../modules/transcriber/server.nix
    ../../modules/sito_fly
    ../../modules/fido
    ../../modules/trmnl-ha
    ../../modules/users
    (import ../../modules/disk-monitor.nix { ip = pkgs.secret "house_local_ip"; })
  ];

  environment.systemPackages = with pkgs; [
    btrfs-progs
    wakeonlan
    iotop-c
  ];

  boot.kernel.sysctl."kernel.task_delayacct" = 1;

  programs.fish.enable = true;

  users.users.root.shell = pkgs.fish;

  home-manager.backupFileExtension = "backup";
  home-manager.users.root = {
    imports = [
      ../../home/modules/claude.nix
      ../../home/modules/fish
      ../../home/modules/git.nix
    ];
    claude.sessions.nas = "%h/claude";
    home.stateVersion = "26.05";
  };

  users.users.root.linger = true;

  networking.hostName = "nas";

  networking.interfaces.enp2s0.ipv4.addresses = [
    {
      address = pkgs.secret "house_local_ip";
      prefixLength = 24;
    }
  ];
  networking.interfaces.enp2s0.wakeOnLan.enable = true;
  networking.defaultGateway = pkgs.secret "house_gateway";
  networking.nameservers = [
    "8.8.8.8"
    "8.8.4.4"
  ];

  hardware.bluetooth.enable = true;

  services.tailscale = {
    enable = true;
    package = pkgs.unstable.tailscale;
  };

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "yes";
      PasswordAuthentication = true;
    };
  };

  virtualisation.docker = {
    enable = true;
    daemon.settings = {
      ipv6 = true;
      "fixed-cidr-v6" = "fd00::/80";
    };
  };
}
