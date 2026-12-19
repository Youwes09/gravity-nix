{
  lib,
  m1n1,
  fetchFromGitHub,
  nix-update-script,
}:

let
  artwork = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "artwork";
    rev = "e613a87e526f8fec439c4129e69dd2821b38d258";
    sparseCheckout = [
      "logos/png_128"
      "logos/png_256"
    ];
    hash = "sha256-cJ3dzNr4Ew1Q+IUIMzC6sA811mkZ/GyWJhR+IbjeTro=";
  };
in
(m1n1.override { customLogo = null; }).overrideAttrs (
  finalAttrs: previousAttrs: {
    pname = "m1n1-gravity";
    version = "1.6.1-unstable-2026-12-12";

    src = fetchFromGitHub {
      owner = "GravityLinux";
      repo = "bootloader";
      rev = "fb1d12f4cb3105052c784507516f923fa59b0afe";
      hash = "sha256-vLafjDQD1iFBks0HrdJEyi2Qb06WL/Q8Q96Er1lFghw=";
    };

    cargoDeps = previousAttrs.passthru.rustPlatform.fetchCargoVendor {
      inherit (finalAttrs) pname version;
      src = "${finalAttrs.src}/rust";
      sourceRoot = "rust";
      hash = "sha256-7G9aTQEiQ8ocsY0gSoBg9A2cusfqR4a1nhFikpWMXAA=";
    };

    postPatch = ''
      cp ${artwork}/logos/png_128/GravityLinux_logomark.png data/gravity_128.png
      cp ${artwork}/logos/png_256/GravityLinux_logomark.png data/gravity_256.png
    '';

    # Stage 2 only; the macOS installer ships stage 1.
    makeFlags = lib.remove "CHAINLOADING=1" previousAttrs.makeFlags ++ [ "LOGO=gravity" ];

    installPhase = ''
      runHook preInstall

      install -Dm644 build/m1n1.bin -t $out/lib/m1n1/
      install -Dm644 LICENSE.* 3rdparty_licenses/LICENSE.* -t $out/share/doc/m1n1/licenses/

      runHook postInstall
    '';

    passthru = previousAttrs.passthru // {
      updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };
    };

    meta =
      removeAttrs previousAttrs.meta [
        "changelog"
        "longDescription"
      ]
      // {
        description = "Gravity Linux fork of m1n1, the Apple Silicon bootloader";
        homepage = "https://github.com/GravityLinux/bootloader";
        license = previousAttrs.meta.license ++ [ lib.licenses.cc-by-40 ];
        maintainers = [ ];
      };
  }
)
