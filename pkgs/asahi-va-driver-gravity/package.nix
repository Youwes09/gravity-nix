{
  asahi-va-driver,
  fetchFromGitHub,
  nix-update-script,
}:

asahi-va-driver.overrideAttrs (previousAttrs: {
  pname = "asahi-va-driver-gravity";
  version = "2.0-unstable-2026-11-15";

  src = fetchFromGitHub {
    owner = "AsahiLinux";
    repo = "asahi-va-driver";
    rev = "60e1558f1585ebc9519843cb753e957a7cbb1373";
    hash = "sha256-Xe75FVAdX9aas8kuWXIkEAMmPLewsW9qeCJIx/zaNhQ=";
  };

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = previousAttrs.meta // {
    maintainers = [ ];
  };
})
