final: _prev: {
  beatdropd = final.callPackage ./beatdropd/package.nix { };
  gravity-audio = final.callPackage ./gravity-audio/package.nix { };
  gravity-firmware = final.callPackage ./gravity-firmware/package.nix { };
  liblzraven = final.callPackage ./liblzraven/package.nix { };
}
