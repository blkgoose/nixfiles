{ pkgs, ... }:
let
  logs = "/var/log/caddy/access-*.log";
  caddyDatePattern = ''"ts":{EPOCH}'';
in
{
  services.fail2ban = {
    enable = true;
    maxretry = 5;
    bantime = "1h";
    bantime-increment = {
      enable = true;
      maxtime = "168h";
      overalljails = true;
    };
    ignoreIP = [ (pkgs.secret "house_lan_cidr") ];

    jails = {
      # Failed logins on Jellyfin, Seerr and Audiobookshelf as seen by Caddy.
      caddy-auth.settings = {
        enabled = true;
        filter = "caddy-auth";
        backend = "auto";
        logpath = logs;
        port = "http,https";
        maxretry = 6;
        findtime = "10m";
      };
      # Requests for well-known scanner paths: nothing legitimate asks for these.
      caddy-probe.settings = {
        enabled = true;
        filter = "caddy-probe";
        backend = "auto";
        logpath = logs;
        port = "http,https";
        maxretry = 2;
        findtime = "10m";
        bantime = "24h";
      };
    };
  };

  environment.etc."fail2ban/filter.d/caddy-auth.conf".text = ''
    [Definition]
    datepattern = ${caddyDatePattern}
    failregex = ^.*"client_ip":"<HOST>".*"method":"POST","host":"[^"]*","uri":"(?i:/users/authenticate[^"?]*|/login|/api/v1/auth/(?:jellyfin|local))[^"]*".*"status":(?:400|401|403)\b
  '';

  environment.etc."fail2ban/filter.d/caddy-probe.conf".text = ''
    [Definition]
    datepattern = ${caddyDatePattern}
    failregex = ^.*"client_ip":"<HOST>".*"uri":"[^"]*(?:/\.env|/\.git|/\.aws|/\.ssh|/wp-(?:login|admin|content|includes)|xmlrpc\.php|/phpmyadmin|/cgi-bin|/vendor/phpunit|/actuator|/etc/passwd|/boaform|/HNAP1|/manager/html|/solr/|\.\./)
  '';
}
