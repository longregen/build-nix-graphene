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
in
buildGradlePackage {
  pname = "molly";
  version = "7.66.5-1";

  src = fetchFromGitHub {
    owner = "mollyim";
    repo = "mollyim-android";
    rev = "v7.66.5-1";
    hash = "sha256-5ji5wOPZRI0UoSkroihc/iPPCXstfGs970HsAKVuP5k=";
    fetchSubmodules = true;
  };
  lockFile = ./gradle.lock;

  # Override AAPT2 to patch the native binary for NixOS
  overrides = {
    "com.android.tools.build:aapt2:8.10.1-12782657" = {
      "aapt2-8.10.1-12782657-linux.jar" = aapt2Override;
    };
  };

  # Build the FOSS variant without Google Services
  gradleBuildFlags = [ "assembleProdFossWebsiteDebug" ];

  ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";
  JAVA_HOME = "${openjdk17}/lib/openjdk";

  nativeBuildInputs = [ openjdk17 ];

  # Disable dependency verification (we're using our own lockfile for reproducibility)
  # and update gradle wrapper to match the Nix builder's version
  postPatch = ''
    rm -f gradle/verification-metadata.xml

    # Update gradle wrapper to 8.14.3 to match Nix builder
    cat > gradle/wrapper/gradle-wrapper.properties << 'EOF'
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionSha256Sum=ed1a8d686605fd7c23bdf62c7fc7add1c5b23b2bbc3721e661934ef4a4911d7c
distributionUrl=https\://services.gradle.org/distributions/gradle-8.14.3-all.zip
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
EOF

    # Configure Gradle to use current JDK instead of auto-detecting toolchain
    cat >> gradle.properties << EOF

# Nix build: Use current JDK
org.gradle.java.home=${openjdk17}/lib/openjdk
org.gradle.java.installations.paths=${openjdk17}/lib/openjdk
org.gradle.java.installations.auto-detect=false
org.gradle.java.installations.auto-download=false
EOF
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    find app/build/outputs/apk -name "*.apk" -type f -exec cp {} $out/ \;
    runHook postInstall
  '';

  meta = with lib; {
    description = "A hardened fork of Signal for Android with enhanced privacy and security features";
    homepage = "https://molly.im/";
    license = licenses.gpl3Plus;
    platforms = platforms.all;
  };
}
