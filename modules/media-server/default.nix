{ pkgs, ... }:
let ip = "192.0.2.10"; # use DNS for better names
in {
  imports = [
    ./arr-stack.nix
    (import ./duckdns.nix {
      name = "example";
      token = pkgs.secret "duckdns/token";
    })
    (import ./homepage.nix { ip = "192.0.2.10"; })
  ];

  networking = {
    interfaces.enp1s0.ipv4.addresses = [{
      address = ip;
      prefixLength = 24;
    }];
    firewall.allowedTCPPorts = [ 22 80 443 8082 ];
    defaultGateway = "192.0.2.1";
    nameservers = [ "1.1.1.1" "8.8.8.8" ];
  };
}
