# SPDX-FileCopyrightText: 2026 iwanicki92 <iwanicki92@gmail.com>
#
# SPDX-License-Identifier: BSD-3-Clause

{
  description = "Checks whether a machine can do an AMD dynamic launch, then does one";

  inputs = {
    # nix-packages builds QEMU's drtm-txt branch. Following its nixpkgs
    # gets the same QEMU build it has, not one against another nixpkgs.
    nix-packages.url = "github:iwanicki92/nix-packages";
    nixpkgs.follows = "nix-packages/nixpkgs";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      nix-packages,
      rust-overlay,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      systems = [ "x86_64-linux" ];
      forAllSystems =
        f:
        lib.genAttrs systems (
          system:
          f system (
            import nixpkgs {
              inherit system;
              overlays = [ rust-overlay.overlays.default ];
            }
          )
        );
    in
    {
      # Everything cargo, task, pre-commit and the QEMU tests need. The
      # toolchain is the one rust-toolchain.toml pins, with its targets.
      devShells = forAllSystems (
        system: pkgs:
        let
          qemu = nix-packages.packages.${system}.qemu-drtm;
        in
        {
          default = pkgs.mkShell {
            name = "drtm";
            packages = [
              (pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml)
              qemu
              pkgs.swtpm
              pkgs.python3
              pkgs.uv
              pkgs.go-task
              pkgs.pre-commit
            ];
            env = {
              DRTM_QEMU_BINARY = lib.getExe qemu;
              UV_PYTHON = lib.getExe pkgs.python3;
              UV_PYTHON_DOWNLOADS = "never";
            };
          };
        }
      );
      formatter = forAllSystems (_: pkgs: pkgs.nixfmt);
    };
}
