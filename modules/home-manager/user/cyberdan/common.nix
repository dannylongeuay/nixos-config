{ config, ... }:

{
  catppuccin = {
    cursors = {
      enable = true;
      accent = "dark";
      flavor = config.catppuccin.flavor;
    };
  };

  home.username = "cyberdan";
  home.homeDirectory = "/home/cyberdan";
  home.stateVersion = "23.11";
  home.pointerCursor.enable = true;

  # both machines run the proprietary NVIDIA driver (modules/nixos/nvidia)
  hyprland_nvidia = true;
  hyprland_startup_apps =
    [
      { command = "firefox"; rules.workspace = "1 silent"; }
      { command = "kitty"; rules.workspace = "2 silent"; }
    ];

  imports = [
    ../../common
    ../../gui
    ../../shell
    ../../tui
    ../../vc
  ];
}
