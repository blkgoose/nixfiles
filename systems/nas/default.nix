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
    ../../modules/trmnl-ha
    (import ../../modules/disk-monitor.nix { ip = "192.0.2.10"; })
  ];

  environment.systemPackages = with pkgs; [
    btrfs-progs
    wakeonlan
    iotop-c
  ];

  boot.kernel.sysctl."kernel.task_delayacct" = 1;

  programs.fish.enable = true;

  users.users.root.shell = pkgs.fish;

  networking.hostName = "nas";

  networking.interfaces.enp2s0.ipv4.addresses = [
    {
      address = "192.0.2.10";
      prefixLength = 24;
    }
  ];
  networking.interfaces.enp2s0.wakeOnLan.enable = true;
  networking.defaultGateway = "192.0.2.1";
  networking.nameservers = [
    "8.8.8.8"
    "8.8.4.4"
  ];

  hardware.bluetooth.enable = true;

  services.tailscale.enable = true;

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
