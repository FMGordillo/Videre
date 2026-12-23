{
  description = "Videre — Invidious client packaged for NixOS desktop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = {
    self,
    nixpkgs,
  }: let
    systems = ["x86_64-linux"];
    forAllSystems = f:
      nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
  in {
    packages = forAllSystems (pkgs: rec {
      videre = pkgs.callPackage ./package.nix {};
      default = videre;
    });

    apps = forAllSystems (pkgs: rec {
      videre = {
        type = "app";
        program = "${self.packages.${pkgs.stdenv.hostPlatform.system}.videre}/bin/videre";
      };
      default = videre;
    });

    overlays.default = _final: prev: {
      videre = self.packages.${prev.stdenv.hostPlatform.system}.videre;
    };

    nixosModules = rec {
      videre = {
        config,
        lib,
        pkgs,
        ...
      }: let
        cfg = config.programs.videre;
      in {
        options.programs.videre = {
          enable = lib.mkEnableOption "Videre Invidious client";
          package = lib.mkOption {
            type = lib.types.package;
            default = self.packages.${pkgs.stdenv.hostPlatform.system}.videre;
            description = "The Videre package to install.";
          };
        };

        config = lib.mkIf cfg.enable {
          environment.systemPackages = [cfg.package];
        };
      };
      default = videre;
    };

    homeManagerModules = rec {
      videre = {
        config,
        lib,
        pkgs,
        ...
      }: let
        cfg = config.programs.videre;
      in {
        options.programs.videre = {
          enable = lib.mkEnableOption "Videre Invidious client";
          package = lib.mkOption {
            type = lib.types.package;
            default = self.packages.${pkgs.stdenv.hostPlatform.system}.videre;
            description = "The Videre package to install.";
          };
        };

        config = lib.mkIf cfg.enable {
          home.packages = [cfg.package];
        };
      };
      default = videre;
    };
  };
}
