-- Hammerspoon: F13 switches between the nixbox stream (Moonlight) and the Mac.
--
--   F13 on the Mac     brings the stream forward (macOS switches to its Space) and gives
--                      Linux the keyboard (Moonlight's Ctrl+Opt+Shift+Z)
--   F13 in the stream  goes back to the Mac app you were last using (and its Space);
--                      Moonlight lets go of the keyboard when it loses focus
-- With Moonlight set to capture system shortcuts Always, every other key (Cmd+Tab,
-- Cmd+Space, Ctrl+arrows...) goes to Linux while in the stream. F13 never reaches Linux.
-- It's caught with an event tap, not hs.hotkey: Moonlight's capture switches off the
-- system's hotkeys. Config: ~/dotfiles/hammerspoon (set as Hammerspoon's config file by
-- setup.zsh). Plan: ~/dotfiles/NixBoxPlan.md.

local MOONLIGHT = "Moonlight"
local F13 = hs.keycodes.map["f13"]
local types = hs.eventtap.event.types
local log = hs.logger.new("moonlight", "info")

local lastMacApp = nil -- where F13 in the stream goes back to

local function moonlightInFront()
  local app = hs.application.frontmostApplication()
  return app ~= nil and app:name() == MOONLIGHT
end

-- Moonlight's capture chord, pressed the way a keyboard does it: each modifier as its own
-- key event, and every event carrying the modifiers held at that moment. (Moonlight read
-- the plain Z flags alone as just "z".)
local function sendCaptureChord()
  local ev = hs.eventtap.event.newKeyEvent
  local steps = {
    { "ctrl", true, { ctrl = true } },
    { "alt", true, { ctrl = true, alt = true } },
    { "shift", true, { ctrl = true, alt = true, shift = true } },
    { "z", true, { ctrl = true, alt = true, shift = true } },
    { "z", false, { ctrl = true, alt = true, shift = true } },
    { "shift", false, { ctrl = true, alt = true } },
    { "alt", false, { ctrl = true } },
    { "ctrl", false, {} },
  }
  for i, st in ipairs(steps) do
    local e = ev({}, st[1], st[2])
    e:setFlags(st[3])
    hs.timer.doAfter(0.03 * i, function()
      -- never let the Z land anywhere but Moonlight: in a terminal, Ctrl+Z suspends the
      -- running program (modifier presses and releases are harmless, so those always go)
      if st[1] == "z" and not moonlightInFront() then return end
      e:post()
    end)
  end
end

local function toStream()
  local front = hs.application.frontmostApplication()
  if front and front:name() ~= MOONLIGHT then lastMacApp = front end
  local app = hs.application.get(MOONLIGHT)
  if not app then
    hs.application.launchOrFocus(MOONLIGHT) -- not running: just open it
    return
  end
  local win = app:mainWindow()
  if win then win:focus() else app:activate(true) end
  -- give the Space animation time to finish, then capture
  hs.timer.doAfter(0.7, function()
    if moonlightInFront() then
      log.i("in the stream: sending the capture chord")
      sendCaptureChord()
    end
  end)
end

local function toMac()
  log.i("leaving the stream")
  if lastMacApp and lastMacApp:isRunning() then
    lastMacApp:activate()
  else
    hs.application.launchOrFocus("Finder")
  end
end

-- remember the last Mac app, so F13 can go back to it
appWatcher = hs.application.watcher.new(function(name, event, app)
  if event == hs.application.watcher.activated and name ~= MOONLIGHT then lastMacApp = app end
end)
appWatcher:start()

f13Tap = hs.eventtap.new({ types.keyDown, types.keyUp }, function(ev)
  if ev:getKeyCode() ~= F13 then return false end
  local f = ev:getFlags()
  if f.cmd or f.alt or f.ctrl or f.shift then return false end
  if ev:getType() == types.keyDown and ev:getProperty(hs.eventtap.event.properties.keyboardEventAutorepeat) == 0 then
    hs.timer.doAfter(0, function()
      if moonlightInFront() then toMac() else toStream() end
    end)
  end
  return true -- swallow F13 (down and up), so Linux never sees it
end)
f13Tap:start()

require("hs.ipc") -- lets the `hs` command line tool talk to Hammerspoon
hs.ipc.cliInstall("/opt/homebrew")

hs.alert.show("Hammerspoon: F13 switches Mac ↔ nixbox")
