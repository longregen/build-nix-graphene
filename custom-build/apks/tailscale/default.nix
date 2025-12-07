# Build Tailscale Android APK
#
# Two-stage build:
# 1. tailscale-native.nix builds libtailscale.aar using gomobile
# 2. This file builds the Android APK using Gradle with the pre-built AAR
#
{ lib
, buildGradlePackage
, androidSdk
, openjdk17
, fetchFromGitHub
, stdenv
, autoPatchelfHook
, zlib
, libtailscaleAar
}:

let
  version = "1.82.0";
  rev = "207d15a909601fc7de657f15f6f0e16147a53bc1";

in buildGradlePackage {
  pname = "tailscale";
  inherit version;

  src = fetchFromGitHub {
    owner = "tailscale";
    repo = "tailscale-android";
    inherit rev;
    hash = "sha256-ih0KFFeOL9XTRfW29ChR/xuy8ZTwc5GWKlM0GJhallM=";
    fetchSubmodules = false;
  };

  lockFile = ./gradle.lock;

  gradleBuildFlags = [ "assembleDebug" ];

  ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";

  nativeBuildInputs = [
    openjdk17
    autoPatchelfHook
  ];

  buildInputs = [
    zlib
    stdenv.cc.cc.lib
  ];

  # Patch AAPT2 binary and set up the build
  postPatch = ''
    # Navigate to android subproject
    cd android

    # Create libs directory and copy pre-built AAR
    mkdir -p libs
    cp ${libtailscaleAar}/libtailscale.aar libs/

    # Create tailscale.version file
    cat > ../tailscale.version << 'EOF'
VERSION_SHORT="${version}"
VERSION_LONG="${version}-nix"
VERSION_GIT_HASH="nix-build"
EXTRA=""
EOF
  '';

  # Override AAPT2 to patch the native binary
  overrides = {
    "com.android.tools.build:aapt2:8.6.1-11315950" = {
      "aapt2-8.6.1-11315950-linux.jar" = src: stdenv.mkDerivation {
        name = src.name;
        nativeBuildInputs = [ openjdk17 autoPatchelfHook ];
        buildInputs = [ zlib stdenv.cc.cc.lib ];
        dontAutoPatchelf = true;
        phases = [ "buildPhase" "installPhase" ];
        buildPhase = ''
          cp ${src} aapt2.jar
          ${openjdk17}/bin/jar xf aapt2.jar aapt2
          chmod +x aapt2
          autoPatchelf aapt2
          ${openjdk17}/bin/jar uf aapt2.jar aapt2
        '';
        installPhase = "cp aapt2.jar $out";
      };
    };
  };

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    find . -name "*.apk" -type f -exec cp {} $out/ \;

    runHook postInstall
  '';

  meta = with lib; {
    description = "Tailscale Android client";
    homepage = "https://tailscale.com";
    license = licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
