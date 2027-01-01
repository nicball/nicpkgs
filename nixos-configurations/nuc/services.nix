{ config, pkgs, lib, ... }:

let
  sandboxing-config = {
    LockPersonality = true;
    MemoryDenyWriteExecute = true;
    NoNewPrivileges = true;
    PrivateBPF = true;
    PrivateDevices = true;
    PrivateIPC = true;
    PrivateTmp = true;
    PrivateUsers = true;
    ProtectClock = true;
    ProtectControlGroups = true;
    ProtectHome = true;
    ProtectHostname = true;
    ProtectKernelLogs = true;
    ProtectKernelModules = true;
    ProtectKernelTunables = true;
    ProtectProc = "invisible";
    ProcSubset = "pid";
    ProtectSystem = "strict";
    RestrictAddressFamilies = [ "AF_UNIX" "AF_INET" "AF_INET6" "AF_NETLINK" ];
    RestrictNamespaces = true;
    RestrictRealtime = true;
    RestrictSUIDSGID = true;
    StateDirectoryMode = "0700";
    SystemCallArchitectures = "native";
    SystemCallErrorNumber = "EPERM";
    SystemCallFilter = [ "@system-service" "~@mount" ];
  };

  make-service = { sandboxing ? true, dir ? null, dynamic-user ? true, proxy ? false, ... }@args:
    let
      merge = lib.foldl' lib.recursiveUpdate {};
      passthru = lib.filterAttrs (k: v: !builtins.hasAttr k (lib.functionArgs make-service)) args;
    in
    merge [
      (lib.optionalAttrs sandboxing {
        serviceConfig = sandboxing-config;
      })
      (lib.optionalAttrs dynamic-user {
        serviceConfig.DynamicUser = true;
      })
      (lib.optionalAttrs (dir != null) {
        serviceConfig = {
          StateDirectory = dir;
          WorkingDirectory = "/var/lib/" + dir;
        };
      })
      (lib.optionalAttrs proxy {
        environment = config.networking.proxy.envVars;
      })
      ({
        serviceConfig.Restart = "always";
        wantedBy = [ "multi-user.target" ];
      })
      passthru
    ];

in

{
  # imports = [ ./factorio.nix ];

  networking.dhcpcd.extraConfig = ''
    interface eno1
      inform 192.168.1.42/24
  '';

  systemd.services.owncast = make-service {
    description = "owncast streaming website";
    dir = "owncast";
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.owncast}/bin/owncast -webserverport 8082";
      PrivateDevices = false;
      PrivateUsers = "identity";
      SupplementaryGroups = [ "render" "video" ];
      ProcSubset = "all";
    };
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      X11Forwarding = true;
      AllowTcpForwarding = true;
      GatewayPorts = "clientspecified";
    };
  };

  age.secrets."clash.yaml.xz".file = ../common/clash.yaml.xz.age;
  nic.clash = {
    enable = true;
    config-path = config.age.secrets."clash.yaml.xz".path;
  };

  users.users.nicball.extraGroups = [ "www" ];

  systemd.services.mautrix-telegram = make-service {
    description = "Mautrix Telegram Bridge";
    dir = "mautrix-telegram";
    proxy = true;
    after = [ "synapse.service" ];
    partOf = [ "synapse.service" ];
    requires = [ "synapse.service" ];
    serviceConfig.ExecStart = "${pkgs.mautrix-telegram}/bin/mautrix-telegram";
  };
  systemd.services.mautrix-napcat = make-service {
    description = "Mautrix NapCat Bridge";
    dir = "mautrix-napcat";
    proxy = true;
    after = [ "synapse.service" ];
    partOf = [ "synapse.service" ];
    requires = [ "synapse.service" ];
    serviceConfig.ExecStart = "${pkgs.mautrix-napcat}/bin/napcat-bridge";
  };
  nixpkgs.config.permittedInsecurePackages = [ "olm-3.2.16" ];

  systemd.services.synapse = make-service {
    description = "Synapse Matrix Home Server";
    dir = "synapse";
    proxy = true;
    after = [ "network.target" ];
    serviceConfig = {
      MemoryDenyWriteExecute = false;
      ExecStart =
        "${pkgs.matrix-synapse}/bin/synapse_homeserver -c homeserver.yaml";
    };
  };

  age.secrets.cloudflared.file = ./secrets/cloudflared.age;
  systemd.services.cloudflared = make-service {
    description = "Cloudflare Argo Tunnel";
    dir = "cloudflared";
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.cloudflared}/bin/cloudflared tunnel --no-autoupdate run --token-file \${CREDENTIALS_DIRECTORY}/token";
      LoadCredential = "token:${config.age.secrets.cloudflared.path}";
    };
  };

  systemd.services.caddy =
    let configFile = pkgs.writeText "caddy-config" ''
      {
        skip_install_trust
        auto_https disable_redirects
      }
      flake.run, http://flake.run, :80 {
        reverse_proxy /jsonrpc http://localhost:6800
        file_server * browse {
          root /srv/www
          hide .*
        }
      }
      m.flake.run, http://m.flake.run {
        reverse_proxy http://localhost:8008
      }
      m-media.flake.run, http://m-media.flake.run {
        reverse_proxy http://localhost:29317
      }
      instaepub.flake.run, http://instaepub.flake.run {
        reverse_proxy http://localhost:8086
      }
      bw.flake.run, http://bw.flake.run {
        reverse_proxy http://localhost:8000
      }
      owncast.flake.run, http://owncast.flake.run {
        reverse_proxy http://localhost:8082
      }
      ping.flake.run, http://ping.flake.run {
        header {
          Cache-Control no-store
        }
        respond "Pong!"
      }
      ntfy.flake.run, http://ntfy.flake.run {
        reverse_proxy http://localhost:8087
      }
      rss.flake.run, http://rss.flake.run {
        reverse_proxy http://localhost:8088
      }
      pi.flake.run, http://pi.flake.run {
        reverse_proxy http://localhost:8800
      }
      drop.flake.run, http://drop.flake.run {
        reverse_proxy http://localhost:8081
      }
      pi-roam.flake.run, http://pi-roam.flake.run {
        reverse_proxy http://localhost:8799
      }
    '';
    in make-service {
      description = "Caddy HTTP Server";
      dir = "caddy";
      dynamic-user = false;
      after = [ "network.target" ];
      serviceConfig = {
        User = "caddy";
        Group = "caddy";
        ExecStart = "${pkgs.caddy}/bin/caddy run --adapter caddyfile --config ${configFile}";
        AmbientCapabilities = "CAP_NET_BIND_SERVICE";
        CapabilityBoundingSet = "CAP_NET_BIND_SERVICE";
        PrivateUsers = false;
      };
      environment.XDG_DATA_HOME = "/var/lib";
    };
  users.users.caddy = {
    isSystemUser = true;
    group = "caddy";
  };
  users.groups.caddy = {};

  networking.hosts = {
    "127.0.0.1" = [
      "flake.run"
      "m.flake.run"
      "m-media.flake.run"
      "instaepub.flake.run"
      "bw.flake.run"
      "owncast.flake.run"
      "ntfy.flake.run"
      "rss.flake.run"
      "pi.flake.run"
      "drop.flake.run"
      "pi-roam.flake.run"
    ];
  };

  age.secrets.cloudflare-ddns = {
    file = ./secrets/cloudflare-ddns.age;
    owner = "dhcpcd";
    group = "dhcpcd";
  };
  networking.dhcpcd.runHook = ''
    if [[ $reason = ROUTERADVERT ]]; then
      env $(xargs < ${config.age.secrets.cloudflare-ddns.path}) ${pkgs.cloudflare-ddns}/bin/cloudflare-ddns
    fi 2>&1 | ${pkgs.util-linux}/bin/logger
  '';

  age.secrets.aria2-rpc-secret.file = ./secrets/aria2-rpc-secret.age;
  systemd.services.aria2 =
    let
      dir = "/srv/www/files";
      wrapper = pkgs.writeShellScript "aria2c.sh" ''
        ${pkgs.aria2}/bin/aria2c \
          --quiet \
          --dir=${dir} \
          --log=${dir}/.log \
          --input-file=${dir}/.session \
          --save-session=${dir}/.session \
          --save-session-interval=600 \
          --log-level=warn \
          --rpc-secret="$(< $CREDENTIALS_DIRECTORY/rpc-secret)"
      '';
    in
    make-service {
      description = "Aria2 Downloader";
      after = [ "network.target" ];
      dynamic-user = false;
      serviceConfig = {
        ProtectSystem = "full";
        WorkingDirectory = dir;
        ReadWritePaths = dir;
        ExecStart = "${wrapper}";
        LoadCredential = "rpc-secret:${config.age.secrets.aria2-rpc-secret.path}";
        User = "aria2";
        Group = "aria2";
      };
    };
  users.users.aria2 ={
    isSystemUser = true;
    group = "aria2";
  };
  users.groups.aria2 = {};

  systemd.services.instaepub = make-service {
    description = "InstaEpub - Fetch webpages as epub.";
    after = [ "network.target" ];
    proxy = true;
    dir = "instaepub";
    serviceConfig = {
      ExecStart = "${pkgs.instaepub}/bin/instaepub";
    };
  };

  systemd.services.crawler = make-service {
    description = "Web Crawler";
    dir = "16k-crawler";
    proxy = true;
    wantedBy = [];
    serviceConfig = {
      Type = "oneshot";
      Restart = "no";
      ExecStart = "${pkgs.python3.withPackages (p: [ p.requests ])}/bin/python3 bot.py";
    };
  };

  systemd.timers.crawler = {
    description = "Timer for Web Crawler";
    wantedBy = [ "timers.target" ];
    timerConfig.OnCalendar = "hourly";
  };

  # systemd.services.nodebb = make-service {
  #   description = "NodeBB forum";
  #   dir = "nodebb";
  #   requires = [ "redis-nodebb.service" ];
  #   after = [ "redis-nodebb.service" ];
  #   serviceConfig = {
  #     ExecStart = "/var/lib/nodebb/nodebb start";
  #     ExecStop = "/var/lib/nodebb/nodebb stop";
  #     Type = "oneshot";
  #     Restart = "no";
  #     RemainAfterExit = true;
  #   };
  #   environment.PATH = "${pkgs.nodejs}/bin";
  # };

  # services.redis.servers.nodebb = {
  #   enable = true;
  #   port = 6379;
  # };

  services.vaultwarden = {
    enable = true;
    config = {}; # use .env file
    package = (builtins.getFlake "github:NixOS/nixpkgs/5a15bb6a7a083b78088483c3960ec806a0df1275").legacyPackages.x86_64-linux.vaultwarden;
  };
  systemd.services.vaultwarden.serviceConfig.WorkingDirectory = "/var/lib/vaultwarden";

  services.ntfy-sh = {
    enable = true;
    settings = {
      base-url = "https://ntfy.flake.run";
      listen-http = ":8087";
      log-level = "warning";
    };
  };

  age.secrets."miniflux.env".file = ./secrets/miniflux.env.age;
  services.miniflux = {
    enable = true;
    config = {
      CREATE_ADMIN = 0;
      LISTEN_ADDR = ":8088";
      BASE_URL = "https://rss.flake.run";
      LOG_LEVEL = "warning";
      FETCHER_ALLOW_PRIVATE_NETWORKS = "1";
    };
  };
  systemd.services.miniflux.environment = config.networking.proxy.envVars;
  systemd.services.miniflux.serviceConfig.LoadCredential =
    "env:${config.age.secrets."miniflux.env".path}";
  systemd.services.miniflux.serviceConfig.ExecStart = lib.mkForce (pkgs.writeShellScript "miniflux.sh" ''
    export $(xargs < $CREDENTIALS_DIRECTORY/env)
    exec ${lib.getExe config.services.miniflux.package}
  '');

  # age.secrets."bitmagnet.yaml".file = ./secrets/bitmagnet.yaml.age;
  # services.bitmagnet = {
  #   enable = true;
  #   settings = {
  #     processor.concurrency = 4;
  #     log.level = "critical";
  #     http_server.local_address = ":8888";
  #     dht_server.port = 6799;
  #   };
  #   openFirewall = true;
  # };
  # systemd.services.bitmagnet.environment = config.networking.proxy.envVars // {
  #   EXTRA_CONFIG_FILES = "%d/config.yaml";
  # };
  # systemd.services.bitmagnet.serviceConfig.LoadCredential =
  #   "config.yaml:${config.age.secrets."bitmagnet.yaml".path}";

  age.secrets."pi-web.env".file = ./secrets/pi-web.env.age;
  systemd.services.pi-web = make-service {
    description = "Pi Web";
    proxy = true;
    dir = "pi-web";
    dynamic-user = false;
    environment = {
      PI_WEB_SKIP_VERSION_CHECK = "1";
      PI_WEB_ALLOWED_HOSTS = "pi.flake.run";
      PI_WEB_NO_OPEN = "1";
      PORT = "8800";
      PATH = lib.mkForce "/run/current-system/sw/bin";
      NODE_USE_ENV_PROXY = "1";
    };
    serviceConfig = {
      ExecStart = pkgs.writeShellScript "pi-web.sh" ''
        export $(xargs < $CREDENTIALS_DIRECTORY/env)
        export PATH="${with pkgs; lib.makeBinPath [ nodejs gh ]}:$PATH"
        exec npx @agegr/pi-web@latest
      '';
      LoadCredential = "env:${config.age.secrets."pi-web.env".path}";
      MemoryDenyWriteExecute = false;
      User = "pi-web";
      Group = "pi-web";
    };
  };
  users.users.pi-web = {
    isSystemUser = true;
    useDefaultShell = true;
    group = "pi-web";
    home = "/var/lib/pi-web";
  };
  users.groups.pi-web = {};

  age.secrets.frp-ssh.file = ./secrets/frp-ssh.yaml.age;
  systemd.services.frp-ssh = make-service {
    description = "SSH Tunnel";
    dir = "frp-ssh";
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.frp}/bin/frpc -c \${CREDENTIALS_DIRECTORY}/config.yaml";
      LoadCredential = "config.yaml:${config.age.secrets.frp-ssh.path}";
    };
  };

  age.secrets."transfersh.env".file = ./secrets/transfersh.env.age;
  systemd.services.transfersh = make-service {
    description = "Easy and fast file sharing from the command-line";
    dir = "transfersh";
    after = [ "network.target" ];
    environment = {
      LISTENER = ":8081";
      PROVIDER = "s3";
      S3_REGION = "auto";
      S3_PATH_STYLE = "true";
    };
    serviceConfig = {
      ExecStart = pkgs.writeShellScript "transfersh.sh" ''
        export $(xargs < $CREDENTIALS_DIRECTORY/env)
        exec ${pkgs.transfersh}/bin/transfer.sh
      '';
      LoadCredential = "env:${config.age.secrets."transfersh.env".path}";
    };
  };

  networking.firewall = {
    allowedTCPPorts = [ 80 443 1935 25565 9090 7890 8888 5900 ];
    allowedUDPPorts = [ 5123 ];
    allowedUDPPortRanges = [ { from = 6881; to = 6999; } ];
    allowedTCPPortRanges = [ { from = 6881; to = 6999; } ];
  };

}
