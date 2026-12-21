# NixBox

The PC runs NixOS with the same desktop as the Linux VM (Niri, Noctalia, the same shell
and dev tools), configured from `~/dotfiles/nixos`. It sits headless and is streamed to
the Mac, where F13 switches between it and the Mac. Text copied on either side pastes on
the other, and it shares a folder with the Mac.

Status (2026-12-20): everything below works. What's left is under **Open items**.
Keys: `KEYS.html`. Passwords: `NIXBOX_PASSWORDS.md` (untracked).

## How it's built

**Hardware.** NZXT N7 Z490, Intel i5-10600K (its UHD 630 graphics switched off in the
BIOS), 32 GB, NVIDIA GTX 970 (4 GB, 2014), Samsung 970 EVO Plus 1 TB (NixOS; no
encryption, so it boots unattended), Realtek 2.5 Gb ethernet, Intel AX200 Wi-Fi and
Bluetooth. The Mushkin 1 TB was wiped, for a Mac enclosure. On Wi-Fi for now.

**Config.** `nixos/flake.nix` has two machines: `linux` (the VM, aarch64) and `nixbox`
(x86_64). Shared: `common.nix` (users, ssh, keyd), `desktop.nix` (Niri, Noctalia, theme,
config files from `home/`), `dev.nix` (shell, tools, welcome message). nixbox only:
`hosts/nixbox.nix` (drivers, virtual monitor, Samba, Wake-on-LAN), `streaming.nix`,
`gaming.nix`. Packages not in nixpkgs: `pkgs/claude-desktop.nix`, `pkgs/calculon.nix`.

**From the Mac:** `nixbox start|stop|status|rebuild|run|ssh|reboot|clipboard|mount|smbpasswd`.
`rebuild` copies `nixos/` to the box and builds there (the Mac can't build x86 Linux),
then copies `~/.claude/skills` over. SwiftBar shows a nixbox row (in `bin/status`).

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
  its own full-screen Space.
- 4K60 works with the encoder's fastest settings (P1, no second pass): 60 fps, ~14 ms
  encoding, ~25 ms stream latency in Moonlight's overlay. H.264 encodes faster but didn't
  lower the total; HEVC (Moonlight's Automatic) looks better per bit. For games, set
  Moonlight to 1440p (~8 ms encoding) and run the game at 1440p. Test notes:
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
older or light games, at 1440p. Kernel anti-cheat games won't run; check ProtonDB.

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

1. BIOS visit, done 2026-12-21 (XMP on: memory at 3000; Deep Sleep was already off; "PCIE
   Devices Power On" is greyed out, so no Wake-on-LAN from fully off, but sleep covers it;
   restore on power loss on; no F1 prompt this time). Earlier notes:
   - After the move (2026-12-20) it stopped at a BIOS message ("... press F1 to continue")
     and only booted after F1. If it comes back, note the exact message and fix the cause,
     or turn off the BIOS's wait-for-F1-on-error option. Until then it can't start unattended.
     (BIOS settings weren't reset: the Intel graphics are still off.)
   - Wake-on-LAN: switch it on (often "Power On By PCI-E"), with "ErP" off. Linux's side is
     ready (enp2s0, Wake-on: g). Then try `nixbox stop` and `nixbox start`.
   - Memory: turn on XMP. The G.Skill DDR4-3000 kit runs at 2133 without it.
   - Fans: quieter curves (a "Silent" profile or a lower curve). At idle the processor sits
     at ~31 °C and the graphics card's fans are off, so the case fans can slow right down.
     Linux can't control them (NZXT's fan chip has no Linux driver), so the BIOS is the place.
   - Ethernet is connected (1 Gb/s, 192.168.0.125; Wi-Fi stays up as a backup). Re-check
     the stream on the cable: in the 4K test, on Wi-Fi, network delay was 4–11 ms with
     occasional stutters and audio crackle. The Mac on ethernet too would be better.
2. Cooling (2026-12-21): the Kraken M22 can't keep up: at ~95 W full load the processor hit
   ~100 °C (a healthy 120 mm cooler: ~70 °C). Not dust; maybe a low or air-bound pump or an
   uneven mount. BIOS: SYS_FAN1/2/4 (one is the radiator fan) now follow the CPU temperature
   (Temp Source: Monitor CPU), Standard; AIO_PUMP Standard. Linux caps the processor at
   75 W (90 W bursts; `cpu-power-cap` in hosts/nixbox.nix): sustained full load ~78-84 °C at
   ~4.2 GHz. Linux also sets a quiet fan curve on the board's fan chip (NCT6798, `fan-curve`):
   case fans ~600 RPM up to 45 °C, full by 85 °C; SYS_FAN4 is likely the radiator fan (it
   reaches ~2000 RPM under load). The pump runs at full speed (inaudible). The real fix, if wanted: a ~$40 tower air cooler.
3. Sleep: `nixbox sleep` / `nixbox start` work (2026-12-21): asleep it's silent and draws a
   few watts; Wake-on-LAN brings it back in ~40 s with Sunshine running. Two fixes were
   needed: the NVIDIA driver's CUDA part (`nvidia_uvm`) crashes when asked to prepare for
   sleep, so a service stops Sunshine and unloads it first (`nvidia-uvm-sleep` in
   hosts/nixbox.nix); and the driver's save-video-memory setting. A Moonlight stream after
   a wake works. It also sleeps by itself after 5 minutes with no stream (NVENC session),
   no ssh terminal and no rebuild (`idle-sleep` timer); SwiftBar has Sleep / Wake. Tested. Also: the boot partition had filled (48 versions x ~220 MB; now the
   newest three), and a firmware setting had pinned an old version as the boot default
   (cleared with `bootctl set-default ""`).
4. VM key tests, after keyd and Fusion's Cmd mappings went off (2026-12-20; Fusion's old
   prefs are in `preferences.before-keyd-2026-12-20`; the change isn't in git):
   Cmd+C/V/X/A in Alacritty and Firefox; Opt and Cmd arrows; the Ctrl+Opt window keys,
   overview and tabs; key repeat; Cmd+Tab, Cmd+Space and Ctrl+arrows still going to the
   Mac; Ctrl+Cmd releasing; Ctrl+Cmd+F as Fusion's full screen.
5. Steam: install a game, run it through Proton, play it over Moonlight.
