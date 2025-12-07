{ config, pkgs, lib, customApks ? {}, ... }:

let
  # Build Firefox APK (simple fetchurl, doesn't need gradle2nix)
  fenixApk = pkgs.callPackage ./apks/fenix/default.nix {};

  # Helper to find APK file in a derivation output
  # Some builds output to $out directly, others to $out/*.apk
  findApk = drv: "${drv}";
in
{
  # GrapheneOS configuration
  flavor = "grapheneos";
  device = "caiman";  # Pixel 9 Pro - change this to your device codename
                      # Supported: akita, barbet, bluejay, bramble, caiman,
                      # cheetah, comet, coral, felix, flame, husky, komodo,
                      # lynx, oriole, panther, raven, redfin, shiba, sunfish,
                      # tangorpro, tegu, tokay

  grapheneos = {
    # Use the stable channel
    channel = "stable";
  };

  # Add custom prebuilt apps
  apps.prebuilt = {
    # Firefox for Android
    Fenix = {
      enable = true;
      apk = fenixApk;
      certificate = "PRESIGNED";
      packageName = "org.mozilla.firefox";
      privileged = false;
      partition = "product";
    };

    # IronFox - privacy-focused Firefox fork
    IronFox = lib.mkIf (customApks ? ironfox) {
      enable = true;
      apk = findApk customApks.ironfox;
      certificate = "PRESIGNED";
      packageName = "org.ironfoxoss.ironfox";
      privileged = false;
      partition = "product";
    };

    # Aegis Authenticator - 2FA app
    Aegis = lib.mkIf (customApks ? aegis) {
      enable = true;
      apk = findApk customApks.aegis;
      certificate = "PRESIGNED";
      packageName = "com.beemdevelopment.aegis";
      privileged = false;
      partition = "product";
    };

    # Bitwarden Password Manager
    Bitwarden = lib.mkIf (customApks ? bitwarden) {
      enable = true;
      apk = findApk customApks.bitwarden;
      certificate = "PRESIGNED";
      packageName = "com.x8bit.bitwarden";
      privileged = false;
      partition = "product";
    };

    # CoMaps - offline maps
    CoMaps = lib.mkIf (customApks ? comaps) {
      enable = true;
      apk = findApk customApks.comaps;
      certificate = "PRESIGNED";
      packageName = "app.comaps.fdroid";
      privileged = false;
      partition = "product";
    };

    # Fossify Calendar
    FossifyCalendar = lib.mkIf (customApks ? "fossify-calendar") {
      enable = true;
      apk = findApk customApks."fossify-calendar";
      certificate = "PRESIGNED";
      packageName = "org.fossify.calendar";
      privileged = false;
      partition = "product";
    };

    # Fossify Contacts
    FossifyContacts = lib.mkIf (customApks ? "fossify-contacts") {
      enable = true;
      apk = findApk customApks."fossify-contacts";
      certificate = "PRESIGNED";
      packageName = "org.fossify.contacts";
      privileged = false;
      partition = "product";
    };

    # Fossify Files
    FossifyFiles = lib.mkIf (customApks ? "fossify-files") {
      enable = true;
      apk = findApk customApks."fossify-files";
      certificate = "PRESIGNED";
      packageName = "org.fossify.filemanager";
      privileged = false;
      partition = "product";
    };

    # Fossify Gallery
    FossifyGallery = lib.mkIf (customApks ? "fossify-gallery") {
      enable = true;
      apk = findApk customApks."fossify-gallery";
      certificate = "PRESIGNED";
      packageName = "org.fossify.gallery";
      privileged = false;
      partition = "product";
    };

    # FUTO Keyboard
    FutoKeyboard = lib.mkIf (customApks ? "futo-keyboard") {
      enable = true;
      apk = findApk customApks."futo-keyboard";
      certificate = "PRESIGNED";
      packageName = "org.futo.inputmethod.latin";
      privileged = false;
      partition = "product";
    };

    # AntennaPod - podcast manager
    AntennaPod = lib.mkIf (customApks ? antennapod) {
      enable = true;
      apk = findApk customApks.antennapod;
      certificate = "PRESIGNED";
      packageName = "de.danoeh.antennapod";
      privileged = false;
      partition = "product";
    };

    # Logseq - knowledge management
    Logseq = lib.mkIf (customApks ? logseq) {
      enable = true;
      apk = findApk customApks.logseq;
      certificate = "PRESIGNED";
      packageName = "com.logseq.logseq";
      privileged = false;
      partition = "product";
    };

    # Molly - Signal fork
    Molly = lib.mkIf (customApks ? molly) {
      enable = true;
      apk = findApk customApks.molly;
      certificate = "PRESIGNED";
      packageName = "im.molly.app";
      privileged = false;
      partition = "product";
    };

    # Syncthing Fork
    SyncthingFork = lib.mkIf (customApks ? "syncthing-fork") {
      enable = true;
      apk = findApk customApks."syncthing-fork";
      certificate = "PRESIGNED";
      packageName = "com.github.catfriend1.syncthingandroid";
      privileged = false;
      partition = "product";
    };

    # Tailscale VPN
    Tailscale = lib.mkIf (customApks ? tailscale) {
      enable = true;
      apk = findApk customApks.tailscale;
      certificate = "PRESIGNED";
      packageName = "com.tailscale.ipn";
      privileged = false;
      partition = "product";
      # Tailscale needs VPN permissions
      defaultPermissions = [ "INTERNET" "ACCESS_NETWORK_STATE" "ACCESS_WIFI_STATE" ];
    };
  };

  # Enable ccache for faster builds
  ccache.enable = false;

  # Signing configuration
  signing.enable = false;
}
