{
  description = "MBSD Cybersecurity Challenges 2018";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          source = pkgs.lib.cleanSourceWith {
            src = ./.;
            filter = path: type:
              let
                name = builtins.baseNameOf path;
              in
              !builtins.elem name [
                "node_modules"
                ".astro"
                "dist"
                ".wrangler"
                ".direnv"
                "result"
              ];
          };
        in
        {
          default = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
            pname = "mbsd-incident-report";
            version = "1.0.0";
            src = source;
            pnpmInstallFlags = [ "--prod" ];

            pnpmDeps = pkgs.fetchPnpmDeps {
              inherit (finalAttrs)
                pname
                version
                src
                pnpmInstallFlags
                ;
              pnpm = pkgs.pnpm_10;
              fetcherVersion = 3;
              hash = "sha256-6YURtOWNy3vygGAhz7+AHBnxxPABMm5/R7i/o9wTzI8=";
            };

            nativeBuildInputs = [
              pkgs.nodejs_24
              pkgs.pnpmConfigHook
              pkgs.pnpm_10
            ];

            buildPhase = ''
              runHook preBuild
              pnpm exec astro build
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              mkdir -p $out
              cp -r dist/. $out/
              runHook postInstall
            '';
          });
        }
      );

      apps = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          server = pkgs.writeShellApplication {
            name = "mbsd-incident-report";
            runtimeInputs = [ pkgs.python3 ];
            text = ''
              python3 -m http.server 4321 --directory ${self.packages.${system}.default}
            '';
          };
        in
        {
          default = {
            type = "app";
            program = "${server}/bin/mbsd-incident-report";
          };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShellNoCC {
            packages = [
              pkgs.nodejs_24
              pkgs.pnpm_10
              pkgs.wrangler
            ];

            shellHook = ''
              echo "MBSD report development shell"
              echo "pnpm install && pnpm dev"
            '';
          };
        }
      );
    };
}
