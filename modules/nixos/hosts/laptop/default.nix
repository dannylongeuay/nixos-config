{ pkgs, ... }:

{
  networking.hostName = "laptop";

  # PRIME offload (see hardware-configuration.nix): the Intel GPU drives the
  # display and the NVIDIA GPU powers off when nothing is using it.
  hardware.nvidia.powerManagement = {
    enable = true;
    finegrained = true;
  };

  # Run Steam, and every game it launches, on the NVIDIA GPU. The GPU stays
  # awake while Steam is open, so quit Steam fully on battery.
  programs.steam.package = pkgs.steam.override {
    extraEnv = {
      __NV_PRIME_RENDER_OFFLOAD = "1";
      __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
      __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      __VK_LAYER_NV_optimus = "NVIDIA_only";
    };
  };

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
