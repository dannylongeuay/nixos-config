{ pkgs, ... }:

{
  users.defaultUserShell = pkgs.zsh;

  users.users.cyberdan = {
    isNormalUser = true;
    description = "Daniel Longeuay";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };
}
