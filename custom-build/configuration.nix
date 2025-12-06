{ config, pkgs, lib, ... }:

let
  # Build Firefox APK
  fenixApk = pkgs.callPackage ./apks/fenix/default.nix {};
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
    Fenix = {
      enable = true;
      apk = fenixApk;
      certificate = "PRESIGNED";  # Use Mozilla's signature
      packageName = "org.mozilla.firefox";
      privileged = false;
      partition = "product";
    };
  };

  # Enable ccache for faster builds
  # Remember to add /var/cache/ccache as an additional sandbox path to your Nix config:
  # nix.settings.sandbox-paths = [ "/var/cache/ccache" ];
  ccache.enable = false;  # Set to true if you have ccache configured

  # Signing configuration
  # For production builds, set signing.enable = true and configure keyStorePath
  # For testing, use test keys (signing.enable = false)
  signing.enable = false;
}
