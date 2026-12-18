{
  description = "NixOS, nix-darwin and home-manager configuration for my machines";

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
      lib = nixpkgs.lib;

      mkPkgs =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [ claude-code.overlays.default ];
        };
      linuxPkgs = mkPkgs "x86_64-linux";
      darwinPkgs = mkPkgs "aarch64-darwin";

      # NixOS host from modules/nixos/hosts/<host>
      mkNixos =
        host:
        lib.nixosSystem {
          pkgs = linuxPkgs;
          modules = [
            ./modules/nixos/hosts/${host}
            catppuccin.nixosModules.catppuccin
          ];
        };

      # standalone home-manager profile from a single user module
      mkHome =
        pkgs: module:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            module
            catppuccin.homeModules.catppuccin
          ];
        };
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

      nixosConfigurations = lib.genAttrs [ "desktop" "laptop" ] mkNixos;

      homeConfigurations = {
        "cyberdan@desktop" = mkHome linuxPkgs ./modules/home-manager/user/cyberdan/desktop.nix;
        "cyberdan@laptop" = mkHome linuxPkgs ./modules/home-manager/user/cyberdan/laptop.nix;
        workUser = mkHome darwinPkgs ./modules/home-manager/user/daniel.longeuay/workLaptop.nix;
      };

      darwinConfigurations.workLaptop = nix-darwin.lib.darwinSystem {
        modules = [ ./modules/nix-darwin/hosts/workLaptop.nix ];
      };
    };
}
