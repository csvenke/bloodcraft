{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      perSystem =
        { pkgs, ... }:
        let
          inherit (pkgs) lib callPackage;
          blood = callPackage ./nix/blood.nix { };
          discoveredApps = import ./nix/discoverApps.nix {
            inherit lib;
            appsDir = ./apps;
          };
          appPackages = lib.mapAttrs (
            _: app:
            callPackage ./nix/mkBloodApp.nix {
              inherit blood;
              inherit (app) name version entry;
              appDir = app.path;
              allApps = discoveredApps;
            }
          ) discoveredApps;
          scripts = lib.packagesFromDirectoryRecursive {
            callPackage = lib.callPackageWith (pkgs // { inherit blood discoveredApps; });
            directory = ./nix/scripts;
          };
          shell = callPackage ./nix/shell.nix {
            inherit blood;
          };
        in
        {
          packages = scripts // appPackages // {
            inherit blood;
            default = pkgs.buildEnv {
              name = "bloodworks";
              paths = lib.attrValues appPackages;
            };
          };
          devShells = {
            default = shell;
          };
        };
    };
}
