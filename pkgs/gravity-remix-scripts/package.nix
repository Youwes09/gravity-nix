{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  makeWrapper,
  udevCheckHook,
  bashNonInteractive,
  coreutils,
  findutils,
  gnugrep,
  systemd,
  nix-update-script,
}:

stdenvNoCC.mkDerivation {
  pname = "gravity-remix-scripts";
  version = "20260915-unstable-2026-12-18";

  src = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "packages";
    rev = "1dffad9b7bd75fe755b2afbd3cd996c2f698b619";
    sparseCheckout = [ "gravity-remix-scripts" ];
    hash = "sha256-CQBUVnddNi8AMYCpJMgB0uQEb8yXFitl7Iub/o1QX2w=";
  };

  sourceRoot = "source/gravity-remix-scripts";

  postPatch = ''
    substituteInPlace 91-gravity-smc-restart.rules \
      --replace-fail /usr/libexec/gravity-remix-scripts $out/libexec/gravity-remix-scripts
    substituteInPlace gravity-usb4-sleep-inhibit@.service \
      --replace-fail /usr/share/doc $out/share/doc \
      --replace-fail /usr/bin/systemd-inhibit ${lib.getExe' systemd "systemd-inhibit"} \
      --replace-fail /usr/bin/sleep ${lib.getExe' coreutils "sleep"}
  '';

  nativeBuildInputs = [
    makeWrapper
    udevCheckHook
  ];
  buildInputs = [ bashNonInteractive ];

  # Only the hardware quirks; the swap, zswap, first-boot and KDE VRR pieces are Fedora choices.
  installPhase = ''
    runHook preInstall

    install -Dm644 -t $out/lib/udev/rules.d \
      90-gravity-usb4-sleep-inhibit.rules 91-gravity-smc-restart.rules
    install -Dm644 -t $out/lib/udev/hwdb.d 65-autosuspend-override-asahi.hwdb
    install -Dm644 -t $out/lib/systemd/system gravity-usb4-sleep-inhibit@.service
    install -Dm644 -t $out/lib/tmpfiles.d 60-gravity-mglru-min-ttl.conf
    install -Dm644 -t $out/lib/sysctl.d 90-gravity-power.conf
    install -Dm755 -t $out/lib/systemd/system-generators gravity-ecore-generator
    install -Dm755 -t $out/lib/systemd/user-generators gravity-ecore-user-generator
    install -Dm755 -t $out/libexec/gravity-remix-scripts smc-restart-quirk
    install -Dm644 -t $out/share/doc/gravity-remix-scripts SLEEP-POLICY.md

    runHook postInstall
  '';

  postFixup = ''
    for f in $out/lib/systemd/*-generators/* $out/libexec/gravity-remix-scripts/*; do
      wrapProgram "$f" --prefix PATH : ${
        lib.makeBinPath [
          coreutils
          findutils
          gnugrep
        ]
      }
    done
  '';

  doInstallCheck = true;

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "Gravity Linux's platform quirks for Apple Silicon Macs";
    homepage = "https://github.com/GravityLinux/packages/tree/main/gravity-remix-scripts";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
