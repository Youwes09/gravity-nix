# gravity-nix

NixOS modules and packages for the Apple Silicon Macs that
[Gravity Linux](https://gravitylinux.org) supports. It brings over the same
pieces as Gravity's Fedora remix: the kernel, m1n1 and U-Boot, the vendor
firmware loader, Mesa with the Asahi and Gravity GPU drivers, beatdropd and
Gravity's audio profiles, video decoding and the platform quirks.

**This is unofficial.** It is not made or maintained by the Gravity Linux core
team, and problems with it should be reported here, not to Gravity Linux.

## Status

Tested on a 13" MacBook Air (M4, J713): Plasma on Wayland, Wi-Fi, GPU
acceleration, video decoding, speakers, suspend, keyboard and trackpad.
Other M4 boards are untested.

There is no installer image yet. For now NixOS goes next to an existing Gravity
Linux install, on its own partition or btrfs subvolume, and shares that
install's EFI system partition.

## Usage

Add the flake, import its module and turn it on. That is all the hardware
support needs; the rest of the configuration is your own.

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    gravity-nix = {
      url = "github:Youwes09/gravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, gravity-nix, ... }:
    {
      nixosConfigurations.mac = nixpkgs.lib.nixosSystem {
        modules = [
          gravity-nix.nixosModules.default
          { hardware.gravity.enable = true; }
          ./configuration.nix
        ];
      };
    };
}
```

Mount the EFI system partition the Gravity installer made at `/boot` and use
systemd-boot, GRUB or Limine:

```nix
{
  boot.loader.systemd-boot.enable = true;
  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/XXXX-XXXX";
    fsType = "vfat";
  };
}
```

Whenever NixOS installs its bootloader (`nixos-rebuild switch` or `boot`), it
also writes m1n1, the device trees and U-Boot to `m1n1/boot.bin` on that
partition, and keeps the previous one as `boot.bin.old`.

Gravity's Fedora writes the same `m1n1/boot.bin` when it installs a kernel,
so whichever system updated last provides m1n1, the device trees and U-Boot for
both. systemd-boot and GRUB also install themselves as `EFI/BOOT/BOOTAA64.EFI`,
which is what U-Boot starts, so Fedora's GRUB is no longer the default. To
keep Fedora in the systemd-boot menu:

```nix
boot.loader.systemd-boot.extraEntries."gravity-fedora.conf" = ''
  title Gravity Linux (Fedora)
  efi /EFI/fedora/grubaa64.efi
'';
```

Without flakes, `default.nix` gives the same outputs through flake-compat.

## Options

Everything lives under `hardware.gravity`. `audio`, `boot`, `graphics`,
`platform` and `video` each have their own `enable`, and the firmware loader
has `firmware.loadFromEsp` and `firmware.update.enable`. All of them follow
`hardware.gravity.enable`. The ones you are most likely to change:

- `video.codecs`: `[ "all" ]` adds H.264 and HEVC decoding, which are
  patent-encumbered and off by default.
- `firmware.update.fetchFromApple`: whether firmware updates may download
  missing pieces from Apple's servers, as Gravity does. On by default.
- `boot.m1n1Options`: `chosen.*=`, `display=` and `mitigations=` lines for
  m1n1, as in Gravity's `/etc/m1n1.conf`.
- `pkgsSystem`: see below.

## Building on another machine

The kernel and Mesa take a long time to build on a Mac. With

```nix
hardware.gravity.pkgsSystem = "x86_64-linux";
```

they are cross-compiled on x86_64 instead. Those builds can only run on an
x86_64 machine, so either add one to the Mac's `nix.buildMachines`, or build
the whole system on the x86_64 machine and push it:

```sh
nixos-rebuild switch --flake .#mac --target-host you@mac --sudo
```

The rest of the system is still built for aarch64, so the second way needs
that machine to run aarch64 builds too, for example with
`boot.binfmt.emulatedSystems = [ "aarch64-linux" ];` on NixOS.

## Not with nixos-apple-silicon

[nixos-apple-silicon](https://github.com/nix-community/nixos-apple-silicon)
covers the M1 and M2 Macs with Asahi Linux's kernel and bootloader. Both
projects replace the same parts of the system, so a configuration that
imports both fails to build.

## License

The Nix code here is under the MIT license (see `LICENSE`). The software it
packages keeps its own license.

`pkgs/mesa-gravity/opencl.patch` and `pkgs/mesa-gravity/update-wraps.py` are
adapted from nixpkgs, Copyright (c) 2003-2026 Eelco Dolstra and the
Nixpkgs/NixOS contributors. The initrd firmware loader follows
dracut-gravity's `load-gravity-firmware.sh`, Copyright The Asahi Linux
Contributors. Both are under the MIT license as well.
