{
  description = "NixOS for the Linux VM (VMware Fusion on the Mac) and nixbox (the PC)";

  # Pinned by flake.lock. Update with: nix flake update (then linux-vm rebuild)
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    # Home Manager: per-user config (Stylix themes apps through it)
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Stylix: one colour scheme, fonts and cursor for the whole desktop (theme.nix)
    stylix = {
      url = "github:nix-community/stylix/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, home-manager, stylix, ... }:
    let
      shared = [
        home-manager.nixosModules.home-manager
        stylix.nixosModules.stylix
      ];
    in
    {
      nixosConfigurations.linux = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = shared ++ [ ./hosts/vm.nix ];
      };
      nixosConfigurations.nixbox = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = shared ++ [ ./hosts/nixbox.nix ];
      };
    };
}
