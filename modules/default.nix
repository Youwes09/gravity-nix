{ lib, ... }:
{
  imports = [ ];

  options.hardware.gravity = {
    enable = lib.mkEnableOption "Gravity Linux's support for Apple Silicon Macs";
  };
}
