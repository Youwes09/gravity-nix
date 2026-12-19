final: prev: {
  asahi-va-driver-gravity = final.callPackage ./asahi-va-driver-gravity/package.nix { };
  avd-fw-gravity = final.callPackage ./avd-fw-gravity/package.nix { };
  beatdropd = final.callPackage ./beatdropd/package.nix { };
  gravity-audio = final.callPackage ./gravity-audio/package.nix { };
  gravity-battery = final.callPackage ./gravity-battery/package.nix { };
  gravity-firmware = final.callPackage ./gravity-firmware/package.nix { };
  gravity-remix-scripts = final.callPackage ./gravity-remix-scripts/package.nix { };
  liblzraven = final.callPackage ./liblzraven/package.nix { };
  linux-gravity = final.callPackage ./linux-gravity/package.nix {
    kernelPatches = [
      prev.kernelPatches.bridge_stp_helper
      prev.kernelPatches.request_key_helper
    ];
  };
  linuxPackages_gravity = prev.linuxPackagesFor final.linux-gravity;
  m1n1-gravity = final.callPackage ./m1n1-gravity/package.nix { };
  mesa-gravity = final.callPackage ./mesa-gravity/package.nix { };
  uboot-gravity = final.callPackage ./uboot-gravity/package.nix { };
}
