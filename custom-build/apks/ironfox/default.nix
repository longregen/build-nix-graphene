# IronFox - Privacy-focused Firefox fork for Android
# Using prebuilt APK from official releases due to complex Mozilla build system
#
# IronFox is a fork of Mull Browser, based on Mozilla Firefox.
# Building from source requires the full Mozilla build infrastructure (mach, Rust, LLVM, etc.)
# which would take 10+ days to package properly for Nix.
#
# Official sources:
# - GitLab: https://gitlab.com/ironfox-oss/IronFox
# - F-Droid repo: https://codeberg.org/ironfox-oss/fdroid

{ lib, stdenv, fetchurl }:

stdenv.mkDerivation rec {
  pname = "ironfox";
  version = "145.0.2";

  src = fetchurl {
    url = "https://gitlab.com/ironfox-oss/IronFox/-/releases/v${version}/downloads/IronFox-v${version}-arm64-v8a.apk";
    sha256 = "01rwk5vfwlysa4hsqvfyf22zg4pvlvn53gxjnw03bp3n6ngbqz74";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp $src $out/${pname}-${version}.apk
  '';

  meta = with lib; {
    description = "Private, secure, user-first web browser for Android (Firefox fork)";
    homepage = "https://gitlab.com/ironfox-oss/IronFox";
    license = licenses.mpl20;
    platforms = platforms.all;
    maintainers = [];
  };
}
