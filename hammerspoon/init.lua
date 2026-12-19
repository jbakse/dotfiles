-- Hammerspoon: Moonlight (the nixbox stream) and Mac Spaces.
--
-- While the stream is in front, Moonlight captures every key, Ctrl+←/→ included, so they
-- go to Linux instead of switching Mac Spaces, and when you come back to the stream it
-- doesn't take the keyboard again until you click. This makes it one keypress each way:
--   Ctrl+←/→ in the stream  releases the keyboard (Moonlight's Ctrl+Opt+Shift+Z) and
--                           switches Space
--   arriving at the stream  (Ctrl+←/→, Cmd+Tab, clicking its Dock icon) gives Linux the
--                           keyboard again (the same chord)
-- Moonlight's Ctrl+Opt+Shift+Z toggles, and Hammerspoon can't ask Moonlight whether it's
-- capturing, so `captured` is this script's own guess, kept in step with presses of that
-- chord and with clicks in the stream. Config: ~/dotfiles/hammerspoon (set as
-- Hammerspoon's config file by setup.zsh). Plan: ~/dotfiles/NixBoxPlan.md.

local MOONLIGHT = "Moonlight"
local LEFT, RIGHT = 123, 124
local Z = hs.keycodes.map["z"]
local types = hs.eventtap.event.types

local captured = false
local ignoreChordUntil = 0 -- our own synthetic chord shouldn't flip `captured` again

local function moonlightInFront()
  local app = hs.application.frontmostApplication()
  return app ~= nil and app:name() == MOONLIGHT
end

local function toggleCapture()
  ignoreChordUntil = hs.timer.secondsSinceEpoch() + 0.5
  hs.eventtap.keyStroke({ "ctrl", "alt", "shift" }, "z", 0)
  captured = not captured
end

local function onlyCtrl(f)
  return f.ctrl and not (f.alt or f.cmd or f.shift or f.fn)
end

keyTap = hs.eventtap.new({ types.keyDown, types.leftMouseDown }, function(ev)
  if not moonlightInFront() then return false end
  if ev:getType() == types.leftMouseDown then
    captured = true -- a click in the stream makes Moonlight capture
    return false
  end
  local code, f = ev:getKeyCode(), ev:getFlags()
  if code == Z and f.ctrl and f.alt and f.shift and not f.cmd then
    if hs.timer.secondsSinceEpoch() > ignoreChordUntil then captured = not captured end
    return false
  end
  if captured and onlyCtrl(f) and (code == LEFT or code == RIGHT) then
    toggleCapture() -- release the keyboard...
    hs.timer.doAfter(0.15, function() -- ...then let macOS have the Space switch
      hs.eventtap.keyStroke({ "ctrl" }, code == LEFT and "left" or "right", 0)
    end)
    return true
  end
  return false
end)
keyTap:start()

-- arriving at the stream: take the keyboard for Linux
local function maybeCapture()
  hs.timer.doAfter(0.4, function()
    if moonlightInFront() and not captured then
      local win = hs.window.frontmostWindow()
      if win and win:isFullScreen() then toggleCapture() end
    end
  end)
end

appWatcher = hs.application.watcher.new(function(name, event)
  if name ~= MOONLIGHT then return end
  if event == hs.application.watcher.activated then
    maybeCapture()
  elseif event == hs.application.watcher.deactivated then
    captured = false -- Moonlight lets go of the keyboard when it loses focus
  end
end)
appWatcher:start()

spaceWatcher = hs.spaces.watcher.new(maybeCapture)
spaceWatcher:start()

hs.alert.show("Hammerspoon: Moonlight Space keys ready")
