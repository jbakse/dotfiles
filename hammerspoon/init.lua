-- Hammerspoon: F13 switches between the nixbox stream (Moonlight) and the Mac.
--
--   F13 on the Mac     brings the stream forward (macOS switches to its Space) and gives
--                      Linux the keyboard (Moonlight's Ctrl+Opt+Shift+Z)
--   F13 in the stream  goes back to the Mac window you were last in (and its Space);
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
    hs.timer.doAfter(0.02 * i, function()
      -- never let the Z land anywhere but Moonlight: in a terminal, Ctrl+Z suspends the
      -- running program (modifier presses and releases are harmless, so those always go)
      if st[1] == "z" and not moonlightInFront() then return end
      e:post()
    end)
  end
end

-- The last Mac window you were in, so F13 in the stream can go back to it. Windows, not
-- apps: a menu-bar app (SwiftBar, Control Center...) counts as an app coming to the front
-- but has no window, so going back to it let go of the keyboard without leaving the
-- stream's Space. Focusing a window makes macOS switch to its Space.
local function isMacWindow(win)
  local app = win and win:application()
  return app ~= nil and app:name() ~= MOONLIGHT and win:isStandard() and win:isVisible()
end
macWindows = hs.window.filter.new(isMacWindow) -- all Spaces
lastMacWindow = nil
macWindows:subscribe(hs.window.filter.windowFocused, function(win) lastMacWindow = win end)

-- where F13 in the stream goes: the last window; if it's gone, the most recently used
-- other window; if there's none, nil (go to the first Space)
function pickMacWindow()
  if lastMacWindow and isMacWindow(lastMacWindow) then return lastMacWindow, "last window" end
  for _, win in ipairs(macWindows:getWindows(hs.window.filter.sortByFocused)) do
    if isMacWindow(win) then return win, "most recent window" end
  end
  return nil
end

local function describe(win)
  return string.format("%s: %s", win:application():name(), win:title())
end

local function toMac()
  local win, why = pickMacWindow()
  if win then
    log.i("leaving the stream for the " .. why .. " (" .. describe(win) .. ")")
    win:focus()
  else
    local first = hs.spaces.spacesForScreen(hs.screen.primaryScreen())[1]
    log.i("leaving the stream: no Mac window, going to the first Space")
    if first then hs.spaces.gotoSpace(first) end
  end
end

local capturePoll = nil
local function toStream()
  local front = hs.window.focusedWindow()
  if isMacWindow(front) then lastMacWindow = front end
  local app = hs.application.get(MOONLIGHT)
  if not app then
    hs.application.launchOrFocus(MOONLIGHT) -- not running: just open it
    return
  end
  local win = app:mainWindow()
  if win then win:focus() else app:activate(true) end
  -- send the capture chord as soon as Moonlight is in front (give up after 3 seconds)
  if capturePoll then capturePoll:stop() end
  local started = hs.timer.secondsSinceEpoch()
  capturePoll = hs.timer.doEvery(0.05, function()
    if moonlightInFront() then
      capturePoll:stop()
      log.i(string.format("in the stream after %.2fs: sending the capture chord", hs.timer.secondsSinceEpoch() - started))
      sendCaptureChord()
    elseif hs.timer.secondsSinceEpoch() - started > 3 then
      capturePoll:stop()
      log.w("Moonlight never came to the front")
    end
  end)
end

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
