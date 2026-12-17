# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
{
  description = "Helper functions for my NixOS flakes";

  outputs = inputs: let
    inherit (inputs) self;
    genPkgs = system:
      import inputs.nixpkgs {
        inherit system;
        config = self.nixpkgs-config;
      };

    systems = [
      "x86_64-linux"
      "aarch64-linux"
    ];

    allSystems = [
      "x86_64-linux"
      "aarch64-linux"
      "armv6l-linux"
      "armv7l-linux"
      "riscv64-linux"
      "aarch64-darwin"
    ];
    treeFmtEachSystem = f: inputs.nixpkgs.lib.genAttrs systems (system: f inputs.nixpkgs.legacyPackages.${system});
    treeFmtEval = treeFmtEachSystem (pkgs: inputs.treefmt-nix.lib.evalModule pkgs ./nix/formatter.nix);

    forEachSystem = inputs.nixpkgs.lib.genAttrs systems;
    forAllSystems = inputs.nixpkgs.lib.genAttrs allSystems;
    pkgsFor = forAllSystems genPkgs;
  in {
    helpers = {
      formatter = ./nix/formatter.nix;
      checks = ./nix/checks.nix;
      devShells = ./nix/devshell.nix;
    };
    libx = forAllSystems (
      system: let
        pkgs = pkgsFor.${system};
      in
        import ./lib {inherit self inputs pkgs;}
    );
    # for `nix fmt`
    formatter = treeFmtEachSystem (pkgs: treeFmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper);
    # for `nix flake check`
    checks =
      treeFmtEachSystem (pkgs: {
        formatting = treeFmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper;
      })
      // forEachSystem (system: {
        pre-commit-check = import ./nix/checks.nix {
          inherit self inputs;
          hostPlatform = system;
          inherit (inputs.nixpkgs) lib;
        };
      });
    devShells = forEachSystem (
      system: let
        pkgs = pkgsFor.${system};
      in
        import ./nix/devshell.nix {
          inherit pkgs self;
          hostPlatform = system;
        }
    );
    nixpkgs-config = {
      allowUnfree = true;
      allowUnsupportedSystem = true;
      allowBroken = true;
      allowInsecurePredicate = _: true;
    };
  };
  inputs = {
    nixfigs-pkgs = {
      url = "github:shymega/nixfigs-pkgs";
      # Break the nixfigs-pkgs -> nixfigs-helpers cycle by pointing it
      # back at this flake.
      inputs.nixfigs-helpers.follows = "";
    };
    nixpkgs.follows = "nixfigs-pkgs/nixpkgs";
    flake-compat = {
      url = "github:edolstra/flake-compat";
      flake = false;
    };
    agenix = {
      url = "github:ryantm/agenix?ref=0.18.0";
      inputs = {
        nixpkgs.follows = "nixpkgs";
      };
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
      };

      inputs.flake-compat.follows = "flake-compat";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
