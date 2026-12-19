# The Linux VM in VMware Fusion on the Mac: virtual hardware, disks, shared folders.
# Apply changes from the Mac with:
#   linux-vm rebuild
{ config, ... }:
{
  imports = [ ../common.nix ];

  networking.hostName = "linux";

  #/ virtual hardware (VMware Fusion)
  virtualisation.vmware.guest.enable = true; # guest tools: shared folders, IP reporting
  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "usbhid"
    "sr_mod"
  ];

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

  # use public DNS directly: VMware's own DNS relay does not answer unless macOS has
  # granted Fusion "Local Network" access (it forwards to the home router)
  networking.networkmanager.insertNameservers = [
    "1.1.1.1"
    "9.9.9.9"
  ];

  # the NixOS release this VM was first installed with; leave it alone
  system.stateVersion = "26.05";
}
