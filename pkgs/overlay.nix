final: prev: {
  asahi-va-driver-gravity = final.callPackage ./asahi-va-driver-gravity/package.nix { };
  avd-fw-gravity = final.callPackage ./avd-fw-gravity/package.nix { };
  beatdropd = final.callPackage ./beatdropd/package.nix { };
  fex-emu-rootfs-fedora = final.callPackage ./fex-emu-rootfs-fedora/package.nix { };
  graviton = final.callPackage ./graviton/package.nix { };
  gravity-audio = final.callPackage ./gravity-audio/package.nix { };
  gravity-battery = final.callPackage ./gravity-battery/package.nix { };
  gravity-firmware = final.callPackage ./gravity-firmware/package.nix { };
  gravity-flatpak-graphics = final.callPackage ./gravity-flatpak-graphics/package.nix { };
  gravity-remix-scripts = final.callPackage ./gravity-remix-scripts/package.nix { };
  gravity-x86 = final.callPackage ./gravity-x86/package.nix { };
  liblzraven = final.callPackage ./liblzraven/package.nix { };
  linux-gravity = final.callPackage ./linux-gravity/package.nix {
    kernelPatches = [
      prev.kernelPatches.bridge_stp_helper
      prev.kernelPatches.request_key_helper
    ];
  };
  linuxPackages_gravity = prev.linuxPackagesFor final.linux-gravity;
  mesa-fex-guest = final.callPackage ./mesa-fex-guest/package.nix { };
  mesa-gravity = final.callPackage ./mesa-gravity/package.nix { };
  # Imported rather than called, which would replace the override of nixpkgs'
  # Steam that programs.steam uses.
  steam-gravity = import ./steam-gravity/package.nix {
    inherit (final)
      steam
      buildFHSEnv
      steam-gravity-unwrapped
      mesa-fex-guest
      ;
  };
  steam-gravity-unwrapped = final.callPackage ./steam-gravity-unwrapped/package.nix { };
  uboot-gravity = final.callPackage ./uboot-gravity/package.nix { };
}
