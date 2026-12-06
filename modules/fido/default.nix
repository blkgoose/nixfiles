{ pkgs, fido, ... }:
let
  port = 3010;
  domain = "fido.${pkgs.secret "duckdns/name"}.duckdns.org";
in
{
  imports = [ fido.nixosModules.default ];

  services.fido = {
    enable = true;
    inherit port;
    baseUrl = "https://${domain}";
    environmentFile = "/etc/fido/fido.env";
  };

  environment.etc."fido/fido.env" = {
    mode = "0600";
    text = ''
      FIDO_GOOGLE_ISSUER=https://accounts.google.com
      FIDO_GOOGLE_CLIENT_ID=${pkgs.secret "fido/google_client_id"}
      FIDO_GOOGLE_CLIENT_SECRET=${pkgs.secret "fido/google_client_secret"}
      FIDO_ADMIN_TOKEN=${pkgs.secret "fido/admin_token"}
    '';
  };

  services.caddy.virtualHosts.${domain}.extraConfig = ''
    tls {
      dns duckdns {env.DUCKDNS_TOKEN}
    }
    reverse_proxy localhost:${toString port}
  '';
}
