# Build syncthing native library for Android
# Cross-compiles syncthing as libsyncthingnative.so for 4 Android architectures
#
# Uses buildGoModule for dependency management with vendorHash
{ lib, buildGoModule, androidSdk, git, fetchFromGitHub }:

let
  # Syncthing version matching the submodule
  version = "2.0.12";

  # NDK version required by syncthing-fork
  ndkVersion = "29.0.14206865";

  # Android min SDK for API level (determines compiler target)
  minSdk = "23";

  # Build targets for Android
  buildTargets = [
    { arch = "arm"; goarch = "arm"; jniDir = "armeabi-v7a"; cc = "armv7a-linux-androideabi${minSdk}-clang"; }
    { arch = "arm64"; goarch = "arm64"; jniDir = "arm64-v8a"; cc = "aarch64-linux-android${minSdk}-clang"; }
    { arch = "x86"; goarch = "386"; jniDir = "x86"; cc = "i686-linux-android${minSdk}-clang"; }
    { arch = "x86_64"; goarch = "amd64"; jniDir = "x86_64"; cc = "x86_64-linux-android${minSdk}-clang"; }
  ];

  # Path to NDK toolchain
  ndkHome = "${androidSdk}/libexec/android-sdk/ndk/${ndkVersion}";
  toolchainBin = "${ndkHome}/toolchains/llvm/prebuilt/linux-x86_64/bin";

in buildGoModule {
  pname = "syncthing-native";
  inherit version;

  # Fetch syncthing source from GitHub
  # This commit matches syncthing-fork v2.0.12.1's submodule
  src = fetchFromGitHub {
    owner = "syncthing";
    repo = "syncthing";
    rev = "v${version}";  # ce884e5d7253ed82379f918e169438eb64fcece0
    hash = "sha256-bWClKODxzcSbKiKFcgDKbRGih8KaSeVpltiFDAE8sHM=";
  };

  # Vendor hash for syncthing v2.0.12
  vendorHash = "sha256-Xiod2Bd+uXcOpZ0rt8my8jkNdkdUhuoz5fcce+6JMXY=";

  nativeBuildInputs = [ git ];

  # Don't run standard go build - we use build.go with custom flags
  buildPhase = ''
    runHook preBuild

    export HOME=$TMPDIR
    export GOFLAGS="-buildvcs=false"

    # Build for each architecture
    # Note: Don't set CC globally - build.go handles cross-compilation internally
    # We pass the CC path via -cc flag, and build.go sets the appropriate env vars
    ${lib.concatMapStringsSep "\n" (target: ''
      echo "Building for ${target.arch} (${target.jniDir})..."

      mkdir -p $out/${target.jniDir}

      # Run build.go - it will handle CGO_ENABLED and CC internally for cross-compile
      # The -cc flag tells build.go which compiler to use for the target
      EXTRA_LDFLAGS="-checklinkname=0" \
      go run build.go \
        -goos android \
        -goarch ${target.goarch} \
        -cc "${toolchainBin}/${target.cc}" \
        -version "v${version}" \
        -no-upgrade \
        build

      mv syncthing $out/${target.jniDir}/libsyncthingnative.so
      echo "Built ${target.jniDir}/libsyncthingnative.so"
    '') buildTargets}

    runHook postBuild
  '';

  # Skip standard install phase
  installPhase = ''
    runHook preInstall
    # Output already in $out from buildPhase
    runHook postInstall
  '';

  # Skip tests - they're for native platform, not Android
  doCheck = false;

  meta = with lib; {
    description = "Syncthing native library for Android";
    homepage = "https://syncthing.net";
    license = licenses.mpl20;
    platforms = [ "x86_64-linux" ];
  };
}
