# The Linux VM's system: virtual hardware, disks, network, users.
# The desktop is in desktop.nix and the dev tools and shell are in dev.nix.
# Apply changes from the Mac with:
#   linux-vm rebuild
{ config, pkgs, ... }:
let
  # the Mac's public ssh key (~/.ssh/id_rsa.pub)
  macKey = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCxJm7NZyJ0hSNi7ox0yBQ3HwRZ6kkRBnyWj3pDhmCbz+3DTsMzBNpX9MqcomNyrYbwV72O6lLaTdCVr5vUb2xVCbwSkyoE2+wMKKxJ3Hcxzet580S4DN+tt3swJS3/HOuBk4la1DEwc48agL7jKRwdbTbdi4lKer7HJ8DEmIo8zHaSFVnovuqIT3dVGzfGQKViNrqzF2ely3CIAisSnuABUr0gZE65y/Z35z0LJmx7beDsFaY3Ncwm8pBFRBdGREDKhoVfpM65jXvMjyYAQlAWz50UCEyi2hgdxyYr0D/b5qU3Fny7j/cB8RAWqZiNSUscN5J/tnZPR/tr5umr8Kj+SusYQnm59Wa+lRbwUv2h0sK4kbw+Dmk6p6S2LlM5FZTTIYaaDEAoh2Xhd1Ut3pMsMl87uMSSrmMayLPCX5yIakMIKveiM9FoivXkkjQp5OwBLmUWYluZJKApKNxRKAXWraOsivQSGkGTvwMaIcWb6IcQXYlRREWwzvsokiF5MKdrZG7pM0kJ1lKc4xTO5sxDaYQ970TV5hqlLsDrBM2DRAjWDz+e3VgFtma0Td5ObrLafzBZcZ6+ojgnuAkvhPbBBIyy6uHCfHL2trC5FG5Qo8XwhWTgzUwSa09boCMgcc8l0wA1TjC7wUBgZYBCP7Zat8ZbStjs1wTxGFPmT0zuYQ== jbakse@jbakse-mini.local";
in
{
  imports = [
    ./desktop.nix
    ./dev.nix
  ];

  #/ virtual hardware (VMware Fusion)
  virtualisation.vmware.guest.enable = true; # guest tools: shared folders, IP reporting
  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "usbhid"
    "sr_mod"
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # disks are found by the labels that install.sh gives them
  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/ESP";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  #/ shared folder: ~/linux-shared on the Mac appears as /mnt/shared (and ~/shared)
  fileSystems."/mnt/shared" = {
    device = ".host:/linux-shared";
    fsType = "fuse./run/current-system/sw/bin/vmhgfs-fuse";
    options = [
      "uid=1000"
      "gid=100"
      "umask=22"
      "allow_other"
      "auto_unmount"
      "defaults"
      "nofail"
    ];
  };
  # every folder shared in Fusion (Virtual Machine > Settings > Sharing) appears as
  # /mnt/hgfs/<name>, without a rebuild
  fileSystems."/mnt/hgfs" = {
    device = ".host:/";
    inherit (config.fileSystems."/mnt/shared") fsType options;
  };

  systemd.tmpfiles.rules = [
    "L+ /home/jbakse/shared - - - - /mnt/shared"
    # Claude skills, live from the Mac's ~/.claude/skills (Fusion share "claude-skills")
    "d /home/jbakse/.claude 0755 jbakse users -"
    "L+ /home/jbakse/.claude/skills - - - - /mnt/hgfs/claude-skills"
  ];

  # never sleep: a suspended VM does not wake up again
  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
  };

  #/ basics
  networking.hostName = "linux";
  networking.networkmanager.enable = true;
  # use public DNS directly: VMware's own DNS relay does not answer unless macOS has
  # granted Fusion "Local Network" access (it forwards to the home router)
  networking.networkmanager.insertNameservers = [
    "1.1.1.1"
    "9.9.9.9"
  ];
  time.timeZone = "America/Chicago";
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  #/ ssh: how the Mac runs commands in the VM (linux-vm rebuild). Key only, no passwords.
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

  # the NixOS release this VM was first installed with; leave it alone
  system.stateVersion = "26.05";
}
