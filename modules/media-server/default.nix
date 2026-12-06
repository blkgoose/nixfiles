{ pkgs, ... }:
let
  ip = pkgs.secret "house_local_ip";
  domain = "${pkgs.secret "duckdns/name"}.duckdns.org";
in
{
  imports = [
    ./arr-stack.nix
    ./jellyfin-encoding.nix
    ./jellyfin-proxy.nix
    (import ./duckdns.nix {
      name = pkgs.secret "duckdns/name";
      subdomains = [
        "jellyfin"
        "seerr"
        "fido"
      ];
      token = pkgs.secret "duckdns/token";
    })
    (import ./homepage.nix { inherit ip; })
  ];

  services.caddy = {
    enable = true;
    package = pkgs.caddy.withPlugins {
      plugins = [ "github.com/caddy-dns/duckdns@v0.5.0" ];
      hash = "sha256-pRbG4jlONeUTv3kStZHOCuXntNfwDlL7x7UzCquS9qc=";
    };
    globalConfig = ''
      email admin@${domain}
      acme_ca https://acme-v02.api.letsencrypt.org/directory
    '';
    virtualHosts = {
      "jellyfin.${domain}" = {
        extraConfig = ''
          tls {
            dns duckdns {env.DUCKDNS_TOKEN}
          }
          reverse_proxy localhost:8096
        '';
      };
      "seerr.${domain}" = {
        extraConfig = ''
          tls {
            dns duckdns {env.DUCKDNS_TOKEN}
          }
          reverse_proxy localhost:5055
        '';
      };
      "sbobina.${domain}" = {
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
    defaultGateway = pkgs.secret "house_gateway";
    nameservers = [
      "1.1.1.1"
      "8.8.8.8"
    ];
  };
}
