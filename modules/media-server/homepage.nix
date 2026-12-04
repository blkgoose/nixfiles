{ ip }:
{ ... }: {
  services.homepage-dashboard = {
    services = [
      {
        "Media" = [
          {
            "Jellyfin" = {
              icon = "jellyfin.png";
              href = "http://${ip}:8096";
            };
          }
          {
            "Seerr" = {
              icon = "seerr.png";
              href = "http://${ip}:5055";
            };
          }
          {
            "Audiobookshelf" = {
              icon = "audiobookshelf.png";
              href = "http://${ip}:13378";
            };
          }
        ];
      }
      {
        "Management" = [
          {
            "qBittorrent" = {
              icon = "qbittorrent.png";
              href = "http://${ip}:8080";
            };
          }
          {
            "Radarr" = {
              icon = "radarr.png";
              href = "http://${ip}:7878";
            };
          }
          {
            "Sonarr" = {
              icon = "sonarr.png";
              href = "http://${ip}:8989";
            };
          }
          {
            "LazyLibrarian" = {
              icon = "lazylibrarian.png";
              href = "http://${ip}:5299";
            };
          }
          {
            "Bazarr" = {
              icon = "bazarr.png";
              href = "http://${ip}:6767";
            };
          }
          {
            "Prowlarr" = {
              icon = "prowlarr.png";
              href = "http://${ip}:9696";
            };
          }
          {
            "Cleanuparr" = {
              icon = "cleanuparr.png";
              href = "http://${ip}:11011";
            };
          }
        ];
      }
    ];

    settings = {
      layout = {
        "Media" = {
          style = "columns";
          columns = 1;
        };
        "Management" = {
          style = "columns";
          columns = 1;
        };
      };
    };
  };
}
