{ lib, pkgs, ... }:
{
  imports = [
    ./audio
    ./boot
    ./firmware
    ./graphics
    ./kernel
    ./platform
    ./video
  ];

  options.hardware.gravity = {
    enable = lib.mkEnableOption "Gravity Linux's support for Apple Silicon Macs";

    packages = lib.mkOption {
      type = lib.types.raw;
      default = import ../pkgs/scope.nix pkgs;
      defaultText = lib.literalMD "gravity-nix's packages, built with `pkgs`";
      example = lib.literalExpression ''
        (import "''${gravity-nix}/pkgs/scope.nix" pkgs).overrideScope (final: prev: {
          beatdropd = prev.beatdropd.overrideAttrs { src = ./beatdropd; };
        })
      '';
      description = "The package set the modules take gravity-nix's packages from.";
    };
  };
}
