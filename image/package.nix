# The zip the Gravity installer downloads: the files it copies to the ESP, and the
# boot and root images it writes to its partitions.
{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:
let
  cfg = config.gravity.image;
  inherit (pkgs.stdenv.hostPlatform) efiArch;
  inherit (config.system.build) toplevel;
  inherit (pkgs.grub2_efi) grubTarget;
  registration = "/nix-path-registration";
  bootLabel = "nixos-boot";

  # NixOS's GRUB installer replaces EFI/BOOT and deletes kernels/ files of no
  # generation, so the first rebuild replaces these. It deletes them first, so
  # NixOS's menu is used as soon as it exists.
  grubConfig = pkgs.writeText "grub.cfg" ''
    insmod part_gpt
    insmod ext2
    search --no-floppy --label ${bootLabel} --set=root
    if [ -f /grub/grub.cfg ]; then
      configfile /grub/grub.cfg
    fi
    linux /kernels/image-kernel init=${toplevel}/init ${toString config.boot.kernelParams}
    initrd /kernels/image-initrd
    boot
  '';

  grub = pkgs.runCommand "grub-image" { nativeBuildInputs = [ pkgs.buildPackages.grub2_efi ]; } ''
    grub-mkstandalone -O ${grubTarget} -d ${pkgs.grub2_efi}/lib/grub/${grubTarget} \
      --locales= --fonts= --themes= -o $out "boot/grub/grub.cfg=${grubConfig}"
  '';

  flake = pkgs.writeText "flake.nix" ''
    {
      inputs.gravity-nix.url = "${cfg.flake}";

      outputs =
        { gravity-nix, ... }:
        {
          nixosConfigurations.${config.networking.hostName} = gravity-nix.inputs.nixpkgs.lib.nixosSystem {
            modules = [
              gravity-nix.nixosModules.${cfg.module}
              ./configuration.nix
            ];
          };
        };
    }
  '';

  configuration = pkgs.writeText "configuration.nix" ''
    { ... }:
    {
      system.stateVersion = "${config.system.stateVersion}";
    }
  '';

  esp = pkgs.linkFarm "esp" (
    lib.mapAttrsToList (name: path: { inherit name path; }) (
      {
        "EFI/BOOT/BOOT${lib.toUpper efiArch}.EFI" = grub;
      }
      // cfg.esp
    )
  );
in
{
  imports = [ "${modulesPath}/image/repart.nix" ];

  options.gravity.image = {
    flake = lib.mkOption {
      type = lib.types.str;
      default = "github:Youwes09/gravity-nix/release-26.11";
      description = "The flake the installed system's /etc/nixos/flake.nix takes gravity-nix from.";
    };

    module = lib.mkOption {
      type = lib.types.str;
      default = "image";
      description = "The gravity-nix NixOS module the installed system is built from.";
    };

    esp = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = { };
      description = "Further files for the ESP, by their path in it.";
    };
  };

  config = {
    image.repart = {
      enable = true;
      name = "gravity";
      split = true;
      partitions = {
        boot = {
          contents = {
            "/kernels/image-kernel".source = "${toplevel}/kernel";
            "/kernels/image-initrd".source = "${toplevel}/initrd";
          };
          repartConfig = {
            Type = "linux-generic";
            Format = "ext4";
            Label = bootLabel;
            SizeMinBytes = "1G";
            SizeMaxBytes = "1G";
            SplitName = "boot";
          };
        };
        root = {
          storePaths = [ toplevel ];
          contents = {
            ${registration}.source = "${pkgs.closureInfo { rootPaths = [ toplevel ]; }}/registration";
            "/etc/nixos/flake.nix".source = flake;
            "/etc/nixos/configuration.nix".source = configuration;
          };
          repartConfig = {
            Type = "root";
            Format = "btrfs";
            Label = "nixos";
            Minimize = "guess";
            SplitName = "root";
          };
        };
      };
    };

    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];

    systemd.services.gravity-image-register = {
      description = "Register the image's Nix store";
      unitConfig = {
        DefaultDependencies = false;
        ConditionPathExists = registration;
      };
      wantedBy = [ "sysinit.target" ];
      before = [
        "sysinit.target"
        "shutdown.target"
        "nix-daemon.socket"
        "nix-daemon.service"
      ];
      after = [ "local-fs.target" ];
      conflicts = [ "shutdown.target" ];
      restartIfChanged = false;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        ${lib.getExe' config.nix.package.out "nix-store"} --load-db < ${registration}
        touch /etc/NIXOS
        ${lib.getExe' config.nix.package.out "nix-env"} -p /nix/var/nix/profiles/system --set /run/current-system
        rm -f ${registration}
      '';
    };

    system.build.gravityPackage =
      pkgs.runCommand "${config.image.baseName}.zip" { nativeBuildInputs = [ pkgs.buildPackages.zip ]; }
        ''
          ln -s ${esp} esp
          for part in boot root; do
            ln -s ${config.system.build.image}/${config.image.baseName}.$part.raw $part.img
            size=$(stat -L -c %s $part.img)
            if [ $((size % 4096)) -ne 0 ]; then
              echo "$part.img is $size bytes, not a multiple of 4 KiB" >&2
              exit 1
            fi
          done
          zip -r $out esp boot.img root.img
        '';
  };
}
