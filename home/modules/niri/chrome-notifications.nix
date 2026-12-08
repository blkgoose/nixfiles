{ pkgs, ... }: {
  home.packages = [ pkgs.papirus-icon-theme ];

  systemd.user.services.chrome-notifications = {
    Unit = {
      Description = "Rewrites Chrome web notifications";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.python3}/bin/python3 ${./chrome_notifications.py}";
      Environment = [
        "DBUS_MONITOR=${pkgs.dbus}/bin/dbus-monitor"
        "GDBUS=${pkgs.glib}/bin/gdbus"
      ];
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
