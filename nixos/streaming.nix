# Streaming the desktop to the Mac: Sunshine (server) here, Moonlight (client) on the Mac.
# Imported by nixbox only. Web UI for settings and pairing: https://nixbox.local:47990
# (login in ~/dotfiles/NIXBOX_PASSWORDS.md on the Mac). Plan: NixBoxPlan.md, Phase 2.
{ pkgs, ... }:
let
  # For "Desktop (match)": switch the screen to the resolution and frame rate Moonlight
  # asked for (Sunshine passes them as SUNSHINE_CLIENT_*), keeping the layout the same by
  # scaling with it (4K at 1.5x and 1440p at 1x both lay out as 2560x1440), and put the
  # screen back when the stream ends. If the screen has no such mode, it stays as it is
  # and Sunshine scales the stream instead.
  streamMode = pkgs.writeShellScript "stream-mode" ''
    PATH=${pkgs.lib.makeBinPath [ pkgs.jq pkgs.niri pkgs.coreutils ]}
    saved=''${XDG_RUNTIME_DIR:-/tmp}/stream-mode.saved
    outputs=$(niri msg --json outputs) || exit 0
    out=$(jq -r 'to_entries | map(select(.value.current_mode != null)) | .[0].key' <<<"$outputs")
    [ -n "$out" ] && [ "$out" != null ] || exit 0
    case "$1" in
      start)
        read -r cw ch crate scale < <(jq -r --arg o "$out" '.[$o] as $x | $x.modes[$x.current_mode] as $m
          | "\($m.width) \($m.height) \($m.refresh_rate) \($x.logical.scale)"' <<<"$outputs")
        w=''${SUNSHINE_CLIENT_WIDTH:-$cw} h=''${SUNSHINE_CLIENT_HEIGHT:-$ch} fps=''${SUNSHINE_CLIENT_FPS:-60}
        # the mode of that size whose refresh rate is closest to the requested frame rate
        mode=$(jq -r --arg o "$out" --argjson w "$w" --argjson h "$h" --argjson f "$fps" '
          [.[$o].modes[] | select(.width == $w and .height == $h)]
          | sort_by((.refresh_rate - $f * 1000) | fabs) | .[0]
          | if . == null then "" else "\(.width)x\(.height)@\(.refresh_rate / 1000)" end' <<<"$outputs")
        [ -n "$mode" ] || exit 0
        echo "$cw $ch $crate $scale" > "$saved"
        newscale=$(jq -n --argjson s "$scale" --argjson cw "$cw" --argjson w "$w" '$s * $w / $cw')
        niri msg output "$out" mode "$mode"
        niri msg output "$out" scale "$newscale"
        ;;
      stop)
        [ -f "$saved" ] || exit 0
        read -r cw ch crate scale < "$saved"
        niri msg output "$out" mode "''${cw}x''${ch}@$(jq -n "$crate / 1000")"
        niri msg output "$out" scale "$scale"
        rm -f "$saved"
        ;;
    esac
  '';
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
      # the web UI is opened from the Mac as nixbox.local, not localhost
      csrf_allowed_origins = "https://nixbox.local:47990";
    };
    # the apps Moonlight offers. Defined here, so they can't be edited in the web UI.
    applications.apps = [
      {
        # the screen stays as it is; Sunshine scales to Moonlight's resolution
        name = "Desktop";
        image-path = "desktop.png";
      }
      {
        # the screen switches to Moonlight's resolution for the stream, then back
        name = "Desktop (match)";
        image-path = "desktop.png";
        prep-cmd = [
          {
            do = "${streamMode} start";
            undo = "${streamMode} stop";
          }
        ];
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
