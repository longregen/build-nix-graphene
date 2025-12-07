{ lib, buildGradlePackage, androidSdk, openjdk21
, stdenv, autoPatchelfHook, zlib, git, fetchFromGitHub
, syncthingNativeLibs ? null  # Optional pre-built native libs
}:

let
  version = "2.0.12.1";

  # Override for AAPT2 jar to patch the native binary
  aapt2Override = src: stdenv.mkDerivation {
    name = src.name;
    nativeBuildInputs = [ openjdk21 autoPatchelfHook ];
    buildInputs = [ zlib stdenv.cc.cc.lib ];
    dontAutoPatchelf = true;
    phases = [ "buildPhase" "installPhase" ];
    buildPhase = ''
      cp ${src} aapt2.jar
      ${openjdk21}/bin/jar xf aapt2.jar aapt2
      chmod +x aapt2
      autoPatchelf aapt2
      ${openjdk21}/bin/jar uf aapt2.jar aapt2
    '';
    installPhase = ''
      cp aapt2.jar $out
    '';
  };

  # Whether we have native libs to include
  hasNativeLibs = syncthingNativeLibs != null;

in
buildGradlePackage {
  pname = "syncthing-fork";
  inherit version;

  # Fetch from GitHub with submodules
  # Using latest commit from main branch that matches our gradle.lock (AGP 8.13.1)
  src = fetchFromGitHub {
    owner = "researchxxl";
    repo = "syncthing-android";
    rev = "7cdd3a6db3814d5a7eb0d5d2dd44cccdc4a90a1e";  # Latest with AGP 8.13.1
    hash = "sha256-pYy2FdbWsbES/hbu40O2vPXNRVras75GSutj7/he2pI=";
    fetchSubmodules = true;  # Include syncthing submodule
  };
  lockFile = ./gradle.lock;

  # Override AAPT2 to patch the native binary for NixOS
  # AGP 8.13.1 uses AAPT2 version 13719691
  overrides = {
    "com.android.tools.build:aapt2:8.13.1-13719691" = {
      "aapt2-8.13.1-13719691-linux.jar" = aapt2Override;
    };
  };

  # Build release variant if we have native libs, otherwise debug
  # Skip native library build task - we provide pre-built libs
  gradleBuildFlags = if hasNativeLibs
    then [ "assembleRelease" "-x" ":syncthing:buildNative" ]
    else [ "assembleDebug" "-x" ":syncthing:buildNative" ];

  ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";
  JAVA_HOME = "${openjdk21}/lib/openjdk";

  # Set IS_COPILOT to skip native build dependency check in app/build.gradle.kts
  IS_COPILOT = "true";

  nativeBuildInputs = [ openjdk21 git ];

  # Patch build files to work in Nix environment
  postPatch = ''
    # Patch git calls in syncthing/build.gradle.kts to use static values
    substituteInPlace syncthing/build.gradle.kts \
      --replace 'getGitOutput(execOps, listOf("git", "describe", "--always"), dir)' '"v2.0.12"' \
      --replace 'getGitOutput(execOps, listOf("git", "log", "-1", "--format=%ct"), dir)' '"0"'

    # Update gradle wrapper to match Nix builder
    cat > gradle/wrapper/gradle-wrapper.properties << 'EOF'
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionSha256Sum=ed1a8d686605fd7c23bdf62c7fc7add1c5b23b2bbc3721e661934ef4a4911d7c
distributionUrl=https\://services.gradle.org/distributions/gradle-8.14.3-all.zip
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
EOF

    # Configure Gradle to use current JDK
    cat >> gradle.properties << EOF

# Nix build: Use current JDK
org.gradle.java.home=${openjdk21}/lib/openjdk
org.gradle.java.installations.paths=${openjdk21}/lib/openjdk
org.gradle.java.installations.auto-detect=false
org.gradle.java.installations.auto-download=false
EOF

    # Set up jniLibs directory
    mkdir -p app/src/main/jniLibs
    ${if hasNativeLibs then ''
      # Copy pre-built native libraries
      echo "Copying pre-built syncthing native libraries..."
      cp -r ${syncthingNativeLibs}/* app/src/main/jniLibs/
      ls -la app/src/main/jniLibs/
    '' else ''
      # Create empty jniLibs directories (APK will crash without native libs)
      mkdir -p app/src/main/jniLibs/arm64-v8a
      mkdir -p app/src/main/jniLibs/armeabi-v7a
      mkdir -p app/src/main/jniLibs/x86
      mkdir -p app/src/main/jniLibs/x86_64
      echo "WARNING: Building without native libs - APK will crash at runtime!"
    ''}
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    find app/build/outputs/apk -name "*.apk" -type f -exec cp {} $out/ \;
    runHook postInstall
  '';

  meta = with lib; {
    description = "A fork of Syncthing-Android with additional features" +
      (if hasNativeLibs then "" else " (without native syncthing binary - will crash!)");
    homepage = "https://github.com/catfriend1/syncthing-android";
    license = licenses.mpl20;
    platforms = platforms.all;
  };
}
