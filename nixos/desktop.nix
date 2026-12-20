# The desktop: Niri (compositor) with Noctalia as the shell around it (bar, launcher,
# notifications, lock screen, control centre), in one colour scheme (Catppuccin Mocha).
# The app config files live in ./home and are linked into the home folder below, so
# edit them in the repo (on the Mac) and run `linux-vm rebuild`; edits made directly
# in ~/.config inside Linux are replaced on the next rebuild.
{ config, pkgs, ... }:
let
  # Niri's config with its colours taken from the theme (theme.nix): the Catppuccin
  # values written in config.kdl are swapped for the current scheme's
  c = config.lib.stylix.colors.withHashtag;
  niriConfig = pkgs.writeText "config.kdl" (
    builtins.replaceStrings
      [ "#89b4fa" "#cba6f7" "#45475a" "#11111b" ]
      [ c.base0D c.base0E c.base03 c.base00 ]
      (builtins.readFile ./home/niri/config.kdl)
  );
in
{
  imports = [ ./theme.nix ];

  programs.niri.enable = true;

  # no login screen: boot straight into Niri
  services.greetd = {
    enable = true;
    settings = rec {
      initial_session = {
        command = "niri-session";
        user = "jbakse";
      };
      default_session = initial_session;
    };
  };

  programs.firefox.enable = true;

  environment.systemPackages = with pkgs; [
    alacritty # terminal (Mod+T)
    noctalia-shell # bar, launcher (Mod+D), notifications, lock screen (Super+Alt+L), wallpaper
    xwayland-satellite # lets older X11-only apps run under Niri
    nautilus # file manager; also provides the file-open dialog other apps use
    glycin-loaders # image loading for newer GNOME apps, which show blank images without it;
                   # see pathsToLink below
    wl-clipboard # wl-copy / wl-paste, used by the Mac clipboard sync
    (callPackage ./pkgs/calculon.nix { }) # notepad calculator with units (Soulver's syntax)
    # theme pieces
    adw-gtk3
    papirus-icon-theme
    bibata-cursors
  ];

  # Electron apps (VS Code, Claude) draw natively on Wayland, so they are sharp at 2x
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  # apps find glycin's image loaders under share/glycin-loaders, which isn't linked by default
  environment.pathsToLink = [ "/share/glycin-loaders" ];

  #/ fonts
  fonts.packages = with pkgs; [
    inter # UI font
    nerd-fonts.monaspace # terminal font (the Monaspice family, as on the Mac)
  ];
  # (default fonts, GTK theme, icons and cursor: theme.nix)
  programs.dconf.enable = true;

  services.upower.enable = true; # Noctalia asks it about power and battery state

  #/ sound: PipeWire, also answering apps that speak the older ALSA and PulseAudio interfaces.
  # The VM's sound card plays through the Mac's default output and records from its default input.
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true; # lets audio threads get real-time priority (avoids crackle)

  #/ app config files, linked from ./home into the home folder
  systemd.tmpfiles.rules = [
    "d /home/jbakse/.config 0755 jbakse users -"
    "d /home/jbakse/.config/niri 0755 jbakse users -"
    "d /home/jbakse/.config/noctalia 0755 jbakse users -"
    "L+ /home/jbakse/.config/niri/config.kdl - - - - ${niriConfig}"
    "L+ /home/jbakse/.nethackrc - - - - ${./home/nethack/nethackrc}"
    # Noctalia rewrites its own settings (from its settings window), so this is only a
    # starting point, copied once if the file does not exist yet
    "C /home/jbakse/.config/noctalia/settings.json 0644 jbakse users - ${./home/noctalia/settings.json}"
  ];
}
