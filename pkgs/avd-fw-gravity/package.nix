{
  avd-fw,
  fetchFromGitHub,
  fetchpatch2,
  nix-update-script,
  codecs ? [ "all_free" ],
}:

(avd-fw.override { inherit codecs; }).overrideAttrs (previousAttrs: {
  pname = "avd-fw-gravity";
  version = "0.2-unstable-2026-11-28";

  src = fetchFromGitHub {
    owner = "sofus13";
    repo = "avd-fw";
    rev = "09e88568aebbb04c75a3ccb60e6e2ee41765da5e";
    hash = "sha256-VN/9kZ2ZMe3qc82iMJnuQwulRY2H694S5LFF/al1pQ4=";
  };

  patches = [
    (fetchpatch2 {
      url = "https://raw.githubusercontent.com/GravityLinux/packages/1dffad9b7bd75fe755b2afbd3cd996c2f698b619/avd-fw/0001-avd-cm3-keep-vector-table-first-and-lld-compat.patch";
      hash = "sha256-PP/CWGIOLVPBscRsGNLPoVp7JeyZw250UAE9yVx3kYE=";
    })
  ];

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = previousAttrs.meta // {
    description = "Firmware for the Apple Video Decoder, with Gravity Linux's M4 support";
    homepage = "https://github.com/sofus13/avd-fw";
    maintainers = [ ];
  };
})
