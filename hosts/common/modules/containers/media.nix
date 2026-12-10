{
  config,
  hostname,
  ...
}:
{
  sops.secrets.gluetun-wg-env = {
    sopsFile = ../../../${hostname}/secrets.yaml;
  };
  # Create folders for the containers
  system.activationScripts = {
    script.text = ''
      install -d -m 755 /var/lib/containers/media/jackett -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/gluetun -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/lazylibrarian -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/lidarr -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/overseerr -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/radarr -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/readarr -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/bookshelf -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/recyclarr -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/sonarr -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/seerr -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/tube-archivist -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/qbittorrent -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/whisparr -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/dispatcharr -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/epg -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/fastchannels/data -o sdugre -g media
      install -d -m 755 /var/lib/containers/media/fastchannels/adb -o sdugre -g media
    '';
  };

  environment.systemPackages = [
    #    pkgs.serve      # needed for iptv-org-epg
    #    pkgs.nodejs_25  # needed for iptv-org-epg
  ];

  networking.firewall.allowedUDPPorts = [ 49688 ]; # gluetun wireguard

  virtualisation.oci-containers.containers = {
    gluetun = {
      image = "qmcgaw/gluetun";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
        VPN_SERVICE_PROVIDER = "airvpn";
        VPN_TYPE = "wireguard"; # see below for wireguard environmental file
        FIREWALL_INPUT_PORTS = "8283,9091";
        FIREWALL_OUTBOUND_SUBNETS = "192.168.1.0/24,10.88.0.0/16"; # later is podman bridge subnet
        HTTPPROXY = "on"; # proxy for searx
        HTTPPROXY_LISTENING_ADDRESS = ":8888";
      };
      environmentFiles = [ config.sops.secrets.gluetun-wg-env.path ];
      extraOptions = [
        "--cap-add=NET_ADMIN"
        "--device=/dev/net/tun:/dev/net/tun:rwm"
      ];
      volumes = [
        "/var/lib/containers/media/gluetun:/gluetun"
      ];
      ports = [
        "8283:8283/tcp"
        "9092:9091" # Transmission Web UI
        "51413:51413" # Transmission peer TCP
        "51413:51413/udp" # Transmission peer UDP
        "127.0.0.1:8889:8888/tcp" # gluetun HTTP proxy for searx
      ];
      autoStart = true;
    };

    jackett = {
      image = "lscr.io/linuxserver/jackett";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
      };
      volumes = [
        "/var/lib/containers/media/jackett:/config"
        "/mnt/data:/data"
      ];
      ports = [
        "9118:9117"
      ];
      autoStart = true;
    };

    lazylibrarian = {
      image = "lscr.io/linuxserver/lazylibrarian:latest";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
        DOCKER_MODS = "linuxserver/calibre-web:calibre|linuxserver/mods:lazylibrarian-ffmpeg";
      };
      volumes = [
        "/var/lib/containers/media/lazylibrarian:/config"
        "/mnt/data:/data"
      ];
      ports = [
        "5300:5299"
      ];
      autoStart = true;
    };

    lidarr = {
      image = "lscr.io/linuxserver/lidarr";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
      };
      volumes = [
        "/var/lib/containers/media/lidarr:/config"
        "/mnt/data:/data"
      ];
      ports = [
        "8687:8686"
      ];
      autoStart = true;
    };

    seerr = {
      image = "ghcr.io/seerr-team/seerr:latest";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
      };
      volumes = [
        "/var/lib/containers/media/seerr:/app/config"
      ];
      ports = [
        "5056:5055"
      ];
      extraOptions = [
        "--health-cmd=wget --no-verbose --tries=1 --spider http://localhost:5055/api/v1/settings/public || exit 1"
        "--health-interval=15s"
        "--health-retries=3"
        "--health-start-period=90s"
        "--health-timeout=3s"
        "--init"
      ];
      autoStart = true;
    };

    qbittorrent = {
      image = "lscr.io/linuxserver/qbittorrent";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
        WEBUI_PORT = "8283";
        TORRENTING_PORT = "6881";
      };
      volumes = [
        "/var/lib/containers/media/qbittorrent:/config"
        "/mnt/data/torrents:/data/torrents"
      ];
      ports = [
        "8283:8283"
        "6881:6881"
        "6881:6881/udp"
      ];
      dependsOn = [ "gluetun" ];
      extraOptions = [ "--network=container:gluetun" ];
      autoStart = true;
    };

    radarr = {
      image = "lscr.io/linuxserver/radarr";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
      };
      volumes = [
        "/var/lib/containers/media/radarr:/config"
        "/mnt/data:/data"
      ];
      ports = [
        "7879:7878"
      ];
      autoStart = true;
    };

    readarr = {
      #      image = "lscr.io/linuxserver/readarr:develop";
      image = "ghcr.io/pennydreadful/bookshelf:softcover";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
      };
      volumes = [
        "/var/lib/containers/media/readarr:/config"
        "/mnt/data:/data"
      ];
      ports = [
        "8788:8787"
      ];
      autoStart = true;
    };

    recyclarr = {
      image = "ghcr.io/recyclarr/recyclarr";
      environment = {
        TZ = "America/New_York";
        RECYCLARR_CREATE_CONFIG = "true";
      };
      extraOptions = [
        "--user=1000:986"
      ];
      volumes = [
        "/var/lib/containers/media/recyclarr:/config"
      ];
      ports = [
      ];
      autoStart = true;
    };

    sonarr = {
      image = "lscr.io/linuxserver/sonarr";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
      };
      volumes = [
        "/var/lib/containers/media/sonarr:/config"
        "/mnt/data:/data"
      ];
      ports = [
        "8990:8989"
      ];
      autoStart = true;
    };

    whisparr = {
      image = "ghcr.io/hotio/whisparr";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
      };
      volumes = [
        "/var/lib/containers/media/whisparr:/config"
        "/mnt/data:/data"
      ];
      ports = [
        "6969:6969"
      ];
      autoStart = true;
    };

    transmission = {
      image = "lscr.io/linuxserver/transmission:latest";
      environment = {
        PUID = "1000";
        PGID = "986";
        UMASK = "002";
        TZ = "America/New_York";
      };
      environmentFiles = [ ];
      extraOptions = [
        "--network=container:gluetun"
      ];
      volumes = [
        "/var/lib/containers/media/transmission:/config"
        "/mnt/data/torrents/:/downloads"
        "/mnt/data/torrents/transmission/_watch:/watch"
      ];
      dependsOn = [ "gluetun" ];
      autoStart = true;
    };

    dispatcharr = {
      image = "ghcr.io/dispatcharr/dispatcharr:latest";
      ports = [
        "9191:9191"
      ];
      volumes = [
        "/var/lib/containers/media/dispatcharr:/data"
      ];
      environment = {
        DISPATCHARR_ENV = "aio";
        REDIS_HOST = "localhost";
        CELERY_BROKER_URL = "redis://localhost:6379/0";
        DISPATCHARR_LOG_LEVEL = "info";
        # Process Priority Configuration (Optional)
        # Lower values = higher priority. Range: -20 (highest) to 19 (lowest)
        # Negative values require cap_add: SYS_NICE (uncomment below)
        #- UWSGI_NICE_LEVEL=-5   # uWSGI/FFmpeg/Streaming (default: 0, recommended: -5 for high priority)
        #- CELERY_NICE_LEVEL=5   # Celery/EPG/Background tasks (default: 5, low priority)
      };
      extraOptions = [
        "--device=/dev/dri:/dev/dri"
      ];
      #
      # Uncomment to enable high priority for streaming (required if UWSGI_NICE_LEVEL < 0)
      #cap_add:
      #  - SYS_NICE
    };

    epg = {
      image = "git.claeyscloud.com/david/epg-info:latest";
      ports = [
        "9192:3000"
      ];
      volumes = [
        "/var/lib/containers/media/epg:/config"
      ];
      environment = {
        TZ = "America/New_York";
      };
    };

    fastchannels = {
      image = "ghcr.io/kineticman/fastchannels:latest";
      ports = [ "5523:5523" ];
      volumes = [
        "/var/lib/containers/media/fastchannels/data:/data"
        "/var/lib/containers/media/fastchannels/adb:/root/.android"
      ];
      environment = {
        TZ = "America/New_York";
        PUBLIC_BASE_URL = "http://192.168.1.200:5523"; # change to your server's LAN IP
      };
      extraOptions = [ "--device=/dev/dri:/dev/dri" ]; # only for Built-in Capture with GPU
    };
  };
}
