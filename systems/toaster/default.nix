{
  config,
  pkgs,
  nixos-hardware,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    nixos-hardware.nixosModules.common-gpu-amd
    nixos-hardware.nixosModules.common-cpu-amd

    ../../modules/base.nix
    ../../modules/grub.nix
    ../../modules/desktop.nix
    ../../modules/niri.nix
    ../../modules/auto-suspend.nix
    ../../modules/network
    ../../modules/sound.nix
    ../../modules/virtualization.nix
    ../../modules/entertainment.nix
    ../../modules/transcriber/worker.nix

    ../../modules/users
    ../../modules/users/alessio.nix
  ];

  networking.hostName = "toaster";
  networking.networkmanager.settings.connection."ethernet.wake-on-lan" = 64;

  boot.extraModulePackages = [ config.boot.kernelPackages.r8168 ];
  boot.blacklistedKernelModules = [ "r8169" ];
  boot.extraModprobeConfig = "options r8168 s5wol=1";
  boot.kernelParams = [
    "amdgpu.gpu_recovery=1"
    "amdgpu.runpm=0"
  ];

  # placed here or it would apply to the work laptop as well
  home-manager.users.alessio.imports = [
    ../../home/modules/claude.nix
    {
      claude.sessions = {
        ion = "%h/proj/ion-og";
        helion = "%h/proj/helion";
        cation = "%h/proj/cation";
        nix = "%h/.config/nix";
        cad = "%h/proj/cad_projects";
      };

      niri.extraConfig = ''

        output "HDMI-A-2" {
            mode "3440x1440@49.953"
            scale 1.5
            position x=0 y=0
        }
      '';
    }
  ];

  networking.firewall.interfaces.enp4s0.allowedUDPPorts = [
    1990
    2021
  ];

  services.openssh.enable = true;

  services.tailscale = {
    enable = true;
    package = pkgs.unstable.tailscale;
  };

  services.hardware.bolt.enable = true;

  system.stateVersion = "26.05";
}
