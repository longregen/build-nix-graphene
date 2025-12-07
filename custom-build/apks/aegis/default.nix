{ lib, buildGradlePackage, androidSdk, openjdk17, fetchFromGitHub, git, protobuf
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
in
buildGradlePackage {
  pname = "aegis";
  version = "3.4.1";

  src = fetchFromGitHub {
    owner = "beemdevelopment";
    repo = "Aegis";
    rev = "v3.4.1";
    hash = "sha256-XoXFsHUnEtXs7WpgsTr48oO/njYk8nRchDXB9AegUlg=";
  };
  lockFile = ./gradle.lock;

  # Override AAPT2 to patch the native binary for NixOS
  overrides = {
    "com.android.tools.build:aapt2:8.10.0-12782657" = {
      "aapt2-8.10.0-12782657-linux.jar" = aapt2Override;
    };
  };

  gradleBuildFlags = [ "assembleRelease" ];

  ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";

  nativeBuildInputs = [ openjdk17 git protobuf ];

  # Patch out git calls in build.gradle - use static values instead
  # Also configure protobuf to use system protoc instead of downloading
  postPatch = ''
    substituteInPlace app/build.gradle \
      --replace 'def getGitHash = { -> return getCmdOutput(["git", "rev-parse", "--short", "HEAD"]) }' \
                'def getGitHash = { -> return "v3.4.1" }' \
      --replace 'def getGitBranch = { -> return getCmdOutput(["git", "rev-parse", "--abbrev-ref", "HEAD"]) }' \
                'def getGitBranch = { -> return "main" }' \
      --replace "artifact = 'com.google.protobuf:protoc:3.25.1'" \
                "path = '${protobuf}/bin/protoc'"
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp app/build/outputs/apk/release/app-release-unsigned.apk $out/aegis-3.4.1.apk
    runHook postInstall
  '';

  meta = with lib; {
    description = "A free, secure and open source app for Android to manage your 2-step verification tokens";
    homepage = "https://getaegis.app/";
    license = licenses.gpl3Plus;
    platforms = platforms.all;
  };
}
