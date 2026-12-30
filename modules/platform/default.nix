{ config, lib, ... }:
let
  cfg = config.hardware.gravity.platform;
  inherit (config.hardware.gravity.packages) gravity-battery gravity-remix-scripts;
in
{
  options.hardware.gravity.platform = {
    enable =
      lib.mkEnableOption "Gravity Linux's platform quirks: power, sleep, restart, battery limit and touchpad defaults"
      // {
        default = config.hardware.gravity.enable;
        defaultText = lib.literalExpression "config.hardware.gravity.enable";
      };
  };

  config = lib.mkIf cfg.enable {
    services.udev.packages = [
      gravity-battery
      gravity-remix-scripts
    ];

    systemd = {
      packages = [
        gravity-battery
        gravity-remix-scripts
      ];
      tmpfiles.packages = [ gravity-remix-scripts ];
    };

    environment.etc = {
      "sysctl.d/90-gravity-power.conf".source =
        "${gravity-remix-scripts}/lib/sysctl.d/90-gravity-power.conf";

      # Force click always works, so tapping only adds accidental clicks.
      "xdg/kcminputrc" = lib.mkIf config.services.desktopManager.plasma6.enable {
        text = lib.mkDefault ''
          [Libinput][Defaults]
          TapToClick=false
        '';
      };
    };
  };
}
