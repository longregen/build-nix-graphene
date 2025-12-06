# SPDX-FileCopyrightText: 2025 Custom Build Contributors
# SPDX-License-Identifier: MIT

{ lib, stdenv, fetchurl }:

stdenv.mkDerivation rec {
  pname = "fenix";
  version = "145.0";

  src = fetchurl {
    # Firefox for Android release APK from Mozilla
    url = "https://archive.mozilla.org/pub/fenix/releases/${version}/android/fenix-${version}-android-arm64-v8a/fenix-${version}.multi.android-arm64-v8a.apk";
    sha256 = "09xghi2521g93np8xp334m8w1fv6hkw49lqxgxmas85fvmkhbgxx";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    cp $src $out
  '';

  meta = with lib; {
    description = "Firefox for Android (Fenix)";
    homepage = "https://www.mozilla.org/firefox/mobile/";
    license = licenses.mpl20;
    platforms = platforms.all;
  };
}
