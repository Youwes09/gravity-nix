{ config, lib, ... }:
let
  cfg = config.hardware.gravity.graphics;
in
{
  options.hardware.gravity.graphics = {
    enable = lib.mkEnableOption "Gravity Linux's Mesa, with the Asahi and Gravity GPU drivers" // {
      default = config.hardware.gravity.enable;
      defaultText = lib.literalExpression "config.hardware.gravity.enable";
    };
  };

  config = lib.mkIf cfg.enable {
    hardware.graphics =
      let
        inherit (config.hardware.gravity.packages) mesa-gravity;
      in
      {
        enable = lib.mkDefault true;
        package = mesa-gravity;
        extraPackages = [ mesa-gravity.opencl ];
      };
  };
}
