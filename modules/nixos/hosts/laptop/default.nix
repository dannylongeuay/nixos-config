{
  networking.hostName = "laptop";

  nix.gc.dates = "20:00";

  virtualisation.spiceUSBRedirection.enable = true;

  imports =
    [
      ./hardware-configuration.nix
      ../../common
      ../../gui
      ../../nvidia
      ../../sound
    ];
}
