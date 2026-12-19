{
  config,
  lib,
  ...
}:
let
  cfg = config.hardware.gravity;
in
{
  config = lib.mkIf cfg.enable {
    boot = {
      kernelPackages = lib.mkDefault cfg.packages.linuxPackages_gravity;

      # Gravity's Fedora command line.
      kernelParams = [
        "idle=nop"
        "arm64.nowfxt"
        "appledrm.hdmi_audio=1"
      ];

      # dracut-gravity's 91kernel-modules-gravity.
      initrd.availableKernelModules = [
        "apple-mailbox"
        "nvme_apple"
        "pinctrl-apple-gpio"
        "macsmc"
        "i2c-pasemi-platform"
        "tps6598x"
        "apple-dart"
        "dwc3"
        "dwc3-of-simple"
        "nvmem-apple-efuses"
        "phy-apple-atc"
        "xhci-plat-hcd"
        "xhci-pci"
        "pcie-apple"
        "gpio_macsmc"
        "rtc-macsmc"
        "spmi-apple-controller"
        "apple_nvmem_spmi"
        "spi-apple"
        "spi-hid-apple"
        "spi-hid-apple-of"
        "apple-dockchannel"
        "dockchannel-hid"
        "apple-rtkit-helper"
        "apple-sio"
        "mux-apple-display-crossbar"
        "phy-apple-dptx"
        "sdhci-pci"
      ];
    };
  };
}
