{
  description = "movie-club development and production runtime";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      eachSystem = nixpkgs.lib.genAttrs systems;
    in {
      packages = eachSystem (system:
        let
          pkgs = import nixpkgs { inherit system; };

          runtime =
            let
              python = pkgs.python312;
              uv = pkgs.uv;
              make = pkgs.gnumake;
              chartLibs = pkgs.lib.makeLibraryPath [
                pkgs.stdenv.cc.cc.lib
                pkgs.zlib
              ];
            in pkgs.buildEnv {
              name = "movie-club-runtime";
              paths = [
                python
                uv
                make
                pkgs.stdenv.cc.cc.lib
                pkgs.zlib
                (pkgs.writeShellScriptBin "movie-club-env" ''
                  export PATH="${python}/bin:${uv}/bin:${make}/bin:$PATH"
                  export UV_PYTHON_DOWNLOADS=never
                  export LD_LIBRARY_PATH="${chartLibs}:$LD_LIBRARY_PATH"
                  exec "$@"
                '')
              ];
            };
        in {
          default = runtime;
          inherit runtime;
        });

      devShells = eachSystem (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in {
          default = pkgs.mkShell {
            packages = with pkgs; [
              python312
              uv
              postgresql_16
              gnumake
              git
              curl
              jq
              ruff
            ];

            # Shared libraries needed by the pandas/matplotlib wheels.
            buildInputs = with pkgs; [
              stdenv.cc.cc.lib
              zlib
            ];

            env = {
              # Use the Nix Python instead of downloading uv's own interpreter.
              UV_PYTHON_DOWNLOADS = "never";
              # Make the C++ runtime available to the pandas/matplotlib wheels.
              LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath [
                pkgs.stdenv.cc.cc.lib
                pkgs.zlib
              ];
            };

            shellHook = ''
              echo "movie-club dev shell"
              echo "python: $(python3.12 --version)"
            '';
          };
        });
    };
}
