{
  description = "Nix packages for thou";

  nixConfig = {
    extra-substituters = [
      "https://thou-vow.cachix.org"
      "https://cache.manic.systems"
      "https://nix-community.cachix.org"
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "thou-vow.cachix.org-1:X9yN6WSwyoFihH/tOriqxpaJEP3pd43z8UPmfipvoK8="
      "cache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  outputs = {self, ...} @ args: let
    tackInputs = import ./.tack {overrides = args.tackOverrides or {};};

    systems = ["aarch64-linux" "x86_64-linux"];

    genAttrs = xs: f:
      builtins.listToAttrs (map (x: {
          name = x;
          value = f x;
        })
        xs);

    eachSystemArgs = genAttrs systems (system: let
      pkgs = import tackInputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in {
      inherit (pkgs) lib;
      inherit pkgs self system tackInputs;
    });

    forEachSystem = f: builtins.mapAttrs (_: args: f args) eachSystemArgs;
  in {
    inherit tackInputs;

    devShells = forEachSystem ({
      pkgs,
      system,
      ...
    }: {
      default = pkgs.mkShell {
        buildInputs =
          [
            self.packages.${system}.tack
          ]
          ++ (with pkgs; [
            alejandra
            taplo
            nixd
          ]);
      };
    });

    formatter = forEachSystem ({pkgs, ...}:
      (import tackInputs.treefmt-nix).mkWrapper pkgs {
        projectRootFile = "flake.nix";
        programs.alejandra.enable = true;
      });

    # Put cache here because yes
    legacyPackages = let
      mkCachePackage = system: packages:
        eachSystemArgs.${system}.pkgs.symlinkJoin {
          name = "cache-${system}";
          paths = packages;
        };
    in {
      aarch64-linux._cache = mkCachePackage "aarch64-linux" (with self.packages.aarch64-linux; [
        tack
      ]);

      x86_64-linux._cache = mkCachePackage "x86_64-linux" (with self.packages.x86_64-linux; [
        discord-rpc-lsp
        faugus-launcher
        glfw-attuned
        kitty-attuned
        luciole-attuned
        mesa-attuned
        mocktail
        nixd-attuned
        noctalia-attuned
        prismlauncher-cracked-unwrapped
        rust-analyzer-unwrapped-attuned
        steelix-attuned
        tack
        umbriel-attuned
        xdg-desktop-portal-umbriel-attuned
      ]);
    };

    packages = forEachSystem (args:
      (import ./packages.nix args)
      // (import ./attuned-packages.nix args));
  };
}
