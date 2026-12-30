## About

This repository contains package expressions and NixOS modules for running NixOS on the Apple Silicon Macs supported by [Gravity Linux](https://gravitylinux.org). It packages Gravity's kernel, bootloader, firmware handling, Mesa, audio stack and platform quirks, and aims to match the Gravity Linux Fedora remix on everything hardware-specific.

This project is unofficial. It is not affiliated with or maintained by the Gravity Linux team, and problems with it should be reported here.

Only the 13-inch MacBook Air (M4, J713) has been tested.

## Usage

NixOS is not in the Gravity installer's catalog yet. To install by hand, put NixOS next to an existing Gravity Linux install and use its EFI system partition, mounted at `/boot`, with systemd-boot, GRUB or Limine.

Add the flake input:

```nix
gravity-nix = {
  url = "github:Youwes09/gravity-nix";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Then import the module and enable it:

```nix
imports = [ gravity-nix.nixosModules.default ];
hardware.gravity.enable = true;
```

All options are under `hardware.gravity`. Setting `hardware.gravity.pkgsSystem = "x86_64-linux"` cross-compiles the kernel and Mesa on an x86_64 builder.

The rest of Gravity's desktop support is enabled separately:
* `hardware.gravity.x86.enable` runs x86 programs through FEX with 4K pages, on a Fedora x86 root filesystem with Gravity's x86 Mesa.
* `programs.steam.enable` installs Gravity's launcher for Valve's native ARM64 Steam client, which downloads the client and Gravity's ARM64 Proton on first start.
* `services.flatpak.enable` also adds Gravity's Mesa to Flatpak runtimes.
* `hardware.gravity.widevine.enable` sets up Widevine in Firefox. `widevine-cdm` is unfree and has to be allowed. Chromium takes it with `chromium.override { enableWideVine = true; }`.

Every bootloader install also writes Graviton, Gravity's fork of m1n1, with the device trees and U-Boot to `graviton/boot.bin` on the ESP, and to `m1n1/boot.bin` if an older install still boots from it. Gravity Linux writes the same files when it updates its kernel. systemd-boot and GRUB install themselves as `EFI/BOOT/BOOTAA64.EFI`, which replaces Gravity's GRUB as the default; Gravity Linux can be kept in the systemd-boot menu with an entry for `/EFI/fedora/grubaa64.efi`. When the ESP is mounted at `/boot`, the boot menu keeps the last three generations, because each one can add a kernel and initrd to Gravity's 500 MB ESP; `boot.loader.systemd-boot.configurationLimit`, `boot.loader.grub.configurationLimit` or `boot.loader.limine.maxGenerations` changes this.

`nixosModules.image` is a base system for an image the Gravity installer can install, with the partitions of Gravity's own editions: it mounts the ESP the installer creates at `/boot/efi`, a 1 GB ext4 `/boot` labelled `nixos-boot` and a btrfs root labelled `nixos`, boots with GRUB keeping eight generations, and grows the root on first boot. `nixosModules.image-kde` adds Gravity's KDE edition, with Plasma Setup creating the first account. `nix build .#nixosConfigurations.gravity-kde.config.system.build.gravityPackage` builds the installer package: a zip of the files for the ESP under `esp/`, `boot.img` for the 1 GB boot partition, and `root.img` for a partition the installer may grow. The installed system rebuilds from `/etc/nixos/flake.nix`, which takes gravity-nix from this repository.

`main` follows nixos-unstable. Users of NixOS stable should use the `release-YY.MM` branch for their release.

This cannot be combined with [nixos-apple-silicon](https://github.com/nix-community/nixos-apple-silicon), which supports the M1 and M2 Macs.

## Updating and recovery

An installed image updates with `sudo nix flake update --flake /etc/nixos` followed by `sudo nixos-rebuild switch`.

When a bootloader install changes Graviton, the one it replaced is kept as `boot.bin.old` next to `boot.bin`. If the Mac no longer reaches the boot menu after an update, hold the power button to open Startup Options and start macOS. Then mount NixOS's ESP with `sudo diskutil mount` (`diskutil list` shows it), and copy `graviton/boot.bin.old` over `graviton/boot.bin` with `cp -X`, and the same in `m1n1/` if it exists.

An older generation picked in the boot menu starts with the newest Graviton and device trees. If its kernel needs its own, run `sudo /run/current-system/bin/switch-to-configuration boot` in it, which also makes it the default, and reboot.

## Credits

This is a repackaging of work done by others, mainly:
* [Gravity Linux](https://github.com/GravityLinux)'s kernel, Graviton bootloader, U-Boot patches, Mesa, beatdropd, firmware tools, x86 support and Steam launcher
* [Asahi Linux](https://asahilinux.org)'s m1n1, kernel, U-Boot and Mesa work, which Gravity Linux builds on
* [nixos-apple-silicon](https://github.com/nix-community/nixos-apple-silicon), whose structure, package-set options and initrd firmware loading this repository adapts

The Nix code in this repository is licensed under the MIT license as included in the [LICENSE](LICENSE) file. `pkgs/mesa-gravity/opencl.patch` and `pkgs/mesa-gravity/update-wraps.py` are adapted from nixpkgs (MIT, Copyright (c) 2003-2026 Eelco Dolstra and the Nixpkgs/NixOS contributors), as is the image's first-boot store registration from nixpkgs' SD image module. The initrd firmware loading is adapted from nixos-apple-silicon's `peripheral-firmware` module (MIT, Copyright (c) 2021 Thomas Watson) and dracut-gravity's `load-gravity-firmware.sh` (MIT, Copyright The Asahi Linux Contributors). The software that Nix builds is covered by its own licenses.
