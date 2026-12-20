## About

This repository contains package expressions and NixOS modules for running NixOS on the Apple Silicon Macs supported by [Gravity Linux](https://gravitylinux.org). It packages Gravity's kernel, bootloader, firmware handling, Mesa, audio stack and platform quirks, and aims to match the Gravity Linux Fedora remix on everything hardware-specific.

This project is unofficial. It is not affiliated with or maintained by the Gravity Linux team, and problems with it should be reported here.

Only the 13-inch MacBook Air (M4, J713) has been tested.

## Usage

There is no installer yet. NixOS has to be installed next to an existing Gravity Linux install and use its EFI system partition, mounted at `/boot`, with systemd-boot, GRUB or Limine.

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

Every bootloader install also writes m1n1, the device trees and U-Boot to `m1n1/boot.bin` on the ESP. Gravity Linux writes the same file when it updates its kernel. systemd-boot and GRUB install themselves as `EFI/BOOT/BOOTAA64.EFI`, which replaces Gravity's GRUB as the default; Gravity Linux can be kept in the systemd-boot menu with an entry for `/EFI/fedora/grubaa64.efi`.

This cannot be combined with [nixos-apple-silicon](https://github.com/nix-community/nixos-apple-silicon), which supports the M1 and M2 Macs.

## Credits

This is a repackaging of work done by others, mainly:
* [Gravity Linux](https://github.com/GravityLinux)'s kernel, m1n1, U-Boot patches, Mesa, beatdropd and firmware tools
* [Asahi Linux](https://asahilinux.org)'s m1n1, kernel, U-Boot and Mesa work, which Gravity Linux builds on
* [nixos-apple-silicon](https://github.com/nix-community/nixos-apple-silicon), whose structure this repository follows

The Nix code in this repository is licensed under the MIT license as included in the [LICENSE](LICENSE) file. `pkgs/mesa-gravity/opencl.patch` and `pkgs/mesa-gravity/update-wraps.py` are adapted from nixpkgs (MIT, Copyright (c) 2003-2026 Eelco Dolstra and the Nixpkgs/NixOS contributors), and the initrd firmware loader is based on dracut-gravity's `load-gravity-firmware.sh` (MIT, Copyright The Asahi Linux Contributors). The software that Nix builds is covered by its own licenses.
