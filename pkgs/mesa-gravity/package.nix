{
  lib,
  stdenv,
  buildPackages,
  mesa,
  fetchCrate,
  fetchFromGitHub,
  fetchurl,
  linkFarm,
  nix-update-script,
}:

let
  needNativeCLC = !stdenv.buildPlatform.canExecute stdenv.hostPlatform;
  nativeTools = (buildPackages.callPackage ./package.nix { }).cross_tools;

  # Regenerate with update-wraps.py.
  crates = linkFarm "mesa-gravity-rust-package-cache" (
    map (crate: {
      name = "${crate.pname}-${crate.version}.tar.gz";
      path = fetchCrate {
        inherit (crate) pname version hash;
        unpack = false;
      };
    }) (lib.importJSON ./wraps.json)
  );

  browserDrirc = fetchurl {
    url = "https://raw.githubusercontent.com/GravityLinux/packages/1dffad9b7bd75fe755b2afbd3cd996c2f698b619/gravity-platform-metapackage/10-asahi-browser-apple.conf";
    hash = "sha256-pTeTgTN3DuJShdVt2OCGR1ht2BmOwIYGp36rhLftiKM=";
  };
in
(mesa.override {
  galliumDrivers = [
    "asahi"
    "llvmpipe"
    "zink"
  ];
  vulkanDrivers = [
    "asahi"
    "gravity"
    "swrast"
  ];
}).overrideAttrs
  (
    finalAttrs: previousAttrs: {
      pname = "mesa-gravity";
      version = "26.3.1-unstable-2026-12-13";

      src = fetchFromGitHub {
        owner = "GravityLinux";
        repo = "mesa";
        rev = "997e7ee7894983cdfb109f0d024f4940d0f5fd2f";
        hash = "sha256-ylSb3Y1Ps8Pog+X2oPUYqKBGQreliJ70iey5xm2wrw0=";
      };

      patches = [ ./opencl.patch ];

      # VA needs a gallium driver from a vendor Apple machines do not have.
      mesonFlags = previousAttrs.mesonFlags ++ [ (lib.mesonEnable "gallium-va" false) ];

      postInstall = previousAttrs.postInstall + ''
        ${lib.optionalString (!needNativeCLC) "moveToOutput bin/gravity_clc $cross_tools"}
        install -Dm644 ${browserDrirc} $out/share/drirc.d/10-asahi-browser-apple.conf
      '';

      # Cross builds need this Mesa's gravity_clc, which nixpkgs' Mesa does not have.
      nativeBuildInputs =
        if needNativeCLC then
          lib.remove buildPackages.mesa.cross_tools previousAttrs.nativeBuildInputs ++ [ nativeTools ]
        else
          previousAttrs.nativeBuildInputs;
      disallowedRequisites = lib.optional needNativeCLC nativeTools;

      env = previousAttrs.env // {
        MESA_GIT_SHA1_OVERRIDE = finalAttrs.src.rev;
        MESON_PACKAGE_CACHE_DIR = crates;
      };

      passthru = previousAttrs.passthru // {
        updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };
      };

      meta = removeAttrs previousAttrs.meta [ "changelog" ] // {
        description = "Gravity Linux's Mesa, with the Asahi and Gravity drivers for Apple Silicon";
        homepage = "https://github.com/GravityLinux/mesa";
        maintainers = [ ];
      };
    }
  )
