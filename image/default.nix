# A system for the Gravity installer's catalog: it boots from the partitions the
# installer creates and grows into the space it is given.
{ config, lib, ... }:
{
  imports = [
    ../modules
    ./package.nix
  ];

  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";

  hardware.gravity.enable = true;

  # The installer's catalog still chainloads m1n1/boot.bin.
  gravity.image.esp = {
    "graviton/boot.bin" = config.system.build.graviton;
    "m1n1/boot.bin" = config.system.build.graviton;
  };

  boot.loader.systemd-boot = {
    enable = true;
    # The ESP also holds Graviton, vendorfw/ and the installer's gravity/.
    configurationLimit = lib.mkDefault 5;
  };

  fileSystems = {
    "/" = {
      device = "/dev/disk/by-label/nixos";
      fsType = "btrfs";
      options = [
        "compress=zstd:1"
        "x-systemd.growfs"
      ];
    };
    "/boot" = {
      device = "/dev/disk/gravity-esp";
      fsType = "vfat";
      options = [ "umask=0077" ];
    };
  };

  networking.networkmanager.enable = lib.mkDefault true;
  zramSwap.enable = lib.mkDefault true;

  system.stateVersion = lib.mkDefault lib.trivial.release;
}
