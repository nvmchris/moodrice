local vars = require("moodrice.variables")
local mod = vars.mod

local function run(command)
    return hl.dsp.exec_cmd(command)
end

local function noctalia(message)
    return run("noctalia msg " .. message)
end

-- Full path: ~/.local/bin is often not on the compositor's PATH.
local function moodrice(command)
    return run('"$HOME/.local/bin/moodrice" ' .. command)
end

-- Apps
hl.bind(mod .. " + Return", run(vars.terminal))
hl.bind(mod .. " + E", run(vars.files))
hl.bind(mod .. " + W", run(vars.browser))

-- Shell
hl.bind(mod .. " + space", noctalia("panel-toggle launcher"))
hl.bind(mod .. " + X", noctalia("panel-toggle control-center"))
hl.bind(mod .. " + V", noctalia("panel-toggle clipboard"))
hl.bind(mod .. " + L", noctalia("session lock"))
hl.bind(mod .. " + ALT + C", noctalia("panel-toggle session"))
hl.bind("Print", noctalia("screenshot-region"))

-- Themes
hl.bind(mod .. " + Y", moodrice("next"))
hl.bind(mod .. " + SHIFT + Y", moodrice("menu"))

-- Windows
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
for _, direction in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. " + " .. direction, hl.dsp.focus({ direction = direction }))
    hl.bind(mod .. " + SHIFT + " .. direction, hl.dsp.window.move({ direction = direction }))
end
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces. Keycodes 10-19 are the digit row on every layout; binds by name
-- would not work on AZERTY, where the digits need Shift.
for i = 1, 10 do
    local key = "code:" .. (9 + i)
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + S", hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:scratchpad" }))

-- Media keys work on the lock screen too.
local held = { locked = true, repeating = true }
local once = { locked = true }
hl.bind("XF86AudioRaiseVolume", noctalia("volume-up"), held)
hl.bind("XF86AudioLowerVolume", noctalia("volume-down"), held)
hl.bind("XF86AudioMute", noctalia("volume-mute"), once)
hl.bind("XF86AudioMicMute", noctalia("mic-mute"), once)
hl.bind("XF86AudioPlay", noctalia("media toggle"), once)
hl.bind("XF86AudioPause", noctalia("media toggle"), once)
hl.bind("XF86AudioNext", noctalia("media next"), once)
hl.bind("XF86AudioPrev", noctalia("media previous"), once)
hl.bind("XF86MonBrightnessUp", noctalia("brightness-up"), held)
hl.bind("XF86MonBrightnessDown", noctalia("brightness-down"), held)
