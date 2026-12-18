{
  programs.fish = {
    shellAbbrs = {
      hms = "home-manager switch --flake .#cyberdan@desktop";
      nhs = "nh home switch --ask --configuration cyberdan@desktop .";
      nrs = "sudo nixos-rebuild switch --flake .#desktop";
      nos = "nh os switch --ask --hostname desktop .";
    };
  };

  waybar_font_size = "16";
  # the NVIDIA GPU drives the display; the laptop uses PRIME offload instead
  hyprland_nvidia = true;

  imports =
    [
      ./common.nix
    ];
}
