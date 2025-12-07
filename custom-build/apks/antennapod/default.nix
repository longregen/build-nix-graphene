{ lib, buildGradlePackage, androidSdk, openjdk17, fetchFromGitHub
, stdenv, autoPatchelfHook, zlib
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

  pname = "antennapod";
  version = "3.9.0";
in
buildGradlePackage {
  inherit pname version;

  src = fetchFromGitHub {
    owner = "AntennaPod";
    repo = "AntennaPod";
    rev = version;
    hash = "sha256-QrRHsWuu95eQloft13x6AGBAqsKcyJwGuhve/DiRWSo=";
    fetchSubmodules = true;
  };
  lockFile = ./gradle.lock;

  # Override AAPT2 to patch the native binary for NixOS
  overrides = {
    "com.android.tools.build:aapt2:8.6.0-11315950" = {
      "aapt2-8.6.0-11315950-linux.jar" = aapt2Override;
    };
  };

  # Build free (non-Google Play) debug variant to avoid signing validation
  gradleBuildFlags = [ "assembleFreeDebug" ];

  ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";

  nativeBuildInputs = [ openjdk17 ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp app/build/outputs/apk/free/debug/app-free-debug.apk $out/${pname}-${version}.apk
    runHook postInstall
  '';

  meta = with lib; {
    description = "A podcast manager for Android";
    homepage = "https://antennapod.org/";
    license = licenses.mit;
    platforms = platforms.all;
  };
}
