// Glitch overlay: a short cyberpunk glitch burst over the screen whenever the focused
// window or workspace changes in Niri (window open/close have their own glitch shaders in
// niri/config.kdl). Niri doesn't say where a tiled window is on screen, so the burst
// covers the whole screen: torn cyan / magenta / white bars that jitter for ~0.2 s.
// The overlay only exists during a burst and never takes clicks or keys.
// Started by Niri (spawn-at-startup "quickshell" "-c" "glitch"); linked to
// ~/.config/quickshell/glitch/shell.qml by desktop.nix.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    // tuning
    readonly property int frames: 6          // burst length, in 33 ms frames
    readonly property int quietMs: 350       // no burst this soon after a window opens/closes
    readonly property var palette: ["#00e5ff", "#ff2bd6", "#ffffff", "#7a00ff"]

    property int left: 0                     // frames left in the current burst
    property var bars: []
    property double openedOrClosedAt: 0
    property var known: ({})                 // window ids already seen
    property var lastFocus: null
    property bool started: false             // skip the events Niri sends on connect

    function burst() {
        left = frames;
        tick();
        ticker.restart();
    }

    function tick() {
        if (left <= 0) {
            bars = [];
            ticker.stop();
            return;
        }
        const k = left / frames;              // strength: fades out over the burst
        const n = Math.round(4 + 10 * k * Math.random() + 4 * k);
        const out = [];
        for (let i = 0; i < n; i++) {
            const tall = Math.random() < 0.25;
            out.push({
                y: Math.random(),
                h: tall ? 0.02 + 0.05 * Math.random() : 0.002 + 0.008 * Math.random(),
                x: (Math.random() - 0.3) * 0.6,
                w: 0.3 + 0.9 * Math.random(),
                color: palette[Math.floor(Math.random() * palette.length)],
                opacity: (0.12 + 0.4 * Math.random()) * (0.4 + 0.6 * k),
                dark: Math.random() < 0.2   // a dark "missing slice" instead of a colour
            });
        }
        bars = out;
        left -= 1;
    }

    Timer {
        id: ticker
        interval: 33
        repeat: true
        onTriggered: root.tick()
    }

    function handle(ev) {
        const now = Date.now();
        if (ev.WindowsChanged) {
            const k = {};
            for (const w of ev.WindowsChanged.windows) k[w.id] = true;
            known = k;
        } else if (ev.WindowOpenedOrChanged) {
            const id = ev.WindowOpenedOrChanged.window.id;
            if (!known[id]) {
                known[id] = true;
                openedOrClosedAt = now;
            }
        } else if (ev.WindowClosed) {
            delete known[ev.WindowClosed.id];
            openedOrClosedAt = now;
        } else if (ev.WindowFocusChanged) {
            const id = ev.WindowFocusChanged.id;
            const changed = id !== lastFocus;
            lastFocus = id;
            if (started && changed && id !== null && now - openedOrClosedAt > quietMs) burst();
        } else if (ev.WorkspaceActivated && ev.WorkspaceActivated.focused) {
            if (started && now - openedOrClosedAt > quietMs) burst();
        }
    }

    // Niri's event stream: one JSON object per line
    Process {
        id: events
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.handle(JSON.parse(line));
                } catch (e) {}
            }
        }
        onRunningChanged: if (!running) restart.start()
    }
    Timer {
        id: restart                          // Niri restarted or the stream dropped
        interval: 2000
        onTriggered: { root.started = false; settle.restart(); events.running = true; }
    }
    Timer {
        id: settle
        interval: 1000
        running: true
        onTriggered: root.started = true
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.bars.length > 0
            color: "transparent"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "glitch-overlay"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}                  // clicks go straight through

            Item {
                id: area
                anchors.fill: parent

                Repeater {
                    model: root.bars
                    Rectangle {
                        required property var modelData
                        x: modelData.x * area.width
                        y: modelData.y * area.height
                        width: modelData.w * area.width
                        height: Math.max(2, modelData.h * area.height)
                        color: modelData.dark ? "#000000" : modelData.color
                        opacity: modelData.dark ? 0.55 * modelData.opacity / 0.5 : modelData.opacity
                    }
                }
            }
        }
    }
}
