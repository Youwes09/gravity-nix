{
  name = "gravity-platform";

  nodes.machine = {
    imports = [ ../modules ];
    hardware.gravity.platform.enable = true;
  };

  testScript = ''
    machine.wait_for_unit("multi-user.target")

    with subtest("udev has the quirk rules and the SD reader hwdb entry"):
        for rules in [
            "90-gravity-usb4-sleep-inhibit",
            "91-gravity-smc-restart",
            "93-macsmc-battery-charge-control",
        ]:
            machine.succeed(f"test -e /etc/udev/rules.d/{rules}.rules")
        machine.succeed("systemd-hwdb query pci:v000017A0d00009755 | grep -qx ID_AUTOSUSPEND=0")

    with subtest("systemd has the units the rules start"):
        machine.succeed("systemctl cat gravity-usb4-sleep-inhibit@x.service")
        machine.succeed("systemctl cat macsmc-battery-charge-control-end-threshold.path")

    with subtest("the E-core pinning generators are installed and skip machines without E-cores"):
        machine.succeed("test -x /etc/systemd/system-generators/gravity-ecore-generator")
        machine.succeed("test -x /etc/systemd/user-generators/gravity-ecore-user-generator")
        machine.fail("test -e /run/systemd/generator/beatdropd.service.d/50-gravity-ecore.conf")

    with subtest("the power sysctl and the MGLRU min_ttl are applied"):
        machine.succeed("test $(sysctl -n kernel.sched_util_clamp_min_rt_default) = 0")
        machine.succeed("test $(cat /sys/kernel/mm/lru_gen/min_ttl_ms) = 1000")

    with subtest("the SMC restart quirk leaves other machines alone"):
        machine.succeed("$(sed -n 's/.*RUN+=\"\\(.*\\)\"/\\1/p' /etc/udev/rules.d/91-gravity-smc-restart.rules)")
  '';
}
