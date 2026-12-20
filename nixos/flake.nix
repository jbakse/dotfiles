{
  description = "NixOS for the Linux VM (VMware Fusion on the Mac) and nixbox (the PC)";

  # Pinned by flake.lock. Update with: nix flake update (then linux-vm rebuild)
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    { nixpkgs, ... }:
    {
      nixosConfigurations.linux = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = [ ./hosts/vm.nix ];
      };
      nixosConfigurations.nixbox = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [ ./hosts/nixbox.nix ];
      };
    };
}
