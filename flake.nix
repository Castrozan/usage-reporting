{
  description = "Claude usage collection and ingestion snapshot publishing";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";

  outputs =
    { self, nixpkgs }:
    let
      forEachSystem = nixpkgs.lib.genAttrs [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-darwin"
        "x86_64-linux"
      ];
    in
    {
      packages = forEachSystem (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.callPackage ./collector/claude-usage-collector-package.nix { };
        }
      );

      checks = forEachSystem (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          collector = self.packages.${system}.default;
          publishers =
            pkgs.runCommand "usage-reporting-publisher-tests"
              {
                nativeBuildInputs = [
                  (pkgs.python312.withPackages (packages: [
                    packages.hypothesis
                    packages.pytest
                  ]))
                ];
              }
              ''
                cp -r ${./publishers} publishers
                chmod -R u+w publishers
                pytest -q publishers/__tests__
                touch "$out"
              '';
        }
      );
    };
}
