{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "liblzraven";
  version = "0.1.0-unstable-2026-12-19";

  src = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "liblzraven-rs";
    rev = "72d9fe1890eb85b120904ebbd7a80c69902a5063";
    hash = "sha256-kqkDfSZl3b35Cv1r9AaLbYcBzkRzR6im891DoQ2pQdo=";
  };

  cargoHash = "sha256-H9vNkp2T7gnU+QqDDp9DdMngC/UvixAgrcRLKIbkoFU=";

  outputs = [
    "out"
    "dev"
  ];

  postInstall = ''
    rm $out/lib/liblzraven.a
    mv $out/lib/liblzraven.so $out/lib/liblzraven.so.0
    ln -s liblzraven.so.0 $out/lib/liblzraven.so

    install -Dm644 include/lzraven.h -t $dev/include
    mkdir -p $dev/lib/pkgconfig
    cat > $dev/lib/pkgconfig/lzraven.pc <<EOF
    Name: liblzraven
    Description: ${finalAttrs.meta.description}
    Version: ${finalAttrs.version}
    Libs: -L$out/lib -llzraven
    Cflags: -I$dev/include
    EOF
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "Encoder and decoder for Apple's LZRAVEN compression and pbzm OTA containers";
    homepage = "https://github.com/GravityLinux/liblzraven-rs";
    license = lib.licenses.gpl2Plus;
    mainProgram = "lzraven";
    platforms = lib.platforms.linux;
  };
})
