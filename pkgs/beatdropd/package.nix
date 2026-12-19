{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeWrapper,
  udevCheckHook,
  bashNonInteractive,
  pipewire,
  coreutils,
  gnugrep,
  gnused,
  util-linux,
  systemd,
  gravity-firmware,
  nix-update-script,
}:

rustPlatform.buildRustPackage {
  pname = "beatdropd";
  version = "0.1.0-unstable-2026-12-09";

  src = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "beatdropd";
    rev = "f872eb0b1ba3c6ee429a5cbe2973b90be13d049f";
    hash = "sha256-7aAOtXkoUyxC58+KM9wnVVq4YWvJpkRPQIFhNDjKn6c=";
  };

  cargoHash = "sha256-bWYsIPBfYmPMn+T+72fMR7325l3lX1fe6FFBf4BPJNQ=";

  buildFeatures = [ "pipewire" ];

  postPatch = ''
    substituteInPlace deploy/beatdropd.service deploy/beatdropd-pipewire.service deploy/beatdropd-ensure-config \
      --replace-fail /usr/bin/beatdropd $out/bin/beatdropd
    substituteInPlace deploy/beatdropd-setup.service deploy/beatdropd-setup-online.service \
      --replace-fail /usr/libexec/beatdropd-ensure-config $out/libexec/beatdropd-ensure-config
    substituteInPlace deploy/beatdropd-ensure-config \
      --replace-fail /usr/bin/gravity-beatdrop-extract ${lib.getExe' gravity-firmware "gravity-beatdrop-extract"} \
      --replace-fail /usr/share/gravity-scripts ${gravity-firmware}/share/gravity-scripts
  '';

  nativeBuildInputs = [
    pkg-config
    makeWrapper
    udevCheckHook
  ];

  buildInputs = [
    bashNonInteractive
    pipewire
  ];

  postInstall = ''
    install -Dm644 deploy/beatdropd.service deploy/beatdropd-setup.service \
      deploy/beatdropd-setup-online.service -t $out/lib/systemd/system
    install -Dm644 deploy/beatdropd-pipewire.service -t $out/lib/systemd/user
    install -Dm644 deploy/95-beatdropd.rules -t $out/lib/udev/rules.d
    install -Dm644 deploy/99-beatdropd.conf -t $out/share/wireplumber/wireplumber.conf.d

    install -Dm755 deploy/beatdropd-ensure-config -t $out/libexec
    wrapProgram $out/libexec/beatdropd-ensure-config \
      --prefix PATH : ${
        lib.makeBinPath [
          coreutils
          gnugrep
          gnused
          util-linux
          systemd
        ]
      }
  '';

  doInstallCheck = true;

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "Speaker safety and tuning daemon for Apple Silicon Macs";
    homepage = "https://github.com/GravityLinux/beatdropd";
    license = lib.licenses.gpl2Plus;
    mainProgram = "beatdropd";
    platforms = lib.platforms.linux;
  };
}
