# nixbox: the PC (NZXT N7 Z490, Intel i5-10600K, 32 GB, GeForce GTX 970, Samsung 970 EVO
# Plus 1 TB). Plan and status: ~/dotfiles/NixBoxPlan.md. The disks and kernel modules
# found at install are in nixbox-hardware.nix.
{ config, ... }:
{
  imports = [
    ../common.nix
    ../gaming.nix
    ../streaming.nix
    ./nixbox-hardware.nix
  ];

  networking.hostName = "nixbox";

  # firmware for the Intel Wi-Fi 6 AX200 card and its Bluetooth
  hardware.enableRedistributableFirmware = true;
  hardware.bluetooth.enable = true;

  #/ graphics: GTX 970 (Maxwell). Too old for NVIDIA's open kernel driver, and the 580
  # series is the last proprietary driver that supports it.
  services.xserver.videoDrivers = [ "nvidia" ]; # loads the driver (Wayland too)
  # load the driver at the very start of boot. Loaded later, it replaces the boot-time
  # framebuffer while Niri is starting, and Niri ends up running but drawing nothing.
  boot.initrd.kernelModules = [
    "nvidia"
    "nvidia_modeset"
    "nvidia_uvm"
    "nvidia_drm"
  ];
  hardware.graphics.enable = true;
  hardware.nvidia = {
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
    open = false;
    modesetting.enable = true; # needed by Wayland compositors such as Niri
    nvidiaSettings = false;
  };

  # compressed swap in memory (32 GB of RAM, no swap partition)
  zramSwap.enable = true;

  # answers to nixbox.local on the home network (ssh, and the shared folder later)
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    publish = {
      enable = true;
      addresses = true;
    };
  };

  # the NixOS release this machine was first installed with; leave it alone
  system.stateVersion = "26.05";
}
