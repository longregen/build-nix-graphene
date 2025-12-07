# Logseq - Privacy-first knowledge management app
# Using prebuilt APK due to complex multi-stage build:
# - ClojureScript compilation with shadow-cljs
# - npm dependencies (200+)
# - Capacitor sync for mobile assets
# - Gradle packaging for Android
#
# Building from source would require:
# 1. Node.js 22.20+ and yarn
# 2. shadow-cljs for ClojureScript compilation
# 3. gulp for asset processing
# 4. webpack for worker bundling
# 5. Capacitor CLI for Android sync
# 6. Gradle for final APK packaging
#
# Official sources:
# - GitHub: https://github.com/logseq/logseq
# - Website: https://logseq.com

{ lib, stdenv, fetchurl }:

stdenv.mkDerivation rec {
  pname = "logseq";
  version = "0.10.15";

  src = fetchurl {
    url = "https://github.com/logseq/logseq/releases/download/${version}/Logseq-android-${version}.apk";
    sha256 = "1s3imdbdpgxzdjmka6nkryx732ivj4kljj1h4pkvv1sq738b6rrw";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp $src $out/${pname}-${version}.apk
  '';

  meta = with lib; {
    description = "Privacy-first, open-source knowledge management platform";
    homepage = "https://logseq.com";
    license = licenses.agpl3Plus;
    platforms = platforms.all;
    maintainers = [];
  };
}
