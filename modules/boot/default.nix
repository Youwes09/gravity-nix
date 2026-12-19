{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware.gravity.boot;
  inherit (config.boot.kernelPackages) kernel;

  # update-m1n1 from GravityLinux/scripts.
  bootBin =
    pkgs.runCommand "m1n1-boot.bin"
      {
        options = lib.concatLines cfg.m1n1Options;
        passAsFile = [ "options" ];
      }
      ''
        cat ${cfg.m1n1}/lib/m1n1/m1n1.bin \
          ${kernel}/dtbs/apple/t6*.dtb \
          ${kernel}/dtbs/apple/t81*.dtb > $out
        gzip -nc ${cfg.uboot}/u-boot-nodtb.bin >> $out
        cat "$optionsPath" >> $out
      '';

  # update-m1n1 keeps the previous boot.bin as boot.bin.old when it changes.
  installBootBin = pkgs.writeShellScript "install-m1n1-boot.bin" ''
    set -eu
    PATH=${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.diffutils
      ]
    }
    target=${lib.escapeShellArg config.boot.loader.efi.efiSysMountPoint}/m1n1/boot.bin
    mkdir -p "$(dirname "$target")"
    cp ${bootBin} "$target.new"
    if [ -e "$target" ] && ! cmp -s "$target" "$target.new"; then
      cp --preserve=timestamps -f "$target" "$target.old"
    fi
    mv -f "$target.new" "$target"
  '';
in
{
  options.hardware.gravity.boot = {
    enable = lib.mkEnableOption "installing m1n1 and U-Boot as m1n1/boot.bin on the ESP" // {
      default = config.hardware.gravity.enable;
      defaultText = lib.literalExpression "config.hardware.gravity.enable";
    };

    m1n1 = lib.mkOption {
      type = lib.types.package;
      default = config.hardware.gravity.packages.m1n1-gravity;
      defaultText = lib.literalExpression "config.hardware.gravity.packages.m1n1-gravity";
      description = "The m1n1 stage 2 build to install.";
    };

    uboot = lib.mkOption {
      type = lib.types.package;
      default = config.hardware.gravity.packages.uboot-gravity;
      defaultText = lib.literalExpression "config.hardware.gravity.packages.uboot-gravity";
      description = "The U-Boot build m1n1 loads.";
    };

    m1n1Options = lib.mkOption {
      type = lib.types.listOf (lib.types.strMatching "(chosen\\..*|display|mitigations)=.*");
      default = [ ];
      example = [ "display=2560x1600" ];
      description = ''
        Lines appended to boot.bin for m1n1 to read, as in Gravity's
        /etc/m1n1.conf: `chosen.*=`, `display=` and `mitigations=` settings.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion =
          config.boot.loader.systemd-boot.enable
          || config.boot.loader.grub.enable
          || config.boot.loader.limine.enable;
        message = "hardware.gravity.boot installs m1n1/boot.bin from the systemd-boot, GRUB or Limine install hook; enable one of them.";
      }
    ];

    boot.loader = {
      grub.extraInstallCommands = "${installBootBin}";
      systemd-boot.extraInstallCommands = "${installBootBin}";
      limine.extraInstallCommands = "${installBootBin}";

      # U-Boot has no persistent EFI variables.
      efi.canTouchEfiVariables = lib.mkForce false;
      grub.efiInstallAsRemovable = lib.mkDefault true;
    };

    system.build.m1n1 = bootBin;
  };
}
