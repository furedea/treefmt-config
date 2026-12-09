{
  description = "Shared treefmt modules for furedea repositories";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
  };

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      # x86_64-linux is where the reusable nix-check workflow builds the checks.
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
      ];
      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      treefmtFor =
        pkgs:
        pkgs.treefmt.withConfig [
          self.modules.base
          self.modules.docs
          ./treefmt.nix
        ];
    in
    {
      modules = import ./modules;

      formatter = forAllSystems treefmtFor;

      checks = forAllSystems (
        pkgs:
        import ./tests {
          inherit lib pkgs;
          inherit (self) modules;
        }
        // {
          formatting = (treefmtFor pkgs).check self;
        }
      );

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            (treefmtFor pkgs)
            pkgs.commitlint
            pkgs.prek
          ];
          shellHook = ''
            prek install --quiet
          '';
        };
      });
    };
}
