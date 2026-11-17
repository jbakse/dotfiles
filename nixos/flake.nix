{
  description = "NixOS VM (VMware Fusion on the Mac) for trying out Linux and Niri";

  # Pinned by flake.lock. Update with: nix flake update (then linux-vm rebuild)
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    { nixpkgs, ... }:
    {
      nixosConfigurations.linux = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = [ ./configuration.nix ];
      };
    };
}
