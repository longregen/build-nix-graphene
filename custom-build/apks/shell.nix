# Shell environment for building Android apps with gradle2nix
{ pkgs ? import (fetchTarball "https://github.com/NixOS/nixpkgs/archive/nixos-unstable.tar.gz") {} }:

let
  androidComposition = pkgs.androidenv.composeAndroidPackages {
    platformVersions = [ "35" "34" "33" "30" "23" ];
    buildToolsVersions = [ "35.0.0" "34.0.0" "33.0.1" "30.0.3" ];
    includeEmulator = false;
    includeNDK = true;
    includeSources = false;
    includeSystemImages = false;
    abiVersions = [ "arm64-v8a" "x86_64" ];
    cmakeVersions = [ "3.22.1" ];
  };
in
pkgs.mkShell {
  buildInputs = with pkgs; [
    androidComposition.androidsdk
    gradle
    openjdk17
    git
  ];

  ANDROID_HOME = "${androidComposition.androidsdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${androidComposition.androidsdk}/libexec/android-sdk";
  JAVA_HOME = "${pkgs.openjdk17}/lib/openjdk";
}
