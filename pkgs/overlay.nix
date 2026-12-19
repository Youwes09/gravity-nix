final: _prev: {
  gravity-firmware = final.callPackage ./gravity-firmware/package.nix { };
  liblzraven = final.callPackage ./liblzraven/package.nix { };
}
