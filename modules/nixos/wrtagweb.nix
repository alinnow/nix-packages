{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.wrtagweb;

  settingsFormat = pkgs.formats.keyValue {
    mkKeyValue = lib.generators.mkKeyValueDefault { } " ";
    listsAsDuplicateKeys = true;
  };
  configFile = settingsFormat.generate "wrtagweb.conf" cfg.settings;
in
{
  options.services.wrtagweb = {
    enable = lib.mkEnableOption "wrtag web interface and import queue";

    package = lib.mkPackageOption pkgs "wrtag" { };

    user = lib.mkOption {
      type = lib.types.str;
      default = "wrtagweb";
      description = "User to run wrtagweb as. It must have access to the import directories and write access to the destination music library.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "wrtagweb";
      description = "Group to run wrtagweb as.";
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.externalPath;
      default = null;
      example = "/run/secrets/wrtagweb.env";
      description = ''
        Runtime systemd environment file containing `WRTAG_WEB_API_KEY`.
        Use a random key, for example a hex-encoded token. The file may also
        contain other secret `WRTAG_*` settings.
      '';
    };

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Extra packages to add to the service's PATH for addons.";
    };

    settings = lib.mkOption {
      default = { };
      description = ''
        Non-secret wrtagweb configuration, see [the official documentation](https://github.com/sentriz/wrtag#tool-wrtagweb)
        Lists produce repeated keys. These settings are stored in the Nix store;
        use {option}`services.wrtagweb.environmentFile` for secrets.
      '';
      type = lib.types.submodule {
        freeformType = settingsFormat.type;
        options = {
          path-format = lib.mkOption {
            type = lib.types.nullOr lib.types.singleLineStr;
            default = null;
            example = "/srv/music/{{ artists .Release.Artists | join \"; \" | safepath }}/{{ .Release.Title | safepath }}/{{ pad0 2 .Track.Position }} {{ .Track.Title | safepath }}{{ .Ext }}";
            description = "Destination root and Go template for imported tracks. Required when the service is enabled.";
          };

          web-listen-addr = lib.mkOption {
            type = lib.types.str;
            default = "127.0.0.1:7373";
            description = "Address and port for the wrtagweb HTTP server.";
          };

          web-db-path = lib.mkOption {
            type = lib.types.str;
            default = "$STATE_DIRECTORY/wrtag.db";
            description = "Path to the persistent queue database. An override must point to a writable directory.";
          };
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.environmentFile != null;
        message = "services.wrtagweb.environmentFile must supply WRTAG_WEB_API_KEY.";
      }
      {
        assertion = cfg.settings.path-format != null && cfg.settings.path-format != "";
        message = "services.wrtagweb.settings.path-format must be set.";
      }
      {
        assertion = !(cfg.settings ? web-api-key);
        message = "Set WRTAG_WEB_API_KEY in services.wrtagweb.environmentFile, not in services.wrtagweb.settings.";
      }
    ];

    users.users = lib.optionalAttrs (cfg.user == "wrtagweb") {
      wrtagweb = {
        inherit (cfg) group;
        isSystemUser = true;
      };
    };
    users.groups = lib.optionalAttrs (cfg.group == "wrtagweb") { wrtagweb = { }; };

    systemd.services.wrtagweb = {
      description = "wrtag web interface and import queue";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      path = cfg.extraPackages;
      environment.XDG_CONFIG_HOME = "%S/wrtagweb";
      preStart = ''
        : "''${WRTAG_WEB_API_KEY:?Set WRTAG_WEB_API_KEY in services.wrtagweb.environmentFile}"
      '';
      serviceConfig = {
        User = cfg.user;
        Group = cfg.group;
        EnvironmentFile = lib.mkIf (cfg.environmentFile != null) cfg.environmentFile;
        ExecStart = "${lib.getExe' cfg.package "wrtagweb"} -config-path ${configFile}";
        StateDirectory = "wrtagweb";
        StateDirectoryMode = "0700";
        WorkingDirectory = "%S/wrtagweb";
        Restart = "always";
        RestartSec = "5s";
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "full";
      };
    };
  };
}
