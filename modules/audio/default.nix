{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware.gravity.audio;
  inherit (config.hardware.gravity.packages) beatdropd gravity-audio;
  hasPackage = name: lib.any (p: lib.getName p == name);

  ucm = pkgs.symlinkJoin {
    name = "gravity-alsa-ucm";
    paths = [
      pkgs.alsa-ucm-conf-asahi
      gravity-audio
    ];
  };
  ucmEnvironment.ALSA_CONFIG_UCM2 = "${ucm}/share/alsa/ucm2";
in
{
  options.hardware.gravity.audio = {
    enable = lib.mkEnableOption "the built-in speakers, microphones and headphone jack" // {
      default = config.hardware.gravity.enable;
      defaultText = lib.literalExpression "config.hardware.gravity.enable";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.services.pipewire.enable && config.services.pipewire.wireplumber.enable;
        message = "hardware.gravity.audio needs PipeWire with WirePlumber.";
      }
      {
        assertion = !hasPackage "speakersafetyd" config.systemd.packages;
        message = "hardware.gravity.audio conflicts with speakersafetyd; beatdropd replaces it.";
      }
      {
        assertion =
          !hasPackage "asahi-audio" (
            config.services.pipewire.configPackages ++ config.services.pipewire.wireplumber.configPackages
          );
        message = "hardware.gravity.audio conflicts with asahi-audio; beatdropd and gravity-audio replace it.";
      }
    ];

    services = {
      pipewire = {
        enable = lib.mkDefault true;
        wireplumber.configPackages = [
          beatdropd
          gravity-audio
        ];
      };
      udev.packages = [ beatdropd ];
    };
    security.rtkit.enable = lib.mkDefault true;

    environment.variables = ucmEnvironment;

    systemd = {
      packages = [ beatdropd ];
      services = {
        beatdropd.wantedBy = [ "multi-user.target" ];
        beatdropd-setup.wantedBy = [ "multi-user.target" ];
        beatdropd-setup-online.wantedBy = [ "multi-user.target" ];
        pipewire.environment = ucmEnvironment;
        wireplumber.environment = ucmEnvironment;
      };
      user.services = {
        beatdropd-pipewire.wantedBy = [ "pipewire.service" ];
        pipewire.environment = ucmEnvironment;
        wireplumber.environment = ucmEnvironment;
      };
    };

    users = {
      users.beatdropd = {
        isSystemUser = true;
        group = "beatdropd";
        extraGroups = [ "audio" ];
        home = "/var/lib/beatdropd";
        description = "Gravity speaker protection daemon";
      };
      groups.beatdropd = { };
    };
  };
}
