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
