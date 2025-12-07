# Bitwarden Password Manager - F-Droid variant
# Using prebuilt APK from official GitHub releases.
#
# The F-Droid variant excludes:
# - Firebase push notifications
# - Crash/error reporting SDKs
# - Other proprietary Google dependencies
#
# Building from source requires:
# - Private SDK (com.bitwarden:sdk-android) from GitHub Packages
# - The SDK is built from bitwarden/sdk-internal using Rust + UniFFI
# - Rust cross-compilation to 4 Android targets
# - UniFFI Kotlin bindings generation
#
# Official sources:
# - GitHub: https://github.com/bitwarden/android
# - Website: https://bitwarden.com

{ lib, stdenv, fetchurl }:

stdenv.mkDerivation rec {
  pname = "bitwarden";
  version = "2025.11.1";

  src = fetchurl {
    url = "https://github.com/bitwarden/android/releases/download/v${version}-bwpm/com.x8bit.bitwarden-fdroid.apk";
    sha256 = "0hzcpffbwa359shkwv1swkd0pdc47ck5azjylhdwx8v3495drmms";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp $src $out/${pname}-${version}-fdroid.apk
  '';

  meta = with lib; {
    description = "Open source password manager (F-Droid variant)";
    homepage = "https://bitwarden.com";
    license = licenses.gpl3Only;
    platforms = platforms.all;
    maintainers = [];
  };
}
