# CoMaps - Community fork of Organic Maps
# Using prebuilt APK due to complex build requirements:
# - 21+ git submodules (including boost ~800MB)
# - CMake cross-compilation with Android NDK
# - Data file generation (symbols, drules, maps)
# - Boost library bootstrapping
#
# Building from source would require:
# 1. Fetching source with all submodules recursively
# 2. Bootstrapping boost with b2
# 3. Running configure.sh to generate data files
# 4. CMake cross-compilation for each Android ABI
# 5. Gradle packaging
#
# Official sources:
# - Codeberg: https://codeberg.org/comaps/comaps
# - F-Droid: https://f-droid.org/en/packages/app.comaps.fdroid/

{ lib, stdenv, fetchurl }:

stdenv.mkDerivation rec {
  pname = "comaps";
  version = "2025.11.25-4";

  src = fetchurl {
    url = "https://codeberg.org/comaps/comaps/releases/download/v${version}/CoMaps-25112504-main-release.apk";
    sha256 = "135r89rl5azw34pa9jm7p1sk2lxsaiymak7dwj6f796fxrnl0kfa";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp $src $out/${pname}-${version}.apk
  '';

  meta = with lib; {
    description = "Community-led free & open source offline maps app based on OpenStreetMap";
    homepage = "https://codeberg.org/comaps/comaps";
    license = licenses.asl20;
    platforms = platforms.all;
    maintainers = [];
  };
}
