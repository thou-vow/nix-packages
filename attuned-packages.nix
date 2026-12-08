{
  lib,
  pkgs,
  self,
  system,
  tackInputs,
  ...
}: let
  attuneRust = package:
    package.overrideAttrs (prevAttrs: {
      env =
        prevAttrs.env or {}
        // {
          RUSTFLAGS = toString [
            (lib.optionals (prevAttrs.env.RUSTFLAGS or "" != "")
              prevAttrs.env.RUSTFLAGS)
            "-C target-cpu=skylake"
          ];
        };

      doCheck = false;
      doInstallCheck = false;
    });

  llvmLtoStdenv = pkgs.overrideCC pkgs.llvmPackages.stdenv (
    pkgs.llvmPackages.libstdcxxClang.override {
      bintools = pkgs.llvmPackages.bintools;
    }
  );
in {
  glfw-attuned =
    (pkgs.glfw.override {
      stdenv = llvmLtoStdenv;
      withMinecraftPatch = true;
    })
    .overrideAttrs (prevAttrs: {
      cmakeFlags =
        prevAttrs.cmakeFlags
        ++ [
          (lib.cmakeBool "CMAKE_INTERPROCEDURAL_OPTIMIZATION" true)
          (lib.cmakeBool "GLFW_BUILD_EXAMPLES" false)
          (lib.cmakeBool "GLFW_BUILD_TESTS" false)
          (lib.cmakeBool "GLFW_BUILD_X11" false)
          (lib.cmakeFeature "CMAKE_C_FLAGS" "-march=skylake")
        ];
    });

  kitty-attuned = pkgs.kitty.overrideAttrs (prevAttrs: {
    postPatch =
      prevAttrs.postPatch or ""
      + ''
        substituteInPlace setup.py \
          --replace-fail "native_optimizations and not sanitize" "not sanitize" \
          --replace-fail "-march=native -mtune=native" "-march=skylake -mtune=skylake" \
      '';

    doCheck = false;
    doInstallCheck = false;
  });

  luciole-attuned =
    (pkgs.callPackage "${tackInputs.luciole}/nix/package.nix" {
      stdenv = llvmLtoStdenv;
    }).overrideAttrs (prevAttrs: {
      mesonFlags =
        prevAttrs.mesonFlags or []
        ++ [
          (lib.mesonBool "b_lto" true)
          (lib.mesonOption "c_args" "-march=skylake")
          (lib.mesonOption "cpp_args" "-march=skylake")
        ];

      doCheck = false;
      doInstallCheck = false;
    });

  mesa-attuned =
    (pkgs.mesa.override {
      stdenv = llvmLtoStdenv;
      galliumDrivers = ["iris"];
      vulkanDrivers = ["intel"];
      vulkanLayers = ["overlay"];
      withValgrind = false;
    }).overrideAttrs (prevAttrs: {
      depsBuildBuild =
        lib.remove pkgs.buildPackages.stdenv.cc prevAttrs.depsBuildBuild
        ++ [pkgs.llvmPackages.bintools];

      mesonBuildType = "release";

      mesonFlags =
        prevAttrs.mesonFlags or []
        ++ [
          (lib.mesonBool "allow-broken-lto" true)
          (lib.mesonBool "b_lto" true)
          (lib.mesonOption "c_args" "-march=skylake")
          (lib.mesonOption "cpp_args" "-march=skylake")

          # Unnecessary stuff
          (lib.mesonBool "gallium-extra-hud" false)
          (lib.mesonBool "gallium-rusticl" false)
          (lib.mesonBool "install-mesa-clc" false)
          (lib.mesonBool "install-precomp-compiler" false)
          (lib.mesonBool "teflon" false)
          (lib.mesonEnable "intel-rt" false)
          (lib.mesonOption "tools" "")

          # Can't be enabled because required drivers are missing :)
          (lib.mesonEnable "gallium-va" false)
        ];

      outputs = ["out"];

      postInstall = "";
      postFixup = builtins.replaceStrings ["$opencl/lib/libRusticlOpenCL.so"] [""] prevAttrs.postFixup;

      doCheck = false;
      doInstallCheck = false;
    });

  nixd-attuned = (pkgs.nixd.override {stdenv = llvmLtoStdenv;}).overrideAttrs (prevAttrs: {
    mesonBuildType = "release";

    mesonFlags =
      prevAttrs.mesonFlags or []
      ++ [
        (lib.mesonBool "b_lto" true)
        (lib.mesonOption "cpp_args" "-march=skylake")
      ];

    doCheck = false;
    doInstallCheck = false;
  });

  noctalia-attuned =
    (pkgs.callPackage "${tackInputs.noctalia}/nix/package.nix" {
      stdenv = llvmLtoStdenv;
    }).overrideAttrs (prevAttrs: {
      mesonFlags =
        prevAttrs.mesonFlags or []
        ++ [
          (lib.mesonBool "b_lto" true)
          (lib.mesonOption "c_args" "-march=skylake")
          (lib.mesonOption "cpp_args" "-march=skylake")
        ];

      doCheck = false;
      doInstallCheck = false;
    });

  rust-analyzer-unwrapped-attuned = (attuneRust pkgs.rust-analyzer-unwrapped).overrideAttrs (prevAttrs: {
    env =
      prevAttrs.env
      // {
        RUSTFLAGS = toString [
          prevAttrs.env.RUSTFLAGS
          "-C embed-bitcode=yes" # Was implicitly disabled (?), needed for LTO
          "-C lto=fat"
          "-C opt-level=3"
        ];
      };
  });

  rust-analyzer-attuned = pkgs.rust-analyzer.override {
    rust-analyzer-unwrapped = self.packages.${system}.rust-analyzer-unwrapped-attuned;
  };

  steelix-attuned = (attuneRust pkgs.steelix).overrideAttrs (prevAttrs: {
    env =
      prevAttrs.env or {}
      // {
        RUSTFLAGS = toString [
          "-C lto=fat"
          "-C opt-level=3"
        ];
      };
  });

  umbriel-attuned =
    (pkgs.callPackage "${tackInputs.umbriel}/nix/package.nix" {
      stdenv = llvmLtoStdenv;
    }).overrideAttrs (prevAttrs: {
      mesonFlags =
        prevAttrs.mesonFlags or []
        ++ [
          (lib.mesonBool "b_lto" true)
          (lib.mesonOption "c_args" "-march=skylake")
          (lib.mesonOption "cpp_args" "-march=skylake")
        ];

      doCheck = false;
      doInstallCheck = false;
    });

  xdg-desktop-portal-umbriel-attuned =
    (pkgs.callPackage "${tackInputs.xdg-desktop-portal-umbriel}/nix/package.nix" {
      stdenv = llvmLtoStdenv;
    }).overrideAttrs (prevAttrs: {
      mesonFlags =
        prevAttrs.mesonFlags or []
        ++ [
          (lib.mesonBool "b_lto" true)
          (lib.mesonOption "c_args" "-march=skylake")
          (lib.mesonOption "cpp_args" "-march=skylake")

          (lib.mesonBool "tests" false)
        ];

      doCheck = false;
      doInstallCheck = false;
    });
}
