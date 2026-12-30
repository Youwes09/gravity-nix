{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware.gravity.boot;
  inherit (config.boot.kernelPackages) kernel;

  # Gravity's ESP is 500 MB, and each generation in the boot menu can add an
  # uncompressed kernel and an initrd to it when it is also /boot.
  generations = lib.mkIf (config.boot.loader.efi.efiSysMountPoint == "/boot") (lib.mkDefault 3);

  # update-graviton from GravityLinux/scripts.
  bootBin =
    pkgs.runCommand "graviton-boot.bin"
      {
        options = lib.concatLines cfg.gravitonOptions;
        passAsFile = [ "options" ];
      }
      ''
        cat ${cfg.graviton}/lib/graviton/graviton.bin \
          ${kernel}/dtbs/apple/t6*.dtb \
          ${kernel}/dtbs/apple/t81*.dtb > $out
        gzip -nc ${cfg.uboot}/u-boot-nodtb.bin >> $out
        cat "$optionsPath" >> $out
      '';

  isBootEsp = pkgs.writeShellScript "gravity-is-boot-esp" ''
    [ "$(${pkgs.coreutils}/bin/tr -d '\0' < /proc/device-tree/chosen/gravity,efi-system-partition)" = "$1" ]
  '';

  # update-graviton keeps the previous boot.bin as boot.bin.old when it changes,
  # and keeps m1n1/boot.bin current for installs whose stage 1 still loads it.
  installBootBin = pkgs.writeShellScript "install-graviton-boot.bin" ''
    set -eu
    PATH=${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.diffutils
      ]
    }
    esp=${lib.escapeShellArg config.boot.loader.efi.efiSysMountPoint}

    install_target() {
      mkdir -p "$(dirname "$1")"
      cp ${bootBin} "$1.new"
      if [ -e "$1" ] && ! cmp -s "$1" "$1.new"; then
        cp --preserve=timestamps -f "$1" "$1.old"
      fi
      mv -f "$1.new" "$1"
    }

    install_target "$esp/graviton/boot.bin"
    if [ -d "$esp/m1n1" ]; then
      install_target "$esp/m1n1/boot.bin"
    fi
  '';
in
{
  imports = [
    (lib.mkRenamedOptionModule
      [ "hardware" "gravity" "boot" "m1n1" ]
      [ "hardware" "gravity" "boot" "graviton" ]
    )
    (lib.mkRenamedOptionModule
      [ "hardware" "gravity" "boot" "m1n1Options" ]
      [ "hardware" "gravity" "boot" "gravitonOptions" ]
    )
  ];

  options.hardware.gravity.boot = {
    enable = lib.mkEnableOption "installing Graviton and U-Boot as graviton/boot.bin on the ESP" // {
      default = config.hardware.gravity.enable;
      defaultText = lib.literalExpression "config.hardware.gravity.enable";
    };

    graviton = lib.mkOption {
      type = lib.types.package;
      default = config.hardware.gravity.packages.graviton;
      defaultText = lib.literalExpression "config.hardware.gravity.packages.graviton";
      description = "The Graviton stage 2 build to install.";
    };

    uboot = lib.mkOption {
      type = lib.types.package;
      default = config.hardware.gravity.packages.uboot-gravity;
      defaultText = lib.literalExpression "config.hardware.gravity.packages.uboot-gravity";
      description = "The U-Boot build Graviton loads.";
    };

    gravitonOptions = lib.mkOption {
      type = lib.types.listOf (lib.types.strMatching "(chosen\\..*|display|mitigations)=.*");
      default = [ ];
      example = [ "display=2560x1600" ];
      description = ''
        Lines appended to boot.bin for Graviton to read, as in Gravity's
        /etc/graviton.conf: `chosen.*=`, `display=` and `mitigations=` settings.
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
        message = "hardware.gravity.boot installs graviton/boot.bin from the systemd-boot, GRUB or Limine install hook; enable one of them.";
      }
    ];

    boot.loader = {
      systemd-boot = {
        extraInstallCommands = "${installBootBin}";
        configurationLimit = generations;
      };
      grub = {
        extraInstallCommands = "${installBootBin}";
        configurationLimit = generations;
        efiInstallAsRemovable = lib.mkDefault true;
      };
      limine = {
        extraInstallCommands = "${installBootBin}";
        maxGenerations = generations;
      };

      # U-Boot has no persistent EFI variables.
      efi.canTouchEfiVariables = lib.mkForce false;
    };

    # The installer names the ESP after the OS, so only Graviton's partition UUID finds it.
    services.udev.extraRules = ''
      SUBSYSTEM=="block", ENV{ID_PART_ENTRY_UUID}=="?*", PROGRAM="${isBootEsp} $env{ID_PART_ENTRY_UUID}", SYMLINK+="disk/gravity-esp"
    '';

    system.build.graviton = bootBin;
  };
}
