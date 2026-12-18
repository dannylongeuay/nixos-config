{
  networking.hostName = "desktop";

  hardware.logitech.wireless.enable = true;
  programs.solaar.enable = true;

  nix.gc.dates = "03:00";

  imports =
    [
      ./hardware-configuration.nix
      ../../common
      ../../gui
      ../../nvidia
      ../../sound
    ];
}
