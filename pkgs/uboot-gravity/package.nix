{
  buildUBoot,
  fetchFromGitHub,
}:

let
  packages = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "packages";
    rev = "83d2086ce5ce11affe7091d3e05f1adb1fd43646";
    sparseCheckout = [ "uboot-tools" ];
    hash = "sha256-iUGuBEEX9Rolzpv5pv8muzdhnP46cP0dJ9z0BBvggvg=";
  };

  local = name: "${packages}/uboot-tools/${name}.patch";
in
buildUBoot {
  pname = "uboot-gravity";
  version = "2026.07";

  src = fetchFromGitHub {
    owner = "u-boot";
    repo = "u-boot";
    tag = "v2026.07";
    hash = "sha256-MJf4+MifD7Bzb2Fz11lIgFOaiAPgSbFnbM0Q3k5xWwQ=";
  };

  # Gravity's uboot-tools.spec, in patch number order.
  extraPatches = [
    (local "disable-VBE-by-default")
    (local "enable-bootmenu-by-default")
    (local "uefi-distro-load-FDT-from-any-partition-on-boot-device")
    (local "uefi-Add-all-options-for-EFI-System-Partitions")
    (local "uefi-initial-find_fdt_location-for-finding-the-DT-on-disk")
    (local "uefi-enable-SetVariableRT-with-volotile-storage")
    (local "uefi-enable-https-boot-by-default")
    (local "pylibfdt-Replace-removed-SWIG-Python-2-compatibility-macros")
    (local "USB-PD-TCPM-improvements")
    (local "rockchip-Enable-preboot-start-for-pci-usb")
    (local "rockchip-rk3568-nanopi-r5-Drop-duplicated-extra-sdhc")
    (local "rockchip-rk356x-Stop-overriding-sdhci-mmc-aliases")
    (local "p3450-fix-board")
    (local "JetsonTX2-Fix-upstream-device-tree-naming")
    (local "Allwinner-fix-booting-on-a-number-of-devices")
    (local "Fix-NVMe-not-only-on-Raspberry-Pi-5")
    (local "raspberrypi-Add-quirk-for-RPi5-2Gb-rev-1.0")
    (local "openssl-no-engine")
    (local "asahi-6835515ba36f290390bc92644e4c47df857a14b3")
    (local "asahi-812c17b106e7522c8eb8d416923fd447c9a746c4")
    (local "asahi-10fb7ce4f5eec2d12a6d480e809f71dba35d398b")
    (local "asahi-247988ff7034b3277a985fe35665992eb652ec5d")
    (local "asahi-1527497f6729de9d70cf40070e03984bd69dcdad")
    (local "asahi-96ddc124c2fc12ebd40a304c570cd9aa7cf84048")
    (local "asahi-4cb43c165ad964258c32d504fe939a10ef5e1ce3")
    (local "asahi-e141ab229f5176952955ede699e5ae16795f0b42")
    (local "asahi-63091fcaa4736a9a9086c943c53d2238080fb5cb")
    (local "asahi-6c8f104a1463560eb887db688eb34d3ba521e3ed")
    (local "asahi-e03fdb9b4f20b869996393e3e7e0c29595f36df8")
    (local "asahi-eacc5c5f848f7ba490e7f2127145543d62cd9f48")
    (local "asahi-3c9a9164b1da60e6f6bc9c8452ba49a75bcf6504")
    (local "asahi-50669696be033e8c76f78e182a14e9cadd08387f")
    (local "asahi-a0af6e889957dc72df6f8d7d07f000518fb45668")
    (local "asahi-88b9ffc80e1777a0b44154f9dafc6580fee8cdc4")
    (local "asahi-19b32bfe962dbd5115afe4c334e4669063273843")
    (local "asahi-8db950bebbb91cbb5ee2c5360df38afb83b4f0ec")
    (local "asahi-13a7dd0cbd66be4f3e5621b5cb97a3176db15783")
    (local "asahi-af5a1e21ea6aa22b5e8e6d9dcee866002c5f3524")
    (local "asahi-b880dc016cfde814ad6257f6b8fe90fbe3ca167c")
    (local "asahi-73b78347959e579ed2a1f008faa8a159d9bd9d1c")
    (local "asahi-7f01e6365be00301b1edec7b79c9d72bf07d9eaa")
    (local "asahi-e23275e7b46f1f582fde4dd7c824e2263477e999")
    (local "asahi-5654e6e9f2b4dc7af138600bf9beb983c92097ef")
    (local "asahi-51b63835a99d660933546251e45ce499500ff355")
    (local "asahi-dbd2154cb0d3a5552505cfcc00a8b5f8da737030")
    (local "asahi-01e7f95a992")
    (local "asahi-6bfd8a4fa84")
    (local "asahi-2495a9f2ddf")
    (local "asahi-ec49c9d70e6")
    (local "gravity-11da9618ef1")
    (local "gravity-9b06f6cddc9")
    (local "gravity-49840d57974")
    (local "gravity-2db9584de33")
    (local "gravity-61d4b40d3fa")
    (local "gravity-4b738f4f51b")
    (local "gravity-ddecfb8eb6a")
    (local "gravity-6e594cafea8")
    (local "gravity-a2f6913694f")
    (local "gravity-neo-29272e482c6")
    (local "gravity-t8132-mtp-skip")
    (local "gravity-t8132-mtp-handoff")
    (local "gravity-m4-mtp-live-handoff")
    (local "gravity-m4-radio-calibration")
    (local "gravity-m5-soc-and-sartv4")
    (local "gravity-455dbffd219")
    (local "gravity-9bf05b96a0f")
    (local "gravity-403f4e21570")
    (local "gravity-d4566045873")
    (local "gravity-727205387a0")
  ];

  defconfig = "apple_m1_defconfig";
  filesToInstall = [ "u-boot-nodtb.bin" ];

  extraMeta = {
    description = "U-Boot for Apple Silicon, as built by Gravity Linux";
    homepage = "https://github.com/GravityLinux/packages/tree/main/uboot-tools";
    maintainers = [ ];
    platforms = [ "aarch64-linux" ];
  };
}
