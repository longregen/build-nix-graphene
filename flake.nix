{
  description = "Custom GrapheneOS builds with prebuilt APKs";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # APK builds flake
    apks.url = "path:./custom-build/apks";

    # Robotnix for GrapheneOS builds
    robotnix.url = "github:nix-community/robotnix";
  };

  outputs = { self, nixpkgs, apks, robotnix }:
    let
      system = "x86_64-linux";

      # All APK packages from the apks flake
      apkPackages = apks.packages.${system};

      # Filter to only actual APK outputs (exclude dev tools like fhs-shell)
      apkNames = [
        "aegis"
        "antennapod"
        "bitwarden"
        "comaps"
        "fossify-calendar"
        "fossify-contacts"
        "fossify-files"
        "fossify-gallery"
        "futo-keyboard"
        "ironfox"
        "logseq"
        "molly"
        "syncthing-fork"
        "tailscale"
      ];

      # Build attrset of just the APKs
      apkOutputs = nixpkgs.lib.genAttrs apkNames (name: apkPackages.${name});

      # Robotnix configuration with custom APKs injected
      robotnixConfig = robotnix.lib.robotnixSystem {
        imports = [ ./custom-build/configuration.nix ];
        # Inject custom APKs via module args
        _module.args.customApks = apkOutputs;
      };
    in
    {
      # Standard packages output
      packages.${system} = apkOutputs // {
        # Robotnix image outputs
        img = robotnixConfig.img;
        factoryImg = robotnixConfig.factoryImg;
        ota = robotnixConfig.ota;

        # Default to the bootable image
        default = robotnixConfig.img;
      };

      # Hydra jobset
      hydraJobs = {
        # Individual APK jobs
        inherit (apkOutputs)
          aegis
          antennapod
          bitwarden
          comaps
          fossify-calendar
          fossify-contacts
          fossify-files
          fossify-gallery
          futo-keyboard
          ironfox
          logseq
          molly
          syncthing-fork
          tailscale;

        # Robotnix image jobs
        img = robotnixConfig.img;
        factoryImg = robotnixConfig.factoryImg;
        ota = robotnixConfig.ota;
      };

      # Expose robotnix configuration for advanced usage
      robotnixConfigurations.customGrapheneOS = robotnixConfig;

      # Dev shells from apks flake
      devShells.${system} = {
        default = apks.devShells.${system}.default;
        fhs = apks.devShells.${system}.fhs;
      };
    };
}
