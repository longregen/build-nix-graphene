{
  description = "Custom GrapheneOS build with Firefox for Android";

  inputs = {
    robotnix.url = "github:nix-community/robotnix";
  };

  outputs = { self, robotnix }:
    let
      system = "x86_64-linux";
    in
    {
      # Define the custom GrapheneOS configuration
      robotnixConfigurations."customGrapheneOS" = robotnix.lib.robotnixSystem ./configuration.nix;

      # Convenience outputs for building specific artifacts
      packages.${system} = {
        # The bootable image
        img = self.robotnixConfigurations."customGrapheneOS".img;

        # Factory image for flashing
        factoryImg = self.robotnixConfigurations."customGrapheneOS".factoryImg;

        # OTA update package
        ota = self.robotnixConfigurations."customGrapheneOS".ota;

        # Default package
        default = self.packages.${system}.img;
      };
    };
}
