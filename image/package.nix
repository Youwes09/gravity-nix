# The zip the Gravity installer downloads: the files it copies to the ESP, and a
# root image it writes to the partition it grows.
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
  systemd-boot = "${config.systemd.package}/lib/systemd/boot/efi/systemd-boot${efiArch}.efi";
  registration = "/nix-path-registration";

  # systemd-boot's installer deletes nixos-* entries and EFI/nixos/ files of no
  # generation, so the first rebuild replaces these.
  entry = pkgs.writeText "nixos-image.conf" ''
    title ${config.system.nixos.distroName}
    linux /EFI/nixos/image-kernel.efi
    initrd /EFI/nixos/image-initrd.efi
    options init=${toplevel}/init ${toString config.boot.kernelParams}
  '';

  esp = pkgs.linkFarm "esp" (
    lib.mapAttrsToList (name: path: { inherit name path; }) (
      {
        "EFI/BOOT/BOOT${lib.toUpper efiArch}.EFI" = systemd-boot;
        "EFI/systemd/systemd-boot${efiArch}.efi" = systemd-boot;
        "EFI/nixos/image-kernel.efi" = "${toplevel}/kernel";
        "EFI/nixos/image-initrd.efi" = "${toplevel}/initrd";
        "loader/entries/nixos-image.conf" = entry;
      }
      // cfg.esp
    )
  );
in
{
  imports = [ "${modulesPath}/image/repart.nix" ];

  options.gravity.image = {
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
      partitions.root = {
        storePaths = [ toplevel ];
        contents = {
          ${registration}.source = "${pkgs.closureInfo { rootPaths = [ toplevel ]; }}/registration";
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
          ln -s ${config.system.build.image}/${config.image.baseName}.root.raw root.img
          size=$(stat -L -c %s root.img)
          if [ $((size % 4096)) -ne 0 ]; then
            echo "root.img is $size bytes, not a multiple of 4 KiB" >&2
            exit 1
          fi
          zip -r $out esp root.img
        '';
  };
}
