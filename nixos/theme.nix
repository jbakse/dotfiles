# The look: Stylix applies one colour scheme, wallpaper, fonts and cursor to everything
# it knows (GTK and Qt apps, the console, Alacritty), and the rest is fed from the same
# colours here: Niri's focus ring and tabs (desktop.nix fills them into config.kdl) and
# Noctalia (a "Stylix" colour scheme, below).
#
# Two themes. The default is Catppuccin Mocha. "acid" (black and acid yellow, with cyan
# and hot pink) is a specialisation: a second, ready-built version of the system.
# Switch on the Mac with `nixbox theme acid` / `nixbox theme default`; a rebuild goes back
# to the default. To add a scheme: copy the acid block (any base16 file from
# pkgs.base16-schemes, share/themes/*.yaml, works as base16Scheme).
{ config, lib, pkgs, ... }:
let
  c = config.lib.stylix.colors.withHashtag;

  # acid: after a black-and-acid-yellow cyberpunk poster
  acid = {
    scheme = "Acid";
    author = "nixbox";
    base00 = "0b0b0b"; # background
    base01 = "161616";
    base02 = "2b2a14"; # selection
    base03 = "6b6640"; # comments, inactive borders
    base04 = "b3ad7a";
    base05 = "f2eecb"; # text
    base06 = "f7f4dc";
    base07 = "fcee0a";
    base08 = "ff4060"; # red
    base09 = "ff9a1f"; # orange
    base0A = "ffd400"; # yellow
    base0B = "6dff7a"; # green
    base0C = "00e5ff"; # cyan
    base0D = "fcee0a"; # accent: acid yellow
    base0E = "ff2bd6"; # hot pink
    base0F = "c9a227";
  };
  # an original wallpaper for it: black, with a yellow and a cyan slash
  acidWallpaper = pkgs.runCommand "acid-wallpaper.png" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
    magick -size 3840x2160 xc:'#0b0b0b' \
      -fill '#fcee0a' -draw "polygon 0,1500 3840,980 3840,1090 0,1610" \
      -fill '#00e5ff' -draw "polygon 0,1660 3840,1140 3840,1158 0,1678" \
      -fill '#fcee0a' -draw "rectangle 3420,1840 3700,1856" \
      $out
  '';

  # Noctalia's colour scheme, from whatever Stylix has (mapping after Stylix's own
  # Noctalia target, which needs Noctalia's Home Manager module). The default keeps
  # Noctalia's Catppuccin accents (mauve, peach); acid leads with its yellow.
  isAcid = config.environment.etc."theme-name".text == "acid";
  noctaliaColors = {
    mPrimary = if isAcid then c.base0D else c.base0E;
    mOnPrimary = c.base00;
    mSecondary = if isAcid then c.base0E else c.base09;
    mOnSecondary = c.base00;
    mTertiary = c.base0C;
    mOnTertiary = c.base00;
    mError = c.base08;
    mOnError = c.base00;
    mSurface = c.base00;
    mOnSurface = c.base05;
    mHover = c.base0C;
    mOnHover = c.base00;
    mSurfaceVariant = c.base02;
    mOnSurfaceVariant = c.base04;
    mOutline = c.base03;
    mShadow = c.base00;
  };
  noctaliaScheme = pkgs.writeText "Stylix.json" (builtins.toJSON {
    dark = noctaliaColors;
    light = noctaliaColors;
  });
in
{
  stylix = {
    enable = true;
    base16Scheme = "${pkgs.base16-schemes}/share/themes/catppuccin-mocha.yaml";
    image = pkgs.nixos-artwork.wallpapers.catppuccin-mocha.gnomeFilePath;
    polarity = "dark";

    fonts = rec {
      sansSerif = {
        package = pkgs.inter;
        name = "Inter";
      };
      serif = sansSerif;
      monospace = {
        package = pkgs.nerd-fonts.monaspace;
        name = "MonaspiceNe Nerd Font";
      };
      sizes = {
        applications = 11;
        desktop = 11;
        terminal = 12;
      };
    };

    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Classic";
      size = 24;
    };

    icons = {
      enable = true;
      package = pkgs.papirus-icon-theme;
      dark = "Papirus-Dark";
      light = "Papirus-Light";
    };

    opacity.terminal = 0.97;
  };

  specialisation.acid.configuration = {
    stylix.base16Scheme = lib.mkForce acid;
    stylix.image = lib.mkForce acidWallpaper;
    environment.etc."theme-name".text = lib.mkForce "acid";
  };
  environment.etc."theme-name".text = lib.mkDefault "default";

  # the wallpaper, at the fixed path Noctalia's settings point at
  environment.etc."wallpaper.png".source = config.stylix.image;

  # Noctalia's "Stylix" scheme (chosen in its settings.json: colorSchemes.predefinedScheme)
  systemd.tmpfiles.rules = [
    "d /home/jbakse/.config/noctalia/colorschemes 0755 jbakse users -"
    "d /home/jbakse/.config/noctalia/colorschemes/Stylix 0755 jbakse users -"
    "L+ /home/jbakse/.config/noctalia/colorschemes/Stylix/Stylix.json - - - - ${noctaliaScheme}"
  ];

  #/ Home Manager: per-user config, which is how Stylix reaches the apps
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "before-home-manager"; # moves aside files it would replace
    users.jbakse = {
      home.stateVersion = "26.05";
      # Alacritty's settings come from home/alacritty/alacritty.toml; Stylix adds colours,
      # font and opacity
      programs.alacritty = {
        enable = true;
        settings = builtins.fromTOML (builtins.readFile ./home/alacritty/alacritty.toml);
      };
    };
  };
}
