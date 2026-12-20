# Streaming the desktop to the Mac: Sunshine (server) here, Moonlight (client) on the Mac.
# Imported by nixbox only. Web UI for settings and pairing: https://nixbox.local:47990
# (login in ~/dotfiles/NIXBOX_PASSWORDS.md on the Mac). Plan: NixBoxPlan.md, Phase 2.
{ pkgs, ... }:
let
  # tile pictures for Moonlight (portrait, like game box art), in the desktop's colours
  tile =
    name: accent: title: subtitle:
    pkgs.runCommand "sunshine-${name}.png" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
      font=${pkgs.inter}/share/fonts/truetype/InterVariable.ttf
      magick -size 600x800 xc:'#1e1e2e' \
        -fill '#313244' -draw 'roundrectangle 90,190 510,460 24,24' \
        -fill '${accent}' -draw 'roundrectangle 110,210 490,440 12,12' \
        -fill '#313244' -draw 'rectangle 270,460 330,520' -draw 'roundrectangle 200,515 400,535 10,10' \
        -font "$font" -fill '#cdd6f4' -pointsize 64 -gravity north -annotate +0+580 '${title}' \
        -fill '#a6adc8' -pointsize 34 -annotate +0+675 '${subtitle}' \
        $out
    '';
  desktopTile = tile "desktop" "#89b4fa" "Desktop" "the Linux desktop";
in
{
  services.sunshine = {
    enable = true;
    autoStart = true; # starts with the Niri session
    capSysAdmin = true; # KMS capture: reads the screen straight from the GPU
    openFirewall = true; # 47984-47990 TCP, 47998-48000 UDP
    # built with CUDA so it can use the GTX 970's hardware encoder (NVENC); the default
    # build leaves CUDA out. Built from source on the box (no prebuilt copy).
    package = pkgs.sunshine.override { cudaSupport = true; };
    settings = {
      sunshine_name = "nixbox";
      encoder = "nvenc";
      # read the screen straight from the GPU. Left to choose, Sunshine tries the desktop
      # portal first, which Niri's portals can't serve for remote desktop, and it stalls.
      capture = "kms";
      # stream the virtual monitor (hosts/nixbox.nix), even when a real one is plugged in
      output_name = "HDMI-A-1";
      # the web UI is opened from the Mac as nixbox.local, not localhost
      csrf_allowed_origins = "https://nixbox.local:47990";
      # the encoder's fastest settings: P1 preset, no second pass. With these the GTX 970
      # streams 4K at a full 60 fps (~14 ms a frame in HEVC); with the defaults it managed
      # ~52 fps (~17.5 ms). Test notes: ~/dotfiles/nixbox-4k-test.html
      nvenc_preset = 1;
      nvenc_twopass = "disabled";
    };
    # the apps Moonlight offers. Defined here, so they can't be edited in the web UI.
    applications.apps = [
      {
        # the screen stays as it is; Sunshine scales to Moonlight's resolution. (A
        # "Matched" entry that switched the screen's mode and scale to the stream's was
        # tried and dropped: Steam and Noctalia drew clipped and stale after the switch,
        # and it only switched back when the app was quit, not on disconnect.)
        name = "Desktop";
        image-path = "${desktopTile}";
      }
      {
        # Steam's controller interface, full screen (Niri rule); closed when the stream ends
        name = "Steam Big Picture";
        image-path = "steam.png";
        detached = [ "setsid steam steam://open/bigpicture" ];
        prep-cmd = [
          {
            do = "";
            undo = "setsid steam steam://close/bigpicture";
          }
        ];
      }
    ];
  };
}
