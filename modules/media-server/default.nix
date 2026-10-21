{ pkgs, ... }:
let
  ip = "192.0.2.10"; # use DNS for better names
in
{
  imports = [
    ./arr-stack.nix
    ./jellyfin-encoding.nix
    ./jellyfin-proxy.nix
    (import ./duckdns.nix {
      name = "example";
      subdomains = [
        "jellyfin"
        "seerr"
      ];
      token = pkgs.secret "duckdns/token";
    })
    (import ./homepage.nix { ip = "192.0.2.10"; })
  ];

  services.caddy = {
    enable = true;
    package = pkgs.caddy.withPlugins {
      plugins = [ "github.com/caddy-dns/duckdns@v0.5.0" ];
      hash = "sha256-pRbG4jlONeUTv3kStZHOCuXntNfwDlL7x7UzCquS9qc=";
    };
    globalConfig = ''
      email admin@example.duckdns.org
      acme_ca https://acme-v02.api.letsencrypt.org/directory
    '';
    virtualHosts = {
      "jellyfin.example.duckdns.org" = {
        extraConfig = ''
          tls {
            dns duckdns {env.DUCKDNS_TOKEN}
          }
          reverse_proxy localhost:8096
        '';
      };
      "seerr.example.duckdns.org" = {
        extraConfig = ''
          tls {
            dns duckdns {env.DUCKDNS_TOKEN}
          }
          reverse_proxy localhost:5055
        '';
      };
      "sbobina.example.duckdns.org" = {
        extraConfig = ''
          tls {
            dns duckdns {env.DUCKDNS_TOKEN}
          }
          @internal path /api/worker/* /api/wake
          respond @internal 404
          request_body {
            max_size 4GB
          }
          reverse_proxy localhost:8086
        '';
      };
    };
  };

  environment.etc."caddy/duckdns.env".text = ''
    DUCKDNS_TOKEN=${pkgs.secret "duckdns/token"}
  '';

  systemd.services.caddy.serviceConfig.EnvironmentFile = [ "/etc/caddy/duckdns.env" ];

  networking = {
    interfaces.enp1s0.ipv4.addresses = [
      {
        address = ip;
        prefixLength = 24;
      }
    ];
    firewall.allowedTCPPorts = [
      22
      80
      443
      8082
    ];
    defaultGateway = "192.0.2.1";
    nameservers = [
      "1.1.1.1"
      "8.8.8.8"
    ];
  };
}
