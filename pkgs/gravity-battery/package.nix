{
  lib,
  stdenvNoCC,
  gravity-firmware,
  udevCheckHook,
  bashNonInteractive,
  coreutils,
}:

stdenvNoCC.mkDerivation {
  pname = "gravity-battery";
  inherit (gravity-firmware) version src;

  postPatch = ''
    substituteInPlace macsmc-battery/systemd/macsmc-battery-charge-control-end-threshold.service \
      --replace-fail "ExecStart=sh -c" "ExecStart=${lib.getExe' bashNonInteractive "sh"} -c" \
      --replace-fail '$(cat ' '$(${lib.getExe' coreutils "cat"} '
  '';

  nativeBuildInputs = [ udevCheckHook ];

  installPhase = ''
    runHook preInstall

    install -Dm644 -t $out/lib/systemd/system macsmc-battery/systemd/*
    install -Dm644 -t $out/lib/udev/rules.d macsmc-battery/udev/*

    runHook postInstall
  '';

  doInstallCheck = true;

  meta = {
    description = "Keeps the MacBook battery charge limit across reboots";
    homepage = "https://github.com/GravityLinux/scripts/tree/main/macsmc-battery";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
