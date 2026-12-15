{
  description = "Cadair's Emacs Config";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";

    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
    emacs-overlay = {
      url = "github:nix-community/emacs-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ self, flake-parts, home-manager, emacs-overlay, ... }:
    # https://flake.parts/module-arguments.html
    flake-parts.lib.mkFlake { inherit inputs; } (
      { moduleWithSystem, withSystem, ... }:
      {
        imports = [
          inputs.home-manager.flakeModules.home-manager
        ];

        systems = [
          "x86_64-linux"
          "aarch64-linux"
        ];

        perSystem = { self', pkgs, ... }: {
          packages.cadair-emacs = import ./nix/emacs-package.nix {
            inherit pkgs emacs-overlay;
          };
          packages.default = self'.packages.cadair-emacs;

          checks.emacs-package = self'.packages.cadair-emacs;
          checks.home-config = self.homeConfigurations.test.activationPackage;

          apps.test-emacs = {
            type = "app";
            program = pkgs.writeShellApplication {
              name = "test-emacs";
              runtimeInputs = [ pkgs.coreutils ];
              text = ''
                testHome="$(mktemp -d /tmp/emacs-test-home.XXXXXX)"
                echo "Throwaway HOME: $testHome"
                exec env -i \
                  HOME="$testHome" \
                  TERM="''${TERM:-xterm-256color}" \
                  DISPLAY="''${DISPLAY:-}" \
                  WAYLAND_DISPLAY="''${WAYLAND_DISPLAY:-}" \
                  XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-}" \
                  "${self'.packages.cadair-emacs}/bin/emacs" "$@"
              '';
            };
          };

          apps.cadair-emacs = {
            type = "app";
            program = pkgs.writeShellApplication {
              name = "cadair-emacs";
              runtimeInputs = [ pkgs.coreutils ];
              text = ''
                "${self'.packages.cadair-emacs}/bin/emacs" "--init-dir=~/.cadair-emacs.d/" "$@"
              '';
            };
          };

          apps.default = self'.apps.cadair-emacs;
        };

        flake = {
          homeModules.cadair-emacs = moduleWithSystem (
            { config, ... }:
            { lib, ... }:
            {
              imports = [ ./nix ];
              cadair.emacs.emacs-package = lib.mkDefault config.packages.cadair-emacs;
            }
          );
          homeConfigurations.test =
            withSystem "x86_64-linux" (
              { pkgs, ... }:
              home-manager.lib.homeManagerConfiguration {
                inherit pkgs;
                modules = [
                  self.homeModules.cadair-emacs
                  {
                    home.username = "test";
                    home.homeDirectory = "/home/test";
                    home.stateVersion = "25.05";
                    cadair.emacs.enable = true;
                  }
                ];
              }
            );
        };
      }
    );
}
