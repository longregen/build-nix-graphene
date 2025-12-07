{
  description = "Android APK builds using gradle2nix v2";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    gradle2nix.url = "github:tadfisher/gradle2nix/v2";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, gradle2nix, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config.android_sdk.accept_license = true;
          config.allowUnfree = true;
        };

        androidComposition = pkgs.androidenv.composeAndroidPackages {
          platformVersions = [ "36" "35" "34" "33" "30" "23" ];
          buildToolsVersions = [ "36.0.0" "35.0.0" "34.0.0" "33.0.1" "30.0.3" ];
          includeEmulator = false;
          includeNDK = true;
          ndkVersions = [ "23.1.7779620" "28.0.13004108" "28.2.13676358" "29.0.14206865" ];
          includeSources = false;
          includeSystemImages = false;
          abiVersions = [ "arm64-v8a" "x86_64" ];
          cmakeVersions = [ "3.22.1" "3.31.0" ];
        };

        androidSdk = androidComposition.androidsdk;

        buildGradlePackage = gradle2nix.builders.${system}.buildGradlePackage;

        # Common build arguments for Android apps
        mkAndroidApp = { pname, version, src, lockFile, gradleFlags ? [ "assembleRelease" ], ... }@args:
          buildGradlePackage (args // {
            inherit pname version src lockFile;
            gradleBuildFlags = gradleFlags;

            ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
            ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";

            nativeBuildInputs = (args.nativeBuildInputs or []) ++ [
              pkgs.openjdk17
            ];

            installPhase = args.installPhase or ''
              runHook preInstall
              mkdir -p $out
              find . -name "*.apk" -type f -exec cp {} $out/ \;
              runHook postInstall
            '';
          });

        # FHS environment for running gradle2nix with native Android tools (Java 17)
        fhsEnv = pkgs.buildFHSEnv {
          name = "android-fhs-env";
          targetPkgs = pkgs: with pkgs; [
            androidSdk
            gradle
            openjdk17
            git
            gradle2nix.packages.${system}.default
            # Common libs needed by Android tools
            zlib
            glibc
            stdenv.cc.cc.lib
            libcxx
            ncurses5
            freetype
            fontconfig
          ];
          multiPkgs = pkgs: with pkgs; [
            zlib
          ];
          runScript = "bash";
          profile = ''
            export ANDROID_HOME="${androidSdk}/libexec/android-sdk"
            export ANDROID_SDK_ROOT="${androidSdk}/libexec/android-sdk"
            export JAVA_HOME="${pkgs.openjdk17}/lib/openjdk"
          '';
        };

        # FHS environment with Java 21 for syncthing-fork and Go for native builds
        fhsEnv21 = pkgs.buildFHSEnv {
          name = "android-fhs-env-java21";
          targetPkgs = pkgs: with pkgs; [
            androidSdk
            gradle
            openjdk21
            go
            python3
            git
            gradle2nix.packages.${system}.default
            # Common libs needed by Android tools
            zlib
            glibc
            stdenv.cc.cc.lib
            libcxx
            ncurses5
            freetype
            fontconfig
          ];
          multiPkgs = pkgs: with pkgs; [
            zlib
          ];
          runScript = "bash";
          profile = ''
            export ANDROID_HOME="${androidSdk}/libexec/android-sdk"
            export ANDROID_SDK_ROOT="${androidSdk}/libexec/android-sdk"
            export JAVA_HOME="${pkgs.openjdk21}/lib/openjdk"
          '';
        };

      in {
        devShells.default = pkgs.mkShell {
          buildInputs = [
            androidSdk
            pkgs.gradle
            pkgs.openjdk17
            pkgs.git
            gradle2nix.packages.${system}.default
          ];

          ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
          ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";
          JAVA_HOME = "${pkgs.openjdk17}/lib/openjdk";

          shellHook = ''
            echo "Android SDK: $ANDROID_HOME"
            echo "Java Home: $JAVA_HOME"
            echo ""
            echo "To generate a gradle.lock for an app:"
            echo "  cd <app>/src && gradle2nix -t assembleRelease"
            echo ""
            echo "If AAPT2 fails, use the FHS shell instead:"
            echo "  nix develop .#fhs"
          '';
        };

        # FHS shell for lockfile generation (handles native binaries)
        devShells.fhs = fhsEnv.env;

        packages = {
          aegis = pkgs.callPackage ./aegis {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk17 fetchFromGitHub git protobuf stdenv autoPatchelfHook zlib;
          };

          fossify-calendar = pkgs.callPackage ./fossify-calendar {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk17 fetchFromGitHub stdenv autoPatchelfHook zlib;
          };

          fossify-contacts = pkgs.callPackage ./fossify-contacts {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk17 fetchFromGitHub stdenv autoPatchelfHook zlib;
          };

          fossify-files = pkgs.callPackage ./fossify-files {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk17 fetchFromGitHub stdenv autoPatchelfHook zlib;
          };

          fossify-gallery = pkgs.callPackage ./fossify-gallery {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk17 fetchFromGitHub stdenv autoPatchelfHook zlib;
          };

          antennapod = pkgs.callPackage ./antennapod {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk17 fetchFromGitHub stdenv autoPatchelfHook zlib;
          };

          futo-keyboard = pkgs.callPackage ./futo-keyboard {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk17 fetchFromGitHub stdenv autoPatchelfHook zlib python3;
          };

          molly = pkgs.callPackage ./molly {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk17 fetchFromGitHub stdenv autoPatchelfHook zlib;
          };

          # Build Go 1.25.5 from source (for syncthing native build reproducibility)
          go-1_25_5 = pkgs.callPackage ./syncthing-fork/go-1.25.5.nix {
            inherit (pkgs) go;  # Use system go as bootstrap
          };

          # Build syncthing native library for Android
          # Uses buildGoModule to handle Go dependencies properly
          syncthing-native = pkgs.callPackage ./syncthing-fork/syncthing-native.nix {
            inherit androidSdk;
            inherit (pkgs) buildGoModule git fetchFromGitHub;
          };

          # Syncthing-fork without native libs (for testing Gradle build)
          syncthing-fork-gradle-only = pkgs.callPackage ./syncthing-fork {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk21 stdenv autoPatchelfHook zlib git fetchFromGitHub;
            syncthingNativeLibs = null;
          };

          # Complete syncthing-fork with native libs
          syncthing-fork = pkgs.callPackage ./syncthing-fork {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) openjdk21 stdenv autoPatchelfHook zlib git fetchFromGitHub;
            syncthingNativeLibs = self.packages.${system}.syncthing-native;
          };

          # Build libtailscale.aar for Android
          tailscale-native = pkgs.callPackage ./tailscale/tailscale-native.nix {
            inherit androidSdk pkgs;
            go_1_25_5 = self.packages.${system}.go-1_25_5;
            inherit (pkgs) git fetchFromGitHub stdenv cacert openjdk17;
          };

          # Build Tailscale Android APK
          tailscale = pkgs.callPackage ./tailscale {
            inherit buildGradlePackage androidSdk;
            inherit (pkgs) lib openjdk17 fetchFromGitHub stdenv autoPatchelfHook zlib;
            libtailscaleAar = self.packages.${system}.tailscale-native;
          };

          # IronFox - prebuilt APK (Mozilla build system too complex to package)
          ironfox = pkgs.callPackage ./ironfox {
            inherit (pkgs) lib stdenv fetchurl;
          };

          # CoMaps - prebuilt APK (complex CMake + 21 submodules including boost)
          comaps = pkgs.callPackage ./comaps {
            inherit (pkgs) lib stdenv fetchurl;
          };

          # Logseq - prebuilt APK (complex ClojureScript + Capacitor + Gradle)
          logseq = pkgs.callPackage ./logseq {
            inherit (pkgs) lib stdenv fetchurl;
          };

          # Bitwarden - prebuilt F-Droid APK (requires private SDK for source build)
          bitwarden = pkgs.callPackage ./bitwarden {
            inherit (pkgs) lib stdenv fetchurl;
          };

          # FHS binary for running gradle2nix with native Android tools
          fhs-shell = fhsEnv;

          # FHS shell with Java 21 for syncthing-fork
          fhs-shell-21 = fhsEnv21;
        };

        lib = {
          inherit mkAndroidApp buildGradlePackage androidSdk;
        };
      }
    );
}
