{
  name = "gravity-audio";

  node.pkgsReadOnly = false;

  nodes.machine = {
    imports = [ ../modules ];
    hardware.gravity.audio.enable = true;
    # alsa-ucm-conf-asahi is marked aarch64-only, but this test only checks the wiring.
    nixpkgs.config.allowUnsupportedSystem = true;
  };

  testScript = ''
    def user_unit_env(unit, name):
        return machine.succeed(
            f"cat /etc/systemd/user/{unit}.service.d/*.conf"
            f" | sed -n 's/^Environment=\"{name}=\\(.*\\)\"$/\\1/p'"
        ).strip()

    machine.wait_for_unit("multi-user.target")

    with subtest("beatdropd runs as its own user in the audio group"):
        machine.succeed("id -nG beatdropd | grep -qw audio")

    with subtest("the services are wanted at boot and skip machines without an acoustic ID"):
        for unit in ["beatdropd", "beatdropd-setup", "beatdropd-setup-online"]:
            machine.succeed(f"systemctl list-dependencies multi-user.target | grep -q {unit}.service")
            machine.wait_until_succeeds(f"test $(systemctl show -P ConditionResult {unit}.service) = no")

    with subtest("udev starts beatdropd for the speaker codec"):
        machine.succeed("grep -q snd-soc-macaudio /etc/udev/rules.d/95-beatdropd.rules")

    with subtest("WirePlumber gets both configs and the microphone filter's plugin"):
        data_dirs = user_unit_env("wireplumber", "XDG_DATA_DIRS").split(":")
        for conf in ["99-beatdropd.conf", "99-gravity-audio.conf"]:
            machine.succeed(" || ".join(f"test -e {d}/wireplumber/wireplumber.conf.d/{conf}" for d in data_dirs))
        lv2 = user_unit_env("wireplumber", "LV2_PATH")
        machine.succeed(f"test -e {lv2}/triforce.lv2")

    with subtest("PipeWire sees Gravity's UCM profiles next to the ones they include"):
        ucm = user_unit_env("pipewire", "ALSA_CONFIG_UCM2")
        machine.succeed(f"test -e '{ucm}/conf.d/macaudio/MacBook Air J713.conf'")
        machine.succeed(f"test -e {ucm}/conf.d/macaudio/laptops/HiFi.conf")
        machine.succeed(f"test -e {ucm}/conf.d/aop_audio/3chan/HiFi.conf")
  '';
}
