{
  system ? builtins.currentSystem,
  overrideSources ? {},
  sources ? import ./npins // overrideSources,
  pkgs ? import sources.nixpkgs { inherit system; },
}: rec {
  packages = {
    default = packages.scribble;

    zola = pkgs.zola.overrideAttrs (_: _:  rec {
      version = "0.22.1";

      src = pkgs.fetchFromGitHub {
        owner = "getzola";
        repo = "zola";
        rev = "v${version}";
        hash = "sha256-mynoXNJE7IcP/0bMLUr/pJQbaEVEj2q/488Z4c9Tr5A=";
      };

      cargoHash = "sha256-AEgyaKenTMKAoJjzcklFFWjy5H5hkNZvVnlMZmqQxlM=";
    });

    scribble = pkgs.stdenvNoCC.mkDerivation {
      name = "zola-scribble";
      src = ./.;
      buildPhase = ''
        ${packages.zola}/bin/zola build --output-dir $out --base-url "/"
      '';
      installPhase = "";
    };

    run = pkgs.writeShellApplication {
      name = "run-scribble";
      text = "${pkgs.caddy}/bin/caddy file-server --root ${packages.scribble} --listen localhost:8080";
    };


    deploy = pkgs.writeShellApplication {
      name = "deploy-scribble";
      text = ''
        if [ "$#" != 1 ]; then
        echo "Usage: $0 <remote>" > /dev/stderr
        exit 1
        fi
        ${pkgs.rsync}/bin/rsync --recursive --compress --verbose --copy-links --update --delete --chmod 600 ${packages.scribble} "$1"
      '';
    };
  };

  devShells.default = pkgs.mkShellNoCC {
    name = "${packages.default.name}-dev";
    packages = [
      packages.zola
    ];
  };
}
