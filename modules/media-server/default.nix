{ pkgs, ... }:
let
  ip = pkgs.secret "house_local_ip";
  domain = "${pkgs.secret "duckdns/name"}.duckdns.org";
  # Same rotation as NixOS' default, plus masking of session tokens that Jellyfin puts in query strings.
  accessLog = host: ''
    output file /var/log/caddy/access-${host}.log {
      roll_size 100MiB
      roll_keep 5
      roll_keep_for 100d
    }
    format filter {
      wrap json
      fields {
        request>uri query {
          replace ApiKey REDACTED
          replace api_key REDACTED
        }
      }
    }
  '';
in
{
  imports = [
    (import ./access-watch.nix { inherit ip; })
    ./fail2ban.nix
    ./arr-stack.nix
    ./jellyfin-encoding.nix
    ./jellyfin-proxy.nix
    (import ./duckdns.nix {
      name = pkgs.secret "duckdns/name";
      subdomains = [
        "jellyfin"
        "seerr"
        "audiobookshelf"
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
        logFormat = accessLog "jellyfin.${domain}";
        extraConfig = ''
          tls {
            dns duckdns {env.DUCKDNS_TOKEN}
          }
          reverse_proxy localhost:8096
        '';
      };
      "seerr.${domain}" = {
        logFormat = accessLog "seerr.${domain}";
        extraConfig = ''
          tls {
            dns duckdns {env.DUCKDNS_TOKEN}
          }
          reverse_proxy localhost:5055
        '';
      };
      "audiobookshelf.${domain}" = {
        logFormat = accessLog "audiobookshelf.${domain}";
        extraConfig = ''
          tls {
            dns duckdns {env.DUCKDNS_TOKEN}
          }
          reverse_proxy localhost:13378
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
