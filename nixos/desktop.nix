# The desktop: Niri (compositor), Waybar (bar), Fuzzel (launcher), Mako (notifications),
# and one colour scheme (Catppuccin Mocha) across all of them.
# The app config files live in ./home and are linked into the home folder below, so
# edit them in the repo (on the Mac) and run `linux-vm rebuild`; edits made directly
# in ~/.config inside Linux are replaced on the next rebuild.
{ pkgs, ... }:
{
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
    fuzzel # launcher (Mod+D)
    waybar
    mako
    swaylock # lock screen (Super+Alt+L)
    swaybg # draws the wallpaper
    xwayland-satellite # lets older X11-only apps run under Niri
    nautilus # file manager; also provides the file-open dialog other apps use
    wl-clipboard # wl-copy / wl-paste, used by the Mac clipboard sync
    # theme pieces
    adw-gtk3
    papirus-icon-theme
    bibata-cursors
  ];

  # Electron apps (VS Code, Claude) draw natively on Wayland, so they are sharp at 2x
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  #/ fonts
  fonts.packages = with pkgs; [
    inter # UI font
    nerd-fonts.monaspace # terminal font (the Monaspice family, as on the Mac)
    font-awesome # icons used by Waybar's default config
  ];
  fonts.fontconfig.defaultFonts = {
    sansSerif = [ "Inter" ];
    monospace = [ "MonaspiceNe Nerd Font" ];
  };

  #/ dark theme, icons, cursor and fonts for GTK apps
  programs.dconf.enable = true;
  programs.dconf.profiles.user.databases = [
    {
      settings."org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        gtk-theme = "adw-gtk3-dark";
        icon-theme = "Papirus-Dark";
        cursor-theme = "Bibata-Modern-Classic";
        font-name = "Inter 11";
        monospace-font-name = "MonaspiceNe Nerd Font 11";
      };
    }
  ];

  #/ wallpaper, at a fixed path so Niri's config can point at it
  environment.etc."wallpaper.png".source = pkgs.nixos-artwork.wallpapers.catppuccin-mocha.gnomeFilePath;

  #/ app config files, linked from ./home into the home folder
  systemd.tmpfiles.rules = [
    "d /home/jbakse/.config 0755 jbakse users -"
    "d /home/jbakse/.config/niri 0755 jbakse users -"
    "d /home/jbakse/.config/alacritty 0755 jbakse users -"
    "d /home/jbakse/.config/fuzzel 0755 jbakse users -"
    "d /home/jbakse/.config/mako 0755 jbakse users -"
    "L+ /home/jbakse/.config/niri/config.kdl - - - - ${./home/niri/config.kdl}"
    "L+ /home/jbakse/.config/alacritty/alacritty.toml - - - - ${./home/alacritty/alacritty.toml}"
    "L+ /home/jbakse/.config/fuzzel/fuzzel.ini - - - - ${./home/fuzzel/fuzzel.ini}"
    "L+ /home/jbakse/.config/mako/config - - - - ${./home/mako/config}"
  ];
}
