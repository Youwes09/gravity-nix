{
  nixpkgs.hostPlatform = "aarch64-linux";

  hardware.gravity.enable = true;

  boot.loader.systemd-boot.enable = true;
  fileSystems = {
    "/" = {
      device = "/dev/disk/by-label/nixos";
      fsType = "ext4";
    };
    "/boot" = {
      device = "/dev/disk/by-label/EFI";
      fsType = "vfat";
    };
  };

  system.stateVersion = "26.05";
}
