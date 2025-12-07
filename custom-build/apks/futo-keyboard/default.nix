{ lib, buildGradlePackage, androidSdk, openjdk17, fetchFromGitHub
, stdenv, autoPatchelfHook, zlib, python3
}:

let
  # Override for AAPT2 jar to patch the native binary
  aapt2Override = src: stdenv.mkDerivation {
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
    installPhase = ''
      cp aapt2.jar $out
    '';
  };

  pname = "futo-keyboard";
  version = "0.1.26.2";
in
buildGradlePackage {
  inherit pname version;

  src = fetchFromGitHub {
    owner = "futo-org";
    repo = "android-keyboard";
    rev = version;
    hash = "sha256-OfCYnZbmbE6NlRDsdP/3G+O2E2gEid4LgNCCT1qdtOo=";
    fetchSubmodules = true;
  };
  lockFile = ./gradle.lock;

  # Override AAPT2 to patch the native binary for NixOS
  overrides = {
    "com.android.tools.build:aapt2:8.10.1-12782657" = {
      "aapt2-8.10.1-12782657-linux.jar" = aapt2Override;
    };
  };

  # Build stable release variant
  gradleBuildFlags = [ "assembleStableRelease" ];

  ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";

  # Set version name/code to avoid git describe
  VERSION_NAME = version;
  VERSION_CODE = "12602"; # derived from 0.1.26.2 -> 1*10000 + 26*100 + 2 = 12602

  nativeBuildInputs = [ openjdk17 python3 ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    # Find and copy the stable release APK (name may vary)
    find . -path "*stable/release/*.apk" -exec cp {} $out/${pname}-${version}.apk \;
    runHook postInstall
  '';

  meta = with lib; {
    description = "A modern keyboard for Android with voice input, swipe, and AI features";
    homepage = "https://keyboard.futo.org/";
    license = licenses.asl20; # Apache 2.0 license
    platforms = platforms.all;
  };
}
