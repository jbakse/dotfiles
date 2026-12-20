# Shared by every Linux machine (the VM and nixbox): boot loader, network, ssh, users.
# Each machine's hardware is in hosts/<name>.nix; the desktop is in desktop.nix and the
# dev tools and shell are in dev.nix.
{ pkgs, ... }:
let
  # the Mac's public ssh key (~/.ssh/id_rsa.pub)
  macKey = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCxJm7NZyJ0hSNi7ox0yBQ3HwRZ6kkRBnyWj3pDhmCbz+3DTsMzBNpX9MqcomNyrYbwV72O6lLaTdCVr5vUb2xVCbwSkyoE2+wMKKxJ3Hcxzet580S4DN+tt3swJS3/HOuBk4la1DEwc48agL7jKRwdbTbdi4lKer7HJ8DEmIo8zHaSFVnovuqIT3dVGzfGQKViNrqzF2ely3CIAisSnuABUr0gZE65y/Z35z0LJmx7beDsFaY3Ncwm8pBFRBdGREDKhoVfpM65jXvMjyYAQlAWz50UCEyi2hgdxyYr0D/b5qU3Fny7j/cB8RAWqZiNSUscN5J/tnZPR/tr5umr8Kj+SusYQnm59Wa+lRbwUv2h0sK4kbw+Dmk6p6S2LlM5FZTTIYaaDEAoh2Xhd1Ut3pMsMl87uMSSrmMayLPCX5yIakMIKveiM9FoivXkkjQp5OwBLmUWYluZJKApKNxRKAXWraOsivQSGkGTvwMaIcWb6IcQXYlRREWwzvsokiF5MKdrZG7pM0kJ1lKc4xTO5sxDaYQ970TV5hqlLsDrBM2DRAjWDz+e3VgFtma0Td5ObrLafzBZcZ6+ojgnuAkvhPbBBIyy6uHCfHL2trC5FG5Qo8XwhWTgzUwSa09boCMgcc8l0wA1TjC7wUBgZYBCP7Zat8ZbStjs1wTxGFPmT0zuYQ== jbakse@jbakse-mini.local";
  # the keys Niri binds with Mod (see home/niri/config.kdl), for the Ctrl+Opt layer below
  niriKeys =
    (pkgs.lib.stringToCharacters "abcdefghijklmnopqrstuvwxyz0123456789")
    ++ [
      "left"
      "right"
      "up"
      "down"
      "home"
      "end"
      "pageup"
      "pagedown"
      "minus"
      "equal"
      "comma"
      "dot"
      "leftbrace"
      "rightbrace"
      "slash"
      "esc"
      "backspace"
      "tab"
      "space"
    ];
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

  #/ keys: a Mac-like scheme, the same on every machine and with any keyboard (Moonlight
  # from the Mac, the VM, or a PC keyboard, whose Windows key is Cmd). keyd remaps keys
  # below the desktop, so it applies to every app.
  #   Cmd       app commands (acts as Ctrl: Cmd+Z/S/A/F/T/W/N/L/R/Q...), plus:
  #             Cmd+C/V/X copy/paste/cut (as Ctrl+Insert / Shift+Insert / Shift+Delete,
  #             which also work in terminals, so Ctrl+C still interrupts there),
  #             Cmd+arrows line start/end and top/bottom, Cmd+Backspace delete to line
  #             start, Cmd+Space launcher, Cmd+Tab recent windows
  #   Ctrl      Ctrl (terminal interrupt and readline keys, as in the Mac's Terminal)
  #   Opt       Opt+arrows word left/right, Opt+Backspace/Delete delete a word
  #   Ctrl+Opt  Niri (window management): keyd turns the chord into Super, Niri's Mod
  # Ctrl+arrows are left alone: on the Mac they switch Spaces.
  services.keyd = {
    enable = true;
    keyboards.default = {
      # "*" is every keyboard. Mice must be listed (experimental in keyd) so a held Ctrl+Opt
      # applies to clicks too: Sunshine's virtual mice (the Moonlight stream) and the
      # Logitech mouse. If a pointer misbehaves, drop its line.
      ids = [
        "*"
        "m:1209:0003"
        "m:046d:c01b"
      ];
      settings = {
        # Cmd switches to the "command" layer, which acts as Ctrl except for the keys listed.
        # (Redefining keyd's built-in meta layer as meta:C leaves plain Cmd+letter as Super.)
        # (Nix writes these sections alphabetically, and keyd needs a layer defined before any
        # combined layer that uses it: hence "command", "shift+command", "control+command".)
        main = {
          leftmeta = "layer(command)";
          rightmeta = "layer(command)";
        };
        "command:C" = {
          c = "C-insert";
          v = "S-insert";
          x = "S-delete";
          left = "home";
          right = "end";
          up = "C-home";
          down = "C-end";
          backspace = "macro(S-home backspace)";
          space = "M-d";
          # Cmd+Tab: Niri's window switcher (Alt+Tab). Niri keeps it open while Alt is held,
          # so the switcher layer holds Alt for as long as Cmd is: tap Tab to step, let go of
          # Cmd to pick, as on the Mac.
          tab = "swapm(switcher, A-tab)";
          grave = "swapm(switcher, A-grave)"; # Cmd+`: the same, but only this app's windows
        };
        "switcher:A" = {
          tab = "A-tab";
          grave = "A-grave";
        };
        # Ctrl+arrows: the Mac moves between Spaces with these. Here Left/Right move
        # between windows (Niri's Mod+arrows) and Up/Down through a column's tabs (or
        # stacked windows), then on to the next workspace (Mod+Up/Down); with Shift, the
        # window goes along (control+shift below). Apps don't lose word jumps:
        # Opt+arrows reach them as Ctrl+arrows from the alt layer, which these don't affect.
        control = {
          left = "M-left";
          right = "M-right";
          up = "M-up";
          down = "M-down";
          # Ctrl+[ / ]: pull the window into the column beside it (as a tab), or push it
          # back out, like Ctrl+Opt+[ / ] (Niri's Mod+[ / ]). Cmd+[ / ] are unaffected.
          # Lost: Ctrl+[ as Escape in terminals.
          leftbrace = "M-leftbrace";
          rightbrace = "M-rightbrace";
        };
        # Ctrl+Shift+arrows move the window: Up/Down within its column, then on into the
        # workspace above or below (Niri's Mod+Shift+Up/Down); Left/Right move the column.
        "control+shift" = {
          left = "M-S-left";
          right = "M-S-right";
          up = "M-S-up";
          down = "M-S-down";
        };
        # Cmd+Shift+3/4/5: screenshots (whole screen / pick an area / the focused window)
        "shift+command" = {
          "3" = "C-sysrq";
          "4" = "sysrq";
          "5" = "S-sysrq"; # Niri binds Shift+Print for this (keyd mangles Alt+Print here)
        };
        # Ctrl+Cmd+F: full screen
        "control+command" = {
          f = "M-S-f";
        };
        alt = {
          left = "C-left";
          right = "C-right";
          backspace = "C-backspace";
          delete = "C-delete";
        };
        # Ctrl+Opt+key -> Super+key (Shift passes through). keyd can't give a combined
        # layer a modifier, so every key Niri uses is listed.
        "control+alt" = builtins.listToAttrs (
          map (k: {
            name = k;
            value = "M-${k}";
          }) niriKeys
          # Ctrl+Opt+drag: Niri's Mod+drag (left button moves a window, right resizes)
          ++ [
            {
              name = "leftmouse";
              value = "M-leftmouse";
            }
            {
              name = "rightmouse";
              value = "M-rightmouse";
            }
          ]
        )
        # Ctrl+Opt+Up: the overview, like Mission Control (Ctrl+Up on the Mac);
        # Ctrl+Opt+Down: show the column's windows as tabs, or not (Niri's Mod+W)
        // { up = "M-o"; down = "M-w"; };
      };
    };
  };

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
