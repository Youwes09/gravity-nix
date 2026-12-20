pkgs: pkgs.lib.makeScope pkgs.newScope (self: import ./overlay.nix self pkgs)
