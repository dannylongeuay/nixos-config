{
  description = "Home Manager configuration of cyberdan";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    catppuccin.url = "github:catppuccin/nix";
    claude-code.url = "github:sadjow/claude-code-nix";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nix-darwin,
      catppuccin,
      claude-code,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        system = system;
        config.allowUnfree = true;
        overlays = [ claude-code.overlays.default ];
      };
      lib = nixpkgs.lib;
    in
    {
      formatter = {
        x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;
        aarch64-darwin = nixpkgs.legacyPackages.aarch64-darwin.nixfmt-tree;
      };

      # `nix flake check` builds every configuration for the current system
      checks = {
        x86_64-linux = {
          desktop = self.nixosConfigurations.desktop.config.system.build.toplevel;
          laptop = self.nixosConfigurations.laptop.config.system.build.toplevel;
          "home-cyberdan@desktop" = self.homeConfigurations."cyberdan@desktop".activationPackage;
          "home-cyberdan@laptop" = self.homeConfigurations."cyberdan@laptop".activationPackage;
        };
        aarch64-darwin = {
          workLaptop = self.darwinConfigurations.workLaptop.system;
          home-workUser = self.homeConfigurations.workUser.activationPackage;
        };
      };

      nixosConfigurations.desktop = lib.nixosSystem {
        inherit system;
        inherit pkgs;
        modules = [
          ./modules/nixos/hosts/desktop
          catppuccin.nixosModules.catppuccin
        ];
      };
      homeConfigurations."cyberdan@desktop" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [
          ./modules/home-manager/user/cyberdan/desktop.nix
          catppuccin.homeModules.catppuccin
          {
            home.packages = [ pkgs.claude-code ];
          }
        ];
      };

      nixosConfigurations.laptop = lib.nixosSystem {
        inherit system;
        inherit pkgs;
        modules = [
          ./modules/nixos/hosts/laptop
          catppuccin.nixosModules.catppuccin
        ];
      };
      homeConfigurations."cyberdan@laptop" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [
          ./modules/home-manager/user/cyberdan/laptop.nix
          catppuccin.homeModules.catppuccin
          {
            home.packages = [ pkgs.claude-code ];
          }
        ];
      };

      darwinConfigurations.workLaptop = nix-darwin.lib.darwinSystem {
        modules = [ ./modules/nix-darwin/hosts/workLaptop.nix ];
      };
      homeConfigurations.workUser = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = "aarch64-darwin";
          config.allowUnfree = true;
        };
        modules = [
          ./modules/home-manager/user/daniel.longeuay/workLaptop.nix
          catppuccin.homeModules.catppuccin
        ];
      };
    };
}
