{
  lib,
  buildLinux,
  fetchFromGitHub,
  kernelPatches,
  ...
}@args:

let
  packages = fetchFromGitHub {
    owner = "GravityLinux";
    repo = "packages";
    rev = "83d2086ce5ce11affe7091d3e05f1adb1fd43646";
    sparseCheckout = [ "kernel" ];
    hash = "sha256-L4xJla7lQHraGfGkmrNX5wfwSCcht7f9BcrKIxV6gJA=";
  };

  exportPatches =
    map
      (name: {
        inherit name;
        patch = "${packages}/kernel/${name}.patch";
      })
      [
        "0003-arm64-export-can-set-direct-map"
        "0004-arm64-export-set-direct-map-invalid"
        "0005-arm64-export-set-direct-map-default"
        "0006-arm64-export-dcache-clean-inval-poc"
      ];
in
buildLinux (
  args
  // {
    pname = "linux-gravity";
    version = "7.3.9";
    modDirVersion = "7.3.9";
    extraMeta = {
      branch = "7.3";
      description = "Linux kernel with Gravity Linux's Apple Silicon support";
      homepage = "https://github.com/GravityLinux/linux";
      maintainers = [ ];
      teams = [ ];
      platforms = [ "aarch64-linux" ];
    };

    src = fetchFromGitHub {
      owner = "GravityLinux";
      repo = "linux";
      rev = "9ba2164915869911ebb353790532c44a8629eaab";
      hash = "sha256-t+j8tgZdRxY1N57K4Zn8XIrQJRItpn2KALxhdOez2t4=";
    };

    kernelPatches = exportPatches ++ kernelPatches;

    features.rust = true;

    # Gravity's gravity-aarch64.config, gravity.config and gravity-trim.config.
    # Gravity builds NVME_APPLE, GPIO_MACSMC, MACSMC_POWER, SENSORS_MACSMC_HWMON,
    # INPUT_MACSMC_INPUT, USB4_APPLE_SOC and DRM_APPLE in. generate-config asks
    # about some of them while a dependency is still a module (NVME_APPLE before
    # APPLE_SART), so here they are modules.
    structuredExtraConfig = with lib.kernel; {
      ARM64_16K_PAGES = yes;

      # 4K processes on the 16K kernel need 47-bit VAs and no AArch32.
      ARM64_PER_PROCESS_PAGE_SIZE = yes;
      ARM64_VA_BITS_47 = yes;
      COMPAT = lib.mkForce no;

      BACKLIGHT_APPLE_DWI = module;
      DRM_ACCEL_APPLE_ANE = module;
      DRM_APPLE = module;
      DRM_APPLE_AUDIO = yes;
      DRM_APPLE_DEBUG = no;
      DRM_GRAVITY = yes;
      IOMMU_IO_PGTABLE_APPLE_UAT = yes;
      MUX_APPLE_DPXBAR = yes;
      PHY_APPLE_DPTX = yes;
      RUST_DRM_GEM_SHMEM_HELPER = yes;
      RUST_DRM_SCHED = yes;

      APPLE_SART = yes;
      BLK_DEV_NVME = yes;
      NVME_APPLE = module;
      NVME_AUTH = lib.mkForce yes;
      NVME_KEYRING = yes;

      APPLE_ADMAC = yes;
      COMMON_CLK_APPLE_NCO = yes;
      SND = yes;
      SND_COMPRESS_OFFLOAD = yes;
      SND_DMAENGINE_PCM = yes;
      SND_SOC = yes;
      SOUND = yes;
      SND_SOC_APPLE_AOP_AUDIO = module;
      SND_SOC_APPLE_MACAUDIO = module;
      SND_SOC_APPLE_MCA = yes;
      SND_SOC_APPLE_SPEAKER_SAFETY = yes;
      SND_SOC_CS42L84 = yes;
      SND_SOC_TAS2764 = yes;

      PHY_APPLE_ATC = yes;
      PHY_APPLE_CIO4 = yes;
      RESET_APPLE_CIO = yes;
      TYPEC = yes;
      TYPEC_SN201202X = yes;
      USB4_APPLE_SOC = module;
      USB_DWC3 = yes;
      USB_DWC3_APPLE = yes;
      USB_GADGET = yes;
      USB_ULPI_BUS = yes;
      USB_XHCI_PCI_ASMEDIA = yes;
      USB_XHCI_PLATFORM = yes;

      APPLE_AOP = module;
      APPLE_DART = yes;
      APPLE_DOCKCHANNEL = yes;
      APPLE_MAILBOX = yes;
      APPLE_PMGR_MISC = yes;
      APPLE_PMP = yes;
      APPLE_PMP_REPORT = yes;
      APPLE_RTKIT = yes;
      APPLE_RTKIT_HELPER = yes;
      APPLE_SIO = yes;
      APPLE_WATCHDOG = yes;
      ARM_APPLE_CPUIDLE = yes;
      ARM_APPLE_M4_CPUIDLE = yes;
      ARM_APPLE_SOC_CPUFREQ = yes;
      BT_BRCMEXT = yes;
      BT_HCIMT793B = module;
      GPIO_MACSMC = module;
      HID_APPLE = yes;
      HID_DOCKCHANNEL = yes;
      I2C_APPLE = yes;
      INPUT_UINPUT = yes;
      LEDS_PWM = yes;
      IIO_AOP_SENSOR_ALS = no;
      IIO_AOP_SENSOR_LAS = no;
      INPUT_MACSMC_INPUT = module;
      MACSMC_POWER = module;
      MFD_MACSMC = yes;
      MT7932E = module;
      NVMEM_APPLE_SPMI = yes;
      PINCTRL_APPLE_GPIO = yes;
      PWM_APPLE = yes;
      RESET_APPLE_SMC = yes;
      RPMSG_APPLE_SEP = module;
      RTC_DRV_MACSMC = yes;
      RUST_APPLE_MAILBOX = yes;
      SENSORS_MACSMC_HWMON = module;
      SERIAL_APPLE_DOCKCHANNEL_EARLYCON = yes;
      SPI_HID_APPLE_CORE = module;
      SPI_HID_APPLE_OF = module;
      SPMI_APPLE = yes;
      VIDEO_APPLE_AVD = module;
      VIDEO_APPLE_AVE = module;
      VIDEO_APPLE_ISP = module;

      # Calls pci_doe_disconnected() and pci_bus_update_busn_res_end(), which are not exported.
      PCIE_APPLE = yes;
      PCIEASPM_POWER_SUPERSAVE = yes;
      VMAP_PFN = yes;

      DRM_AMDGPU = no;
      DRM_ETNAVIV = no;
      DRM_LIMA = no;
      DRM_NOUVEAU = no;
      DRM_PANFROST = no;
      DRM_PANTHOR = no;
      DRM_RADEON = no;

      ARCH_BCM = no;
      ARCH_BST = no;
      ARCH_CIX = no;
      ARCH_HISI = no;
      ARCH_K3 = no;
      ARCH_MESON = no;
      ARCH_MVEBU = no;
      ARCH_NXP = no;
      ARCH_QCOM = no;
      ARCH_RENESAS = no;
      ARCH_ROCKCHIP = no;
      ARCH_SEATTLE = no;
      ARCH_SUNXI = no;
      ARCH_SYNQUACER = no;
      ARCH_TEGRA = no;
      ARCH_THUNDER = no;
      ARCH_THUNDER2 = no;
      ARCH_XGENE = no;
      ARCH_ZYNQMP = no;

      # common-config asks for these, but the trim and the lack of AArch32 remove them.
      ARMV8_DEPRECATED = lib.mkForce unset;
      COMPAT_ALIGNMENT_FIXUPS = lib.mkForce unset;
      CP15_BARRIER_EMULATION = lib.mkForce unset;
      DRM_AMDGPU_CIK = lib.mkForce unset;
      DRM_AMDGPU_SI = lib.mkForce unset;
      DRM_AMDGPU_USERPTR = lib.mkForce unset;
      DRM_AMD_ACP = lib.mkForce unset;
      DRM_AMD_DC_FP = lib.mkForce unset;
      DRM_AMD_DC_SI = lib.mkForce unset;
      DRM_AMD_ISP = lib.mkForce unset;
      DRM_AMD_SECURE_DISPLAY = lib.mkForce unset;
      DRM_NOUVEAU_SVM = lib.mkForce unset;
      DRM_VC4_HDMI_CEC = lib.mkForce unset;
      FSL_MC_UAPI_SUPPORT = lib.mkForce unset;
      HSA_AMD = lib.mkForce unset;
      HSA_AMD_P2P = lib.mkForce unset;
      ROCKCHIP_DW_HDMI_QP = lib.mkForce unset;
      ROCKCHIP_DW_MIPI_DSI2 = lib.mkForce unset;
      SUN8I_DE2_CCU = lib.mkForce unset;
      USB_XHCI_TEGRA = lib.mkForce unset;
    };
  }
  // (args.argsOverride or { })
)
