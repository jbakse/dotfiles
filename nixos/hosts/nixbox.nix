# nixbox: the PC (NZXT N7 Z490, Intel i5-10600K, 32 GB, GeForce GTX 970, Samsung 970 EVO
# Plus 1 TB). Plan and status: ~/dotfiles/NixBoxPlan.md. The disks and kernel modules
# found at install are in nixbox-hardware.nix.
{ config, pkgs, ... }:
{
  imports = [
    ../common.nix
    ../gaming.nix
    ../streaming.nix
    ./nixbox-hardware.nix
  ];

  networking.hostName = "nixbox";
  # Quiet fan curve for the case fans (SYS_FAN1/2/4; one of them is the Kraken's radiator
  # fan), written to the board's fan chip (Nuvoton NCT6798, nct6775 driver), so the chip
  # runs it by itself. Following the processor temperature: slowest (just above where they
  # stall) up to 45 °C, then up to full speed at 85 °C. (The BIOS's Standard curve: 60% at
  # 30 °C, full at 70 °C; audible at idle.) The pump stays at full speed (inaudible).
  # Set at boot and again after every wake. To go back to the BIOS curve: delete this.
  boot.kernelModules = [ "nct6775" ];
  systemd.services.fan-curve = {
    description = "Quiet fan curve for the case fans";
    wantedBy = [ "multi-user.target" "suspend.target" ];
    after = [ "systemd-modules-load.service" "suspend.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      h=$(grep -l nct6798 /sys/class/hwmon/*/name | head -1 | xargs dirname)
      [ -n "$h" ] || exit 0
      # header: pwm number and slowest setting (0-255) that still spins
      for f in 4:75 5:60 7:60; do
        n=''${f%%:*}; low=''${f##*:}
        echo 7 > $h/pwm''${n}_temp_sel # PECI: the processor's own temperature
        set -- 45:$low 60:130 75:200 85:255 100:255
        i=1; for pt; do
          echo $(( ''${pt%%:*} * 1000 )) > $h/pwm''${n}_auto_point''${i}_temp
          echo ''${pt##*:} > $h/pwm''${n}_auto_point''${i}_pwm
          i=$((i + 1))
        done
        echo 5 > $h/pwm''${n}_enable # the chip's own curve (Smart Fan IV)
      done
    '';
  };

  # Processor power cap: 75 W sustained, 90 W in short bursts (the board allows 150 / 182).
  # The Kraken M22 cooler can't keep up past ~90 W: at full load the i5-10600K reached
  # ~100 °C (2026-12-21). Everyday use stays well under the cap; long all-core jobs run
  # ~10-15% slower and much cooler. To remove: delete this service.
  systemd.services.cpu-power-cap = {
    description = "Cap the processor at 75 W (90 W bursts)";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
    script = ''
      for r in /sys/class/powercap/intel-rapl:0 /sys/class/powercap/intel-rapl-mmio:0; do
        [ -d $r ] || continue
        echo 75000000 > $r/constraint_0_power_limit_uw
        echo 90000000 > $r/constraint_1_power_limit_uw
      done
    '';
  };
  # the boot partition (1 GB) holds only about four copies of the system: each is ~220 MB,
  # mostly the NVIDIA driver in the initrd. Offer the newest three at boot (older versions
  # stay on the main drive until garbage collection; they just aren't in the boot menu).
  boot.loader.systemd-boot.configurationLimit = 3;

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
    # sleep (`nixbox sleep` on the Mac): save the card's memory before suspending and put
    # it back after, so the screen and Sunshine come back instead of a black screen
    powerManagement.enable = true;
  };
  # The driver's CUDA part (nvidia_uvm, used by Sunshine's encoder) crashes when told to
  # prepare for sleep (seen 2026-12-20, driver 580). So before sleeping: stop Sunshine and
  # unload nvidia_uvm; after waking: load it and start Sunshine again.
  systemd.services.nvidia-uvm-sleep = {
    description = "Unload nvidia_uvm (and stop Sunshine) before sleep";
    wantedBy = [ "sleep.target" ];
    before = [ "sleep.target" "nvidia-suspend.service" ];
    path = [ pkgs.kmod pkgs.systemd ];
    serviceConfig.Type = "oneshot";
    script = ''
      systemctl --user -M jbakse@ stop sunshine || true
      modprobe -r nvidia_uvm || true
    '';
  };
  # After waking: only once NVIDIA's own resume step has finished. (Run at the same time
  # as it, on 2026-12-21, the driver hung and Sunshine never came back: reboot needed.)
  systemd.services.nvidia-uvm-wake = {
    description = "Reload nvidia_uvm and start Sunshine after waking";
    wantedBy = [ "suspend.target" ];
    after = [ "systemd-suspend.service" "nvidia-resume.service" ];
    path = [ pkgs.kmod pkgs.systemd pkgs.coreutils ];
    serviceConfig.Type = "oneshot";
    script = ''
      touch /run/nixbox-last-used # a fresh 5 minutes after waking (see idle-sleep)
      sleep 2
      modprobe nvidia_uvm || true
      systemctl --user -M jbakse@ start sunshine || true
    '';
  };

  # Sleep by itself after 5 minutes unused. In use means: a Moonlight stream (an NVENC
  # encoder session), a terminal over ssh (a pts login; the Mac's clipboard sync is ssh
  # without a terminal, so it doesn't count), a rebuild running, or the processor busy
  # (load average over 1.5: a long job, a download, a compile). The shared folder
  # doesn't count (the Mac keeps it mounted). Checked every minute; `nixbox start` wakes it.
  systemd.services.idle-sleep = {
    description = "Sleep after 5 minutes with no stream, ssh terminal or rebuild";
    path = [ pkgs.coreutils pkgs.procps pkgs.gawk pkgs.systemd config.hardware.nvidia.package.bin ];
    serviceConfig.Type = "oneshot";
    script = ''
      stamp=/run/nixbox-last-used
      streams=$(nvidia-smi --query-gpu=encoder.stats.sessionCount --format=csv,noheader 2>/dev/null || echo 0)
      if [ ! -e $stamp ] || [ "''${streams:-0}" -gt 0 ] || who | grep -q pts/ ||
         pgrep -f "nixos-rebuild|switch-to-configuration" >/dev/null ||
         awk '{ exit !($1 > 1.5) }' /proc/loadavg; then
        touch $stamp
      elif [ $(( $(date +%s) - $(stat -c %Y $stamp) )) -ge 300 ]; then
        echo "unused for 5 minutes: going to sleep"
        touch $stamp
        systemctl suspend
      fi
    '';
  };
  systemd.timers.idle-sleep = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnBootSec = "1min"; OnUnitActiveSec = "1min"; };
  };

  #/ headless: a virtual monitor on the card's HDMI port, so the GPU drives a display
  # (and Sunshine has a screen to stream) with no monitor attached. The kernel is told a
  # monitor is connected there, described by nixbox-virtual-display.edid: the HP Z27s's
  # EDID, renamed "nixbox virt", with HDMI 1.4 and HDMI Forum blocks added (up to 600 MHz):
  # without them the driver assumes an old 165 MHz HDMI link and drops every mode above
  # 1080p. Modes: 4K60, 1440p60 and the usual lower ones. An HDMI dummy plug was tried
  # first, but this card's HDMI port never detected it.
  hardware.display.edid.packages = [
    (pkgs.runCommand "nixbox-virtual-display-edid" { } ''
      mkdir -p $out/lib/firmware/edid
      cp ${./nixbox-virtual-display.edid} $out/lib/firmware/edid/nixbox-virtual.bin
    '')
  ];
  hardware.display.outputs."HDMI-A-1" = {
    edid = "nixbox-virtual.bin";
    mode = "e"; # connected, whether or not anything is plugged in
  };
  # the NVIDIA driver starts in the initrd (see above), so the EDID has to be there too
  boot.initrd.extraFirmwarePaths = [ "edid/nixbox-virtual.bin" ];

  # compressed swap in memory (32 GB of RAM, no swap partition)
  zramSwap.enable = true;

  # answers to nixbox.local on the home network (ssh, the shared folder)
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    publish = {
      enable = true;
      addresses = true;
      userServices = true;
    };
    # announce the shared folder, so the box shows up in Finder's sidebar
    extraServiceFiles.smb = ''
      <?xml version="1.0" standalone='no'?>
      <!DOCTYPE service-group SYSTEM "avahi-service.dtd">
      <service-group>
        <name replace-wildcards="yes">%h</name>
        <service><type>_smb._tcp</type><port>445</port></service>
      </service-group>
    '';
  };

  #/ shared folder: ~/shared, which the Mac mounts as smb://nixbox.local/nixbox_shared
  # (`nixbox start` or `nixbox mount` there). Signed in as jbakse with a Samba password,
  # set once with `nixbox smbpasswd` on the Mac. Home network only.
  systemd.tmpfiles.rules = [ "d /home/jbakse/shared 0755 jbakse users -" ];
  services.samba = {
    enable = true;
    openFirewall = true;
    settings = {
      global = {
        "server string" = "nixbox";
        "hosts allow" = "192.168.0. 127.0.0.1 localhost";
        "hosts deny" = "0.0.0.0/0";
        "map to guest" = "never";
        # Mac-friendly: Finder metadata and resource forks stored the way macOS expects
        "vfs objects" = "catia fruit streams_xattr";
        "fruit:metadata" = "stream";
        "fruit:model" = "MacSamba";
        "fruit:posix_rename" = "yes";
        "fruit:veto_appledouble" = "no";
        "fruit:wipe_intentionally_left_blank_rfork" = "yes";
        "fruit:delete_empty_adfiles" = "yes";
      };
      nixbox_shared = {
        path = "/home/jbakse/shared";
        "read only" = "no";
        "valid users" = "jbakse";
        "force user" = "jbakse";
        "create mask" = "0644";
        "directory mask" = "0755";
      };
    };
  };

  # Wake-on-LAN, for `nixbox start` on the Mac: needs the ethernet cable in (the box is
  # on Wi-Fi now) and wake-on-LAN switched on in the BIOS
  networking.interfaces.enp2s0.wakeOnLan.enable = true;

  # the NixOS release this machine was first installed with; leave it alone
  system.stateVersion = "26.05";
}
