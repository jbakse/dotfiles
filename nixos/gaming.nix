# Games: Steam with Proton (Valve's Windows compatibility layer, built into Steam), and
# gamescope. Imported by nixbox only, not the VM. Check games on protondb.com first;
# ones with kernel-level anti-cheat won't run.
{ ... }:
{
  programs.steam = {
    enable = true; # Steam (an X11 app, runs under Niri through xwayland-satellite)
    gamescopeSession.enable = false;
  };
  hardware.graphics.enable32Bit = true; # most games and Proton itself are 32-bit in part

  # gamescope: a small compositor for one game, for resolution and frame pacing. In a
  # game's Steam launch options: gamescope -W 3840 -H 2160 -f -- %command%
  programs.gamescope = {
    enable = true;
    capSysNice = true; # lets it raise its own priority
  };
}
