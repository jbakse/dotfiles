# Shared by every Linux machine (the VM and nixbox): boot loader, network, ssh, users.
# Each machine's hardware is in hosts/<name>.nix; the desktop is in desktop.nix and the
# dev tools and shell are in dev.nix.
{ pkgs, ... }:
let
  # the Mac's public ssh key (~/.ssh/id_rsa.pub)
  macKey = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCxJm7NZyJ0hSNi7ox0yBQ3HwRZ6kkRBnyWj3pDhmCbz+3DTsMzBNpX9MqcomNyrYbwV72O6lLaTdCVr5vUb2xVCbwSkyoE2+wMKKxJ3Hcxzet580S4DN+tt3swJS3/HOuBk4la1DEwc48agL7jKRwdbTbdi4lKer7HJ8DEmIo8zHaSFVnovuqIT3dVGzfGQKViNrqzF2ely3CIAisSnuABUr0gZE65y/Z35z0LJmx7beDsFaY3Ncwm8pBFRBdGREDKhoVfpM65jXvMjyYAQlAWz50UCEyi2hgdxyYr0D/b5qU3Fny7j/cB8RAWqZiNSUscN5J/tnZPR/tr5umr8Kj+SusYQnm59Wa+lRbwUv2h0sK4kbw+Dmk6p6S2LlM5FZTTIYaaDEAoh2Xhd1Ut3pMsMl87uMSSrmMayLPCX5yIakMIKveiM9FoivXkkjQp5OwBLmUWYluZJKApKNxRKAXWraOsivQSGkGTvwMaIcWb6IcQXYlRREWwzvsokiF5MKdrZG7pM0kJ1lKc4xTO5sxDaYQ970TV5hqlLsDrBM2DRAjWDz+e3VgFtma0Td5ObrLafzBZcZ6+ojgnuAkvhPbBBIyy6uHCfHL2trC5FG5Qo8XwhWTgzUwSa09boCMgcc8l0wA1TjC7wUBgZYBCP7Zat8ZbStjs1wTxGFPmT0zuYQ== jbakse@jbakse-mini.local";
in
{
  imports = [
    ./desktop.nix
    ./dev.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  #/ basics
  networking.networkmanager.enable = true;
  time.timeZone = "America/Chicago";
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  #/ ssh: how the Mac runs commands on the machine (linux-vm rebuild). Key only, no passwords.
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false;
    settings.KbdInteractiveAuthentication = false;
  };
  users.users.root.openssh.authorizedKeys.keys = [ macKey ];

  #/ user
  users.users.jbakse = {
    isNormalUser = true;
    uid = 1000;
    extraGroups = [
      "wheel" # may use sudo
      "networkmanager"
    ];
    openssh.authorizedKeys.keys = [ macKey ];
    initialPassword = "changeme"; # only asked for by sudo; change with: passwd
  };
}
