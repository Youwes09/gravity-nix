{
  description = "Unofficial NixOS support for Gravity Linux on Apple Silicon Macs";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-compat.url = "github:nix-community/flake-compat";
  };

  outputs =
    { self, nixpkgs, ... }:
    let
      systems = [
        "aarch64-linux"
        "x86_64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      pkgsFor =
        system:
        import nixpkgs {
          localSystem.system = system;
          crossSystem.system = "aarch64-linux";
          overlays = [ self.overlays.default ];
        };
    in
    {
      overlays.default = import ./pkgs/overlay.nix;

      nixosModules.default = ./modules;

      packages = forAllSystems (system: import ./pkgs/packages.nix (pkgsFor system));

      checks = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          # Evaluates a whole machine without building it.
          evalMachine =
            name: modules:
            pkgs.writeText name (
              builtins.unsafeDiscardStringContext
                (nixpkgs.lib.nixosSystem {
                  modules = [
                    self.nixosModules.default
                    ./tests/eval.nix
                  ]
                  ++ modules;
                }).config.system.build.toplevel.drvPath
            );
        in
        {
          lint =
            pkgs.runCommand "gravity-nix-lint"
              {
                nativeBuildInputs = [
                  pkgs.nixfmt
                  pkgs.statix
                  pkgs.deadnix
                ];
              }
              ''
                cd ${self}
                find . -name '*.nix' -exec nixfmt --check {} +
                statix check .
                deadnix --fail .
                touch $out
              '';

          audio = pkgs.testers.runNixOSTest ./tests/audio.nix;
          platform = pkgs.testers.runNixOSTest ./tests/platform.nix;

          eval = evalMachine "gravity-nix-eval" [ ];
          eval-cross = evalMachine "gravity-nix-eval-cross" [
            { hardware.gravity.pkgsSystem = "x86_64-linux"; }
          ];
        }
        // self.packages.${system}
      );

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
    };
}
