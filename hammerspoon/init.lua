-- ~/.hammerspoon/init.lua
--
-- Alt+A → toggle the Dock
-- Alt+C → toggle dark / light mode
-- 3-finger swipe up/down → volume
--
-- Shortcut-only: when hidden the Dock does not slide in on hover.
-- Screen space is reserved while visible and released while hidden,
-- so windows expand into the freed edge.

-- Enables the `hs` command-line client (run `hs -c 'code'` from a terminal).
require("hs.ipc")

local function readBool(domain, key)
  local f = io.popen(string.format("defaults read %s %s 2>/dev/null", domain, key))
  if not f then return nil end
  local out = (f:read("*a") or ""):gsub("%s+$", "")
  f:close()
  if out == "1" or out == "true" then return true end
  if out == "0" or out == "false" then return false end
  return nil
end

local function task(script, done)
  hs.task.new("/bin/sh", function(code, _, err)
    if code ~= 0 then
      hs.alert.show("Toggle failed (" .. tostring(code) .. ")\n" .. (err or ""), 8)
    elseif done then
      done()
    end
  end, { "-c", script }):start()
end

-- Keep the other three window edges in place when a bar changes state.
local pendingResize = {}
local function prepareResize(edge)
  if pendingResize[edge] then pendingResize[edge]:stop() end
  local win = hs.window.focusedWindow()
  if not win or not win:isStandard() or win:isFullScreen() then
    return function() end
  end
  local screen = win:screen()
  local initial = screen:frame()
  return function(hidden)
    local attempts = 0
    pendingResize[edge] = hs.timer.doEvery(0.15, function()
      attempts = attempts + 1
      if not win:isVisible() or win:isFullScreen() or win:screen() ~= screen then
        pendingResize[edge]:stop()
        return
      end
      local area = win:screen():frame()
      -- The Dock can briefly release its space while it restarts.
      if attempts < 4 or (area == initial and attempts < 30) then return end
      pendingResize[edge]:stop()
      local r = win:frame()
      if edge == "top" or edge == "left" then
        local axis = edge == "top" and "y" or "x"
        local size = edge == "top" and "h" or "w"
        local start = hidden and area[axis] or math.max(r[axis], area[axis])
        r[size] = r[size] + r[axis] - start
        r[axis] = start
      elseif edge == "right" then
        local width = area.x + area.w - r.x
        r.w = hidden and width or math.min(r.w, width)
      else
        local height = area.y + area.h - r.y
        r.h = hidden and height or math.min(r.h, height)
      end
      if r.w > 0 and r.h > 0 then win:setFrame(r, 0) end
    end)
  end
end

function ToggleDock()
  local side = hs.execute("/usr/bin/defaults read com.apple.dock orientation 2>/dev/null"):match("%a+") or "bottom"
  local resize = prepareResize(side)
  local hidden = readBool("com.apple.dock", "autohide") == true
  if hidden then
    -- show: Dock always visible, reserves its space again
    task([[
defaults write com.apple.dock autohide -bool false
defaults write com.apple.dock autohide-time-modifier -float 0.2
defaults delete com.apple.dock autohide-delay >/dev/null 2>&1
killall Dock
]], function()
    resize(false)
    hs.alert.show("Dock shown")
  end)
  else
    -- hide: no reserved space; a 1000 s reveal delay means it never pops
    -- up on hover — only Alt+A brings it back
    task([[
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock autohide-delay -float 1000
defaults write com.apple.dock autohide-time-modifier -float 0
killall Dock
]], function()
    resize(true)
    hs.alert.show("Dock hidden")
  end)
  end
end

hs.hotkey.bind({ "alt" }, "a", ToggleDock)

if not hs.accessibilityState(true) then
  hs.alert.show(
    "Hammerspoon needs Accessibility for Alt+A.\n" ..
    "System Settings → Privacy & Security → Accessibility", 10)
end

-- Alt+Z toggles desktop menu-bar auto-hide and guards the reveal edge.
local function guardedPosition(point)
  for _, screen in ipairs(hs.screen.allScreens()) do
    local frame = screen:fullFrame()
    if point.y >= frame.y and point.y < frame.y + 2
        and point.x >= frame.x and point.x < frame.x + frame.w then
      return { x = point.x, y = frame.y + 2 }
    end
  end
end

local mouseEvents = hs.eventtap.event.types
local menuEdgeGuard = hs.eventtap.new({
  mouseEvents.mouseMoved, mouseEvents.leftMouseDragged,
  mouseEvents.rightMouseDragged, mouseEvents.otherMouseDragged,
}, function(event)
  local corrected = guardedPosition(event:location())
  if corrected then
    hs.mouse.absolutePosition(corrected)
    -- Consume the edge movement before other event handlers see it.
    return true
  end
  return false
end)

local function enforceMenuEdge()
  local corrected = guardedPosition(hs.mouse.absolutePosition())
  if corrected then hs.mouse.absolutePosition(corrected) end
  if not menuEdgeGuard:isEnabled() then menuEdgeGuard:start() end
end

-- Check the actual cursor as well: macOS can move it without delivering
-- a mouse-moved event, and an event tap can be disabled after a timeout.
local edgeTimer = hs.timer.new(1 / 30, enforceMenuEdge)
local function guardMenuEdge(hidden)
  if hidden then
    enforceMenuEdge()
    edgeTimer:start()
  else
    edgeTimer:stop()
    menuEdgeGuard:stop()
  end
end

guardMenuEdge(readBool("-g", "_HIHideMenuBar") == true)

function ToggleMenuBar()
  local resize = prepareResize("top")
  local ok, hidden = hs.osascript.applescript([[
    tell application "System Events"
      tell dock preferences
        set autohide menu bar to (not (get autohide menu bar))
        return autohide menu bar
      end tell
    end tell
  ]])
  if ok then
    guardMenuEdge(hidden)
    resize(hidden)
    hs.alert.show(hidden and "Menu bar hidden" or "Menu bar shown")
  else
    hs.alert.show("Menu bar toggle failed. Check Hammerspoon’s permission to control System Events.", 6)
  end
end

hs.hotkey.bind({ "alt" }, "z", ToggleMenuBar)

-- Alt+C toggles dark / light appearance system-wide.
function ToggleDarkMode()
  local ok, dark = hs.osascript.applescript([[
    tell application "System Events"
      tell appearance preferences
        set dark mode to not dark mode
        return dark mode
      end tell
    end tell
  ]])
  if ok then
    hs.alert.show(dark and "Dark mode" or "Light mode")
  else
    hs.alert.show("Dark mode toggle failed. Check Hammerspoon's permission to control System Events.", 6)
  end
end

hs.hotkey.bind({ "alt" }, "c", ToggleDarkMode)

-- Three-finger swipe up/down adjusts the output volume continuously.
-- macOS delivers these as raw trackpad touches; we track three fingers and
-- convert their vertical movement into small volume steps.
-- (Mission Control / App Exposé are set to four fingers so this gesture is free.)
do
  local GESTURE = hs.eventtap.event.types.gesture
  local SENSITIVITY = 140 -- volume % per full trackpad height
  local MAX_STEP = 6      -- cap per touch event, so fast swipes don't jump
  local DEAD_ZONE = 0.01  -- ignore the first 1% of movement

  local state = { touches = {}, active = false, moved = 0, volume = nil }
  local lastHUD = 0

  local function showVolume(volume)
    local now = hs.timer.secondsSinceEpoch()
    if now - lastHUD < 0.15 then return end
    lastHUD = now
    hs.alert.closeAll()
    hs.alert.show(string.format("Volume %d%%", math.floor(volume + 0.5)), 0.4)
  end

  local function adjustVolume(delta)
    local device = hs.audiodevice.defaultOutputDevice()
    if not device then return end

    if state.volume == nil then
      state.volume = device:volume() or 50
    end

    local change = math.max(-MAX_STEP, math.min(MAX_STEP, delta * SENSITIVITY))
    if math.abs(change) < 0.02 then return end

    state.volume = math.max(0, math.min(100, state.volume + change))
    if change > 0 and device:muted() then device:setMuted(false) end
    device:setVolume(state.volume)
    showVolume(state.volume)
  end

  volumeSwipeTap = hs.eventtap.new({ GESTURE }, function(event)
    if event:getType(true) ~= GESTURE then return end

    local live = {}
    for _, touch in ipairs(event:getTouches() or {}) do
      if touch.touching and touch.type == "indirect" and touch.normalizedPosition then
        live[#live + 1] = touch
      end
    end

    if #live ~= 3 then
      state.touches = {}
      state.active = false
      state.moved = 0
      state.volume = nil
      return
    end

    local same = true
    for _, touch in ipairs(live) do
      if not state.touches[touch.identity] then
        same = false
        break
      end
    end

    if not same then
      state.touches = {}
      for _, touch in ipairs(live) do
        state.touches[touch.identity] = {
          x = touch.normalizedPosition.x,
          y = touch.normalizedPosition.y,
        }
      end
      state.active = false
      state.moved = 0
      state.volume = nil
      return
    end

    local dx, dy = 0, 0
    for _, touch in ipairs(live) do
      local previous = state.touches[touch.identity]
      dx = dx + (touch.normalizedPosition.x - previous.x)
      dy = dy + (touch.normalizedPosition.y - previous.y)
      previous.x = touch.normalizedPosition.x
      previous.y = touch.normalizedPosition.y
    end
    dx, dy = dx / #live, dy / #live

    if not state.active then
      state.moved = state.moved + math.abs(dy)
      if state.moved < DEAD_ZONE then return end
      state.active = true
    end

    -- Ignore mostly horizontal movement (three-finger space swipes).
    if math.abs(dy) <= math.abs(dx) then return end

    adjustVolume(dy)
  end)
  volumeSwipeTap:start()
end

-- Quit an app when its last window is closed, so the red close button behaves
-- like ⌘Q instead of leaving the app running in the Dock.
do
  local log = hs.logger.new("quitOnClose", "info")

  -- Apps that must keep running after their last window closes.
  -- Find bundle IDs with: osascript -e 'id of app "AppName"'
  local KEEP_RUNNING = {
    ["com.apple.finder"] = true,          -- Finder is always running anyway
    ["com.apple.Music"] = true,           -- keeps playing audio
    ["com.apple.Podcasts"] = true,        -- keeps playing audio
    ["com.apple.TV"] = true,              -- keeps playing audio
    ["com.spotify.client"] = true,        -- keeps playing audio
    ["com.1password.1password"] = true,   -- avoid re-locking
    ["com.agilebits.onepassword7"] = true,
    ["com.bitwarden.desktop"] = true,
  }

  local CLOSE_DELAY = 2.5   -- seconds the app must stay windowless before quitting
  local LAUNCH_GRACE = 10   -- never auto-quit within N seconds of app launch

  local launchedAt = {}
  local quitting = {}

  -- Remember when apps launch, so splash screens / slow starts don't cause a
  -- premature quit.
  local appWatcher = hs.application.watcher.new(function(_, event, app)
    if not app then return end
    if event == hs.application.watcher.launched then
      launchedAt[app:pid()] = hs.timer.secondsSinceEpoch()
    elseif event == hs.application.watcher.terminated then
      launchedAt[app:pid()] = nil
      quitting[app:pid()] = nil
    end
  end)
  appWatcher:start()

  -- Every window, across Spaces, including minimized and hidden windows.
  local allWindows = hs.window.filter.new(true):setCurrentSpace(nil)

  local function windowCount(app)
    local pid = app:pid()
    local count = 0
    for _, win in ipairs(allWindows:getWindows()) do
      local owner = win:application()
      if owner and owner:pid() == pid then
        count = count + 1
      end
    end
    return count
  end

  local function quitIfWindowless(appName)
    local app = appName and hs.application.get(appName)
    if not app or not app:isRunning() then return end

    local bundleID = app:bundleID()
    if not bundleID or KEEP_RUNNING[bundleID] then return end

    -- Only regular Dock apps; menu-bar/background apps are left alone.
    if app:kind() ~= 1 then return end

    if windowCount(app) > 0 then return end

    local launched = launchedAt[app:pid()]
    local age = launched and (hs.timer.secondsSinceEpoch() - launched)
    if age and age < LAUNCH_GRACE then
      -- Too soon after launch (splash screen, slow start): check again once the
      -- grace period is over.
      log.i(string.format("keeping %s for now: launched %.1fs ago", appName, age))
      hs.timer.doAfter(LAUNCH_GRACE - age + 0.5, function()
        quitIfWindowless(appName)
      end)
      return
    end

    local pid = app:pid()
    if quitting[pid] then return end
    quitting[pid] = true

    log.i(string.format("quitting %s (%s): last window closed", appName, bundleID))
    app:kill() -- graceful quit; unsaved documents still prompt
  end

  allWindows:subscribe(hs.window.filter.windowDestroyed, function(_, appName)
    if appName then
      hs.timer.doAfter(CLOSE_DELAY, function() quitIfWindowless(appName) end)
    end
  end)
end

