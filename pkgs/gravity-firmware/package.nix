{
  lib,
  python3Packages,
  bashNonInteractive,
  fetchFromGitHub,
  makeWrapper,
  coreutils,
  gnugrep,
  gnused,
  gnutar,
  gzip,
  util-linux,
  lzfse,
  liblzraven,
  nix-update-script,
}:

python3Packages.buildPythonApplication {
  pname = "gravity-firmware";
  version = "0.1-unstable-2026-12-19";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "scripts";
    rev = "b34d5aed4d627e311142d194c9a8bd48bb8a7954";
    hash = "sha256-sdk1kAtfy5hlurDYAxIOWqFjw0WLKTuLQOT1BQ3Dwyw=";
  };

  postPatch = ''
    rm gravity_firmware/asn1.py

    substituteInPlace gravity_firmware/img4.py \
      --replace-fail 'CDLL("liblzfse.so.1")' 'CDLL("${lib.getLib lzfse}/lib/liblzfse.so")'
    substituteInPlace gravity_firmware/lzraven.py \
      --replace-fail '("liblzraven.so.0", "liblzraven.so")' '("${lib.getLib liblzraven}/lib/liblzraven.so.0",)'
    substituteInPlace gravity-fwupdate \
      --replace-fail /usr/share/gravity-scripts $out/share/gravity-scripts
    substituteInPlace gravity-fwupdate tests/fake-fwextract \
      --replace-fail /usr/lib/firmware /run/current-system/firmware
  '';

  build-system = [ python3Packages.setuptools ];

  dependencies = [ python3Packages.asn1 ];

  nativeBuildInputs = [ makeWrapper ];

  buildInputs = [ bashNonInteractive ];

  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [
      gnutar
      gzip
    ])
  ];

  postInstall = ''
    install -Dm644 functions.sh -t $out/share/gravity-scripts
    install -Dm755 gravity-fwupdate -t $out/bin
    wrapProgram $out/bin/gravity-fwupdate \
      --prefix PATH : ${
        lib.makeBinPath [
          coreutils
          gnugrep
          gnused
          util-linux
        ]
      }:$out/bin
  '';

  nativeCheckInputs = [ python3Packages.pytestCheckHook ];

  preCheck = ''
    sh tests/test-fwupdate.sh
  '';

  enabledTestPaths = [ "tests" ];

  disabledTests = [
    # Runs with PYTHONPATH limited to a Makefile install, which lacks the unbundled asn1.
    "test_installed_launcher_and_profiles_outside_checkout"
  ];

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "Firmware and speaker tuning extractors for Gravity Linux on Apple Silicon Macs";
    homepage = "https://github.com/GravityLinux/scripts";
    license = with lib.licenses; [
      mit
      gpl2Plus
    ];
    mainProgram = "gravity-fwextract";
    platforms = lib.platforms.linux;
  };
}
