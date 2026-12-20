# The look: Stylix applies one colour scheme, wallpaper, fonts and cursor to everything
# it knows (GTK and Qt apps, the console, Alacritty, ...). To try another scheme, change
# base16Scheme to another file from pkgs.base16-schemes (share/themes/*.yaml: e.g.
# gruvbox-dark-hard, tokyo-night-dark, nord, rose-pine) and rebuild.
# Not themed by Stylix: Niri (home/niri/config.kdl) and Noctalia (its own settings).
{ pkgs, ... }:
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
