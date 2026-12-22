# NixBox

The PC runs NixOS with the same desktop as the Linux VM (Niri, Noctalia, the same shell
and dev tools), configured from `~/dotfiles/nixos`. It sits headless and is streamed to
the Mac, where F13 switches between it and the Mac. Text copied on either side pastes on
the other, and it shares a folder with the Mac.

Status (2026-12-21): everything below works. What's left is under **Open items**.
Keys: `KEYS.html`. Passwords: `NIXBOX_PASSWORDS.md` (untracked).

## How it's built

**Hardware.** NZXT N7 Z490, Intel i5-10600K (its UHD 630 graphics switched off in the
BIOS), 32 GB DDR4-3000 (XMP on), NVIDIA GTX 970 (4 GB, 2014), Samsung 970 EVO Plus 1 TB (NixOS; no
encryption, so it boots unattended), Realtek 2.5 Gb ethernet, Intel AX200 Wi-Fi and
Bluetooth, NZXT Kraken M22 cooler. On ethernet (192.168.0.125, 1 Gb/s), Wi-Fi as a backup.
The Mushkin 1 TB is wiped and unused: it may move to the Mac mini's hub. Parts, prices and
benchmarks against the Mac mini: `nixbox-build.html`.

**Config.** `nixos/flake.nix` has two machines: `linux` (the VM, aarch64) and `nixbox`
(x86_64). Shared: `common.nix` (users, ssh, keyd), `desktop.nix` (Niri, Noctalia, theme,
config files from `home/`), `dev.nix` (shell, tools, welcome message). nixbox only:
`hosts/nixbox.nix` (drivers, virtual monitor, Samba, Wake-on-LAN), `streaming.nix`,
`gaming.nix`. Packages not in nixpkgs: `pkgs/claude-desktop.nix`, `pkgs/calculon.nix`.

**From the Mac:** `nixbox start|sleep|stop|status|rebuild|run|ssh|reboot|clipboard|mount|smbpasswd`.
`rebuild` copies `nixos/` to the box and builds there (the Mac can't build x86 Linux),
then copies `~/.claude/skills` over. SwiftBar shows a nixbox row (in `bin/status`) with Sleep, Wake and Shut down.

**Graphics.** The GTX 970 needs NVIDIA's legacy 580 driver (`open = false`), loaded in
the initrd: loaded later, it took over the screen while Niri was starting and Niri drew
nothing.

**No monitor.** The kernel is told a monitor is on the card's HDMI port and given an EDID
(`hosts/nixbox-virtual-display.edid`: the HP's, with HDMI blocks added so the driver
allows 4K60 and 1440p60). Niri runs it at 4K, 1.5x (the layout of 1440p, but sharp) (`output "HDMI-A-1"` in
`home/niri/config.kdl`). A real monitor can be plugged in alongside.

**Streaming** (`streaming.nix`): Sunshine on the box, Moonlight on the Mac.
- Sunshine is built with CUDA (for NVENC), so it compiles on the box after nixpkgs
  updates (~15–30 min). It captures with KMS (Niri's portals can't serve remote desktop),
  streams `HDMI-A-1` by name, and allows the web UI from `https://nixbox.local:47990`.
- Moonlight's apps are defined in Nix: Desktop, and Steam Big Picture.
- Pairing: enter Moonlight's PIN in the web UI's PIN tab, once. A second attempt fails
  with 409 until `systemctl --user restart sunshine`.
- Moonlight settings: Windowed, capture system shortcuts Always, then the green button for
  its own full-screen Space. For first-person games, Ctrl+Opt+Shift+M switches Moonlight's
  mouse from desktop mode (positions) to game mode (movement); in desktop mode mouse look
  lags and jumps.
- 4K60 works with the encoder's fastest settings (P1, no second pass): 60 fps, ~14 ms
  encoding, ~25 ms stream latency in Moonlight's overlay. H.264 encodes faster but didn't
  lower the total; HEVC (Moonlight's Automatic) looks better per bit. Over ethernet (Portal, 4K
  HEVC): host 12.9 ms, network 5 ms, decode 5.4 ms, so streaming adds ~25–35 ms; input to
  screen ~60–85 ms in all, against ~30–50 ms on a monitor plugged into the box. Moonlight's
  resolution sets the stream's size (lower = faster); set the game to match. Nixbox's own
  screen stays 4K. The Mac's monitors are 60 Hz, so 120 fps doesn't help. Test notes:
  `nixbox-4k-test.html`.

**Switching** (`hammerspoon/init.lua`): F13 goes to the stream, or back to the last Mac
window you were in. It never sends Moonlight's capture keys: Moonlight keeps its capture
while another window has focus. After starting Moonlight, click in the stream once.

**Keys** (`common.nix`, keyd, same in the VM): Cmd = app commands, Ctrl = terminal and
moving between windows, Opt = words, Ctrl+Opt = Niri. Full chart: `KEYS.html`.

**Clipboard and folder.** `bin/linux-clipboard` syncs text over ssh (`wl-paste --watch` /
`wl-copy`) for both the VM and nixbox. Samba shares `~/shared` as `nixbox_shared` (home
network only, user jbakse), shown in Finder's sidebar; `nixbox mount` mounts it.

**Games** (`gaming.nix`): Steam with Proton, 32-bit graphics, gamescope. The GTX 970 means
older or light games. Kernel anti-cheat games won't run; check ProtonDB. Tested: Portal
(native Linux version) opens full screen and plays well; turn on its vsync against tearing.

**Sleep** (`hosts/nixbox.nix`): asleep it's silent and draws a few watts. `nixbox sleep`,
SwiftBar or 5 minutes unused (`idle-sleep`: no Moonlight stream, no ssh terminal, no rebuild,
processor not busy) put it to sleep; `nixbox start`, SwiftBar or Moonlight wake it (~40 s).
The NVIDIA driver needs handling: its CUDA part (`nvidia_uvm`) crashes when asked to
prepare for sleep, so `nvidia-uvm-sleep` stops Sunshine and unloads it first, and
`nvidia-uvm-wake` reloads it and starts Sunshine after waking, only once NVIDIA's own resume
has finished (run alongside it, the driver hung). Plus the driver's save-video-memory
setting. No Wake-on-LAN from fully off (the BIOS option is greyed out). `systemd-inhibit
--what=sleep` holds sleep off for a long job. The boot partition keeps the newest three
versions (48 had filled it).

**Cooling and fans.** The Kraken M22 underperforms: ~100 °C at ~95 W full load (a healthy
120 mm cooler: ~70 °C); not dust, maybe its pump or mount. So: the processor is capped at
75 W, 90 W in bursts (`cpu-power-cap`; sustained full load ~78–84 °C at ~4.2 GHz, ~10% off
all-core speed), and a quiet fan curve is written to the board's fan chip (NCT6798,
`fan-curve`): case fans ~600 RPM up to 45 °C, full by 85 °C, re-applied after waking. The
pump runs at full speed (inaudible). BIOS: fans follow the processor temperature (Temp
Source: Monitor CPU). The real fix, if wanted: a ~$40 tower air cooler.

**BIOS** (NZXT N7 Z490, P1.40; Delete at start-up, F6 for Advanced): XMP on, restore on
power loss on, Deep Sleep off. Checklist from the visit: `nixbox-bios-visit.html`. An
"F1 to continue" stop after the move (2026-12-20) hasn't come back.

## Decided, and tried and dropped

- Sunshine and Moonlight for streaming; NVIDIA driver; Samba shared from the box.
- Cmd (not Ctrl) for copy/paste on Linux: Mac habits, and Ctrl+C stays "stop".
  Copy/paste use Ctrl+Insert / Shift+Insert so terminals work too.
- *Dropped:* a "Matched" Moonlight app that switched the screen's mode to the stream's
  (Steam and Noctalia drew wrong afterwards). An HDMI dummy plug (the card never saw it).
  Ctrl+arrows to leave the stream through Hammerspoon (never worked under Moonlight's
  capture; F13 instead). F13 sending Moonlight's capture keys (they toggle, and got out of
  step). Stylix with Home Manager, and a Quickshell glitch overlay (too much machinery).
  Asking Niri for a switcher that stays open without holding Tab (keyd handles it).

## Open items

1. Steam through Proton: a Windows game (or Tomb Raider with Proton forced in its
   Properties > Compatibility), with its built-in benchmark, over Moonlight.
2. Latency at 1080p and 1440p: Moonlight and the game at the same resolution; compare the
   overlay with 4K's (above).
3. VM key tests, after keyd and Fusion's Cmd mappings went off (2026-12-20; Fusion's old
   prefs are in `preferences.before-keyd-2026-12-20`; the change isn't in git):
   Cmd+C/V/X/A in Alacritty and Firefox; Opt and Cmd arrows; the Ctrl+Opt window keys,
   overview and tabs; key repeat; Cmd+Tab, Cmd+Space and Ctrl+arrows still going to the
   Mac; Ctrl+Cmd releasing; Ctrl+Cmd+F as Fusion's full screen.
4. Lights (later): the Kraken M22's ring works with liquidctl (tested: recognized); the
   G.Skill Trident Z RGB memory is supported by OpenRGB (needs the i2c-dev module; not
   tried); the case/board lighting (NZXT USB 1e71:200a) is unknown to liquidctl, maybe
   OpenRGB. Simplest: a service that sets all off or one colour at boot and after waking.
