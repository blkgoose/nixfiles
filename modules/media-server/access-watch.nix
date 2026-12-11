{ ip }:
{ pkgs, ... }:
let
  port = 8088;
  envFile = pkgs.writeText "access-watch.env" ''
    JELLYFIN_API_KEY=${pkgs.secret "jellyfin/api_key"}
  '';
in
{
  # Records new public client IPs on Jellyfin (active sessions) and on every other Caddy vhost
  # (successful /api/ requests in Caddy's log) plus fail2ban bans, and serves them as a page on the NAS homepage.
  systemd.services.access-watch = {
    description = "access events dashboard";
    after = [
      "network-online.target"
      "caddy.service"
    ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    environment = {
      STATE_DIR = "/var/lib/access-watch";
      JOURNALCTL = "${pkgs.systemd}/bin/journalctl";
      JELLYFIN_URL = "http://localhost:8096";
      LOG_GLOB = "/var/log/caddy/access-*.log";
      SKIP_SITES = "jellyfin,test,vue";
      PORT = toString port;
    };
    serviceConfig = {
      ExecStart = "${pkgs.python3}/bin/python3 ${./access-watch.py}";
      EnvironmentFile = envFile;
      User = "caddy";
      SupplementaryGroups = [ "systemd-journal" ];
      StateDirectory = "access-watch";
      Restart = "always";
      RestartSec = 10;
    };
  };

  networking.firewall.allowedTCPPorts = [ port ];

  dashboard.homeLinks = [
    {
      "Accessi" = {
        icon = "mdi-shield-account";
        href = "http://${ip}:${toString port}";
        description = "IP nuovi e ban";
      };
    }
  ];
}
