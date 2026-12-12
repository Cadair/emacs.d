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

  outputs = inputs@{ flake-parts, emacs-overlay, ... }:
  # https://flake.parts/module-arguments.html
  flake-parts.lib.mkFlake { inherit inputs; } (top@{ config, withSystem, moduleWithSystem, ... }: {
    imports = [
      # Optional: use external flake logic, e.g.
      inputs.home-manager.flakeModules.home-manager
    ];
    flake = {
      # Put your original flake attributes here.
      homeModules.cadair-emacs = { ... }:
      {
        imports = [ ./nix ];
      };
    };
    systems = [
      # systems for which you want to build the `perSystem` attributes
      "x86_64-linux"
      # ...
    ];
    perSystem = { config, pkgs, ... }: {
      # Recommended: move all package definitions here.
      # e.g. (assuming you have a nixpkgs input)
      # packages.foo = pkgs.callPackage ./foo/package.nix { };
      # packages.bar = pkgs.callPackage ./bar/package.nix {
      #   foo = config.packages.foo;
      # };
      packages.cadair-emacs = import ./nix/emacs-package.nix {inherit pkgs emacs-overlay;};
    };
  });
}
