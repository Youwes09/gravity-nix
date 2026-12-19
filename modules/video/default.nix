{ config, lib, ... }:
let
  cfg = config.hardware.gravity.video;
  inherit (config.hardware.gravity.packages) asahi-va-driver-gravity avd-fw-gravity;
in
{
  options.hardware.gravity.video = {
    enable = lib.mkEnableOption "hardware video decoding through VA-API" // {
      default = config.hardware.gravity.enable;
      defaultText = lib.literalExpression "config.hardware.gravity.enable";
    };

    codecs = lib.mkOption {
      type = lib.types.listOf (
        lib.types.enum [
          "all"
          "all_free"
          "av1"
          "h264"
          "h265"
          "vp9"
        ]
      );
      default = [ "all_free" ];
      example = [ "all" ];
      description = ''
        The codecs the decoder firmware supports. `all_free` is AV1 and VP9;
        `all` adds the patent-encumbered H.264 and HEVC.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    hardware = {
      firmware = [ (avd-fw-gravity.override { inherit (cfg) codecs; }) ];
      graphics = {
        enable = lib.mkDefault true;
        extraPackages = [ asahi-va-driver-gravity ];
      };
    };

    environment.sessionVariables.LIBVA_DRIVER_NAME = lib.mkDefault "asahi";
  };
}
