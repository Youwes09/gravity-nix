{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  triforce-lv2,
  nix-update-script,
}:

stdenvNoCC.mkDerivation {
  pname = "gravity-audio";
  version = "1-unstable-2026-12-18";

  src = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "packages";
    rev = "1dffad9b7bd75fe755b2afbd3cd996c2f698b619";
    sparseCheckout = [ "gravity-audio" ];
    hash = "sha256-t0ve2AFP4sy6z+zbwbJ2xFr2rK7Q7T68X7yt3gKPNrw=";
  };

  sourceRoot = "source/gravity-audio";

  postPatch = ''
    substituteInPlace wireplumber-gravity-audio.conf \
      --replace-fail /usr/share/gravity-audio $out/share/gravity-audio
  '';

  installPhase = ''
    runHook preInstall

    ucm=$out/share/alsa/ucm2/conf.d
    for board in j713 j715 j604; do
      install -Dm644 macaudio-$board-HiFi.conf $ucm/macaudio/$board/HiFi.conf
      install -Dm644 macaudio-$board-Headphones.conf $ucm/macaudio/$board/Headphones.conf
    done
    install -Dm644 macaudio-j713.conf "$ucm/macaudio/MacBook Air J713.conf"
    install -Dm644 macaudio-j715.conf "$ucm/macaudio/MacBook Air J715 Headphones.conf"
    install -Dm644 macaudio-j604.conf "$ucm/macaudio/MacBook Pro J604.conf"
    install -Dm644 aop_audio-j713.conf "$ucm/aop_audio/MacBook Air J713 High-Power Audio Interface.conf"
    install -Dm644 aop_audio-j715.conf "$ucm/aop_audio/MacBook Air J715 High-Power Audio Interface.conf"
    install -Dm644 aop_audio-j604.conf "$ucm/aop_audio/MacBook Pro J604 High-Power Audio Interface.conf"
    install -Dm644 aop_audio-j614.conf "$ucm/aop_audio/MacBook Pro J614 High-Power Audio Interface.conf"
    install -Dm644 aop_audio-j616.conf "$ucm/aop_audio/MacBook Pro J616 High-Power Audio Interface.conf"

    install -Dm644 wireplumber-gravity-audio.conf \
      $out/share/wireplumber/wireplumber.conf.d/99-gravity-audio.conf
    install -Dm644 mic-air.json mic-mbp.json -t $out/share/gravity-audio

    runHook postInstall
  '';

  passthru = {
    requiredLv2Packages = [ triforce-lv2 ];
    updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };
  };

  meta = {
    description = "Headphone and microphone profiles for the M4 family of Apple Silicon Macs";
    homepage = "https://github.com/GravityLinux/packages/tree/main/gravity-audio";
    license = with lib.licenses; [
      mit
      bsd3
    ];
    platforms = lib.platforms.linux;
  };
}
