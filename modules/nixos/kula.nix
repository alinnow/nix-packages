{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.kula;

  settingsFormat = pkgs.formats.yaml { };

  configFile = settingsFormat.generate "kula-config.yaml" cfg.settings;
in
{
  options.services.kula = {
    enable = lib.mkEnableOption "lightweight, self-contained Linux® server monitoring tool";

    package = lib.mkPackageOption pkgs "kula" { };

    settings = lib.mkOption {
      default = { };

      description = ''
        Configuration options for Kula.

        Check the example configuration file: https://github.com/c0m4r/kula/blob/main/config.example.yaml
      '';

      type = lib.types.submodule {
        freeformType = settingsFormat.type;

        options = {
          global = lib.mkOption {
            default = { };
            type = lib.types.submodule {
              freeformType = settingsFormat.type;
              options = {
                hostname = lib.mkOption {
                  type = lib.types.str;
                  description = "The hostname of the server";
                  default = config.networking.hostName;
                  example = "myhost";
                };
              };
            };
          };

          web = lib.mkOption {
            default = { };
            type = lib.types.submodule {
              freeformType = settingsFormat.type;
              options = {
                enabled = lib.mkOption {
                  type = lib.types.bool;
                  description = "Whether to enable the web server";
                  default = true;
                  example = true;
                };

                ui = lib.mkOption {
                  type = lib.types.bool;
                  description = "Whether to enable the web UI";
                  default = true;
                  example = false;
                };

                listen = lib.mkOption {
                  type = lib.types.str;
                  description = "Address to listen on";
                  default = "";
                  example = "127.0.0.1";
                };

                port = lib.mkOption {
                  type = lib.types.port;
                  description = "Port to listen on";
                  default = 27960;
                };

                trust_proxy = lib.mkOption {
                  type = lib.types.bool;
                  description = "Whether to trust X-Forwarded-* headers";
                  default = false;
                  example = true;
                };
              };
            };
          };

          storage = lib.mkOption {
            default = { };
            type = lib.types.submodule {
              freeformType = settingsFormat.type;
              options = {
                directory = lib.mkOption {
                  type = lib.types.str;
                  description = "The path to the storage directory";
                  default = "/var/lib/kula";
                  example = "/var/lib/kula";
                };
              };
            };
          };
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.kula = {
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      description = "Kula - Lightweight Linux Server Monitor";
      documentation = [ "https://github.com/c0m4r/kula" ];
      environment = {
        GOMEMLIMIT = "512MiB";
      };
      serviceConfig = {
        Type = "simple";
        ExecStart = "${lib.getExe cfg.package} --config ${configFile} serve";
        Restart = "on-failure";
        RestartSec = "5s";
        DynamicUser = true;
        StateDirectory = "kula";
        WorkingDirectory = "%S/kula";
        RuntimeDirectory = "kula";
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectHostname = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectKernelLogs = true;
        ProtectControlGroups = true;
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        LockPersonality = true;
        RemoveIPC = true;
        CapabilityBoundingSet = "";
        AmbientCapabilities = "";
        RestrictAddressFamilies = "AF_UNIX AF_INET AF_INET6 AF_NETLINK";
        SystemCallArchitectures = "native";
        UMask = "0077";
        LimitNOFILE = "65536";
        MemoryMax = "1G";
      };
    };

    environment.systemPackages = [ cfg.package ];
  };
}
