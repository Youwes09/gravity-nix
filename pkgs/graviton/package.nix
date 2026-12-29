{
  lib,
  m1n1,
  fetchFromGitHub,
  nix-update-script,
}:

m1n1.overrideAttrs (
  finalAttrs: previousAttrs: {
    pname = "graviton";
    version = "2.0-unstable-2026-12-24";

    src = fetchFromGitHub {
      owner = "GravityLinux";
      repo = "bootloader";
      rev = "8ab345fcfbba23a64acda047004285ce296ac3ee";
      hash = "sha256-gHbIJTofyd9n1jbhAfE0caUIRzF61baKg7s+7YC6XZE=";
    };

    cargoDeps = previousAttrs.passthru.rustPlatform.fetchCargoVendor {
      inherit (finalAttrs) pname version;
      src = "${finalAttrs.src}/rust";
      sourceRoot = "rust";
      hash = "sha256-7G9aTQEiQ8ocsY0gSoBg9A2cusfqR4a1nhFikpWMXAA=";
    };

    # Stage 2 only; the macOS installer ships stage 1.
    makeFlags = lib.remove "CHAINLOADING=1" previousAttrs.makeFlags;
    buildFlags = [ "build/graviton.bin" ];

    installPhase = ''
      runHook preInstall

      install -Dm644 build/graviton.bin -t $out/lib/graviton/
      install -Dm644 LICENSE.* 3rdparty_licenses/LICENSE.* -t $out/share/doc/graviton/licenses/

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
        description = "Gravity Linux's bootloader, forked from m1n1";
        homepage = "https://github.com/GravityLinux/bootloader";
        license = previousAttrs.meta.license ++ [ lib.licenses.gpl2Only ];
        maintainers = [ ];
      };
  }
)
