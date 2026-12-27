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

      nixosModules = {
        default = ./modules;
        image = ./image;
        image-kde = ./image/kde.nix;
      };

      nixosConfigurations.gravity-kde = nixpkgs.lib.nixosSystem {
        modules = [ self.nixosModules.image-kde ];
      };

      packages = forAllSystems (system: import ./pkgs/packages.nix (pkgsFor system));

      checks = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          # Evaluates a whole machine without building it.
          evalMachine =
            name: machine:
            pkgs.writeText name (
              builtins.unsafeDiscardStringContext machine.config.system.build.toplevel.drvPath
            );

          testMachine =
            modules:
            nixpkgs.lib.nixosSystem {
              modules = [
                self.nixosModules.default
                ./tests/eval.nix
              ]
              ++ modules;
            };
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
          plasma-setup = pkgs.testers.runNixOSTest ./tests/plasma-setup.nix;
          image = pkgs.testers.runNixOSTest ./tests/image.nix;

          eval = evalMachine "gravity-nix-eval" (testMachine [ ]);
          eval-cross = evalMachine "gravity-nix-eval-cross" (testMachine [
            { hardware.gravity.pkgsSystem = "x86_64-linux"; }
          ]);
          eval-image = evalMachine "gravity-nix-eval-image" (
            nixpkgs.lib.nixosSystem { modules = [ self.nixosModules.image ]; }
          );
          eval-image-kde = evalMachine "gravity-nix-eval-image-kde" self.nixosConfigurations.gravity-kde;
          eval-package-kde = pkgs.writeText "gravity-nix-eval-package-kde" (
            builtins.unsafeDiscardStringContext self.nixosConfigurations.gravity-kde.config.system.build.gravityPackage.drvPath
          );
        }
        // self.packages.${system}
      );

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
    };
}
