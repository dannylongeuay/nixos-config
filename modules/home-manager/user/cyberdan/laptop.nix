{
  programs.fish = {
    shellAbbrs = {
      hms = "home-manager switch --flake .#cyberdan@laptop";
      nhs = "nh home switch --ask --configuration cyberdan@laptop .";
      nrs = "sudo nixos-rebuild switch --flake .#laptop";
      nos = "nh os switch --ask --hostname laptop .";
    };
  };

  hyprland_input_sensitivity = -0.6;
  hypridle_suspend_timeout = 900;
  hyprland_devices = [
    {
      name = "dll0945:00-04f3:311c-touchpad";
      sensitivity = 0.1;
    }
  ];
  imports = [
    ./common.nix
  ];
}
