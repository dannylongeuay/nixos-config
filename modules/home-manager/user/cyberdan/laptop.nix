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
  hyprland_startup_apps =
    [
      { command = "firefox"; rules.workspace = "1 silent"; }
      { command = "kitty"; rules.workspace = "2 silent"; }
    ];
  imports =
    [
      ./common.nix
    ];
}
