-- Hammerspoon: F13 switches between the nixbox stream (Moonlight) and the Mac.
--
--   F13 on the Mac     brings the stream forward (macOS switches to its Space); Moonlight
--                      takes the keyboard back on its own if it had it before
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
local logger = hs.logger.new("moonlight", "info")
-- the F13 log also goes to ~/Library/Logs/hammerspoon-f13.log, to check what F13 did
local logPath = os.getenv("HOME") .. "/Library/Logs/hammerspoon-f13.log"
local function toFile(level, msg)
  local f = io.open(logPath, "a")
  if f then f:write(os.date("%H:%M:%S ") .. level .. " " .. msg .. "\n"); f:close() end
end
local log = {
  i = function(msg) logger.i(msg); toFile("info", msg) end,
  w = function(msg) logger.w(msg); toFile("warn", msg) end,
}

local function moonlightInFront()
  local app = hs.application.frontmostApplication()
  return app ~= nil and app:name() == MOONLIGHT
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

local function goToMacWindow()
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

-- No capture keys either way: Moonlight stays captured while another window has focus
-- and takes the keyboard back when it gets focus again. (Its Ctrl+Opt+Shift+Z is a
-- toggle, so sending it got out of step.) After starting Moonlight, click in once.
local function toMac()
  goToMacWindow()
end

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
  log.i("into the stream")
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
