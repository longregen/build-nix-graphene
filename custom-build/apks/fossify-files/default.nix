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

  pname = "fossify-files";
  version = "1.4.0";
in
buildGradlePackage {
  inherit pname version;

  src = fetchFromGitHub {
    owner = "FossifyOrg";
    repo = "File-Manager";
    rev = version;
    hash = "sha256-VQyzzRcXopqY1EqJ04UDPhBePqZGVDPq2AR/LPOGGRk=";
  };
  lockFile = ./gradle.lock;

  # Override AAPT2 to patch the native binary for NixOS
  overrides = {
    "com.android.tools.build:aapt2:8.11.1-12782657" = {
      "aapt2-8.11.1-12782657-linux.jar" = aapt2Override;
    };
  };

  gradleBuildFlags = [ "assembleFossRelease" ];

  ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";

  nativeBuildInputs = [ openjdk17 ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp app/build/outputs/apk/foss/release/file-manager-*-foss-release-unsigned.apk $out/${pname}-${version}.apk
    runHook postInstall
  '';

  meta = with lib; {
    description = "A simple file manager for browsing and editing files and directories";
    homepage = "https://github.com/FossifyOrg/File-Manager";
    license = licenses.gpl3Plus;
    platforms = platforms.all;
  };
}
