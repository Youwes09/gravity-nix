{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware.gravity;
in
{
  imports = [
    ./audio
    ./boot
    ./firmware
    ./graphics
    ./kernel
    ./platform
    ./steam
    ./video
    ./widevine
    ./x86
  ];

  options.hardware.gravity = {
    enable = lib.mkEnableOption "Gravity Linux's support for Apple Silicon Macs";

    pkgsSystem = lib.mkOption {
      type = lib.types.str;
      default = "aarch64-linux";
      example = "x86_64-linux";
      description = ''
        The platform gravity-nix's packages are built on. Anything other
        than `aarch64-linux` cross-compiles them.
      '';
    };

    packages = lib.mkOption {
      type = lib.types.raw;
      default = import ../pkgs/scope.nix (
        if cfg.pkgsSystem == "aarch64-linux" then
          pkgs
        else
          import pkgs.path {
            localSystem.system = cfg.pkgsSystem;
            crossSystem.system = "aarch64-linux";
            inherit (config.nixpkgs) config;
          }
      );
      defaultText = lib.literalMD "gravity-nix's packages, built with `pkgs`, or cross-compiled on `pkgsSystem`";
      example = lib.literalExpression ''
        (import "''${gravity-nix}/pkgs/scope.nix" pkgs).overrideScope (final: prev: {
          mesa-gravity = prev.mesa-gravity.overrideAttrs (old: {
            patches = old.patches ++ [ ./mesa.patch ];
          });
        })
      '';
      description = "The package set the modules take gravity-nix's packages from.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.system == "aarch64-linux";
        message = "hardware.gravity only supports aarch64-linux machines, not ${pkgs.stdenv.hostPlatform.system}.";
      }
      {
        assertion = !(config.hardware.asahi.enable or false);
        message = "gravity-nix and nixos-apple-silicon both set up the kernel, boot and firmware; import only one of them.";
      }
    ];
  };
}
