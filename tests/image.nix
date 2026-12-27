{ hostPkgs, ... }:
{
  name = "gravity-image";

  nodes.machine =
    { lib, ... }:
    {
      imports = [ ../image/package.nix ];

      system.switch.enable = true;

      boot.loader = {
        systemd-boot.enable = true;
        efi.canTouchEfiVariables = false;
      };

      virtualisation = {
        directBoot.enable = false;
        mountHostNixStore = false;
        useEFIBoot = true;
        fileSystems = lib.mkForce {
          "/" = {
            device = "/dev/disk/by-label/nixos";
            fsType = "btrfs";
            options = [ "x-systemd.growfs" ];
          };
          "/boot" = {
            device = "/dev/disk/by-label/ESP";
            fsType = "vfat";
          };
        };
      };
    };

  testScript =
    { nodes, ... }:
    let
      # Lays the package out as the installer does, with room for the root to grow.
      disk =
        hostPkgs.runCommand "gravity-installed-disk"
          {
            nativeBuildInputs = with hostPkgs; [
              dosfstools
              mtools
              unzip
              util-linux
            ];
          }
          ''
            unzip -q ${nodes.machine.system.build.gravityPackage}
            esp=$((256 * 1024 * 1024))
            root=$(($(stat -c %s root.img) + 512 * 1024 * 1024))
            truncate -s $((esp + root + 2 * 1024 * 1024)) $out
            sfdisk $out <<EOF
            label: gpt
            start=2048, size=$((esp / 512)), type=U
            size=$((root / 512)), type=L
            EOF
            truncate -s $esp esp.img
            mkfs.vfat -n ESP esp.img
            mcopy -si esp.img esp/* ::
            dd if=esp.img of=$out bs=1M seek=1 conv=notrunc
            dd if=root.img of=$out bs=1M seek=$((1 + esp / 1024 / 1024)) conv=notrunc
          '';
    in
    ''
      import os
      import subprocess
      import tempfile

      image = tempfile.NamedTemporaryFile()
      subprocess.run(["${nodes.machine.virtualisation.qemu.package}/bin/qemu-img", "create", "-f", "qcow2", "-b", "${disk}", "-F", "raw", image.name], check=True)
      os.environ["NIX_DISK_IMAGE"] = image.name

      machine.wait_for_unit("multi-user.target")

      with subtest("the store is registered and the system has a profile"):
          machine.succeed("test ! -e /nix-path-registration")
          machine.succeed("nix-store --verify-path $(readlink -f /run/current-system)")
          machine.succeed("test $(readlink -f /nix/var/nix/profiles/system) = $(readlink -f /run/current-system)")

      with subtest("the root grows into its partition"):
          machine.succeed('test "$(btrfs filesystem show --raw / | awk \'/devid/ { print $4 }\')" = "$(lsblk -bndo SIZE /dev/disk/by-label/nixos)"')

      with subtest("the system can be rebuilt from /etc/nixos"):
          machine.succeed("nix-instantiate --parse /etc/nixos/flake.nix")
          machine.succeed("grep -q 'stateVersion = \"${nodes.machine.system.stateVersion}\"' /etc/nixos/configuration.nix")

      with subtest("the first bootloader install replaces the image's entry"):
          machine.succeed("/run/current-system/bin/switch-to-configuration boot")
          machine.succeed("test ! -e /boot/loader/entries/nixos-image.conf")
          machine.succeed("test ! -e /boot/EFI/nixos/image-kernel.efi")
          machine.succeed("ls /boot/loader/entries/nixos-*.conf")
          machine.shutdown()
          machine.start()
          machine.wait_for_unit("multi-user.target")
          machine.succeed("bootctl status | grep -E 'Current Entry: nixos-[0-9a-f]{64}'")
    '';
}
