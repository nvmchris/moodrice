-- moodrice entry point. Your own settings belong in ~/.config/hypr/local.lua.
--
-- Do not remove the next line: Noctalia appends require("noctalia").apply_theme()
-- when that text is missing, and would write through the symlink into the repo.
-- The call itself is made further down, where a missing file is tolerated.

-- This file is a symlink, so name the config directory instead of relying on
-- where Hyprland resolves it to.
local config_dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr"
package.path = config_dir .. "/?.lua;" .. package.path

local vars = require("moodrice.variables")

-- A broken user or theme file must not leave you without key binds, so errors
-- are collected and raised once everything else is set up.
local errors = {}

local function attempt(fn, ...)
    local ok, result = pcall(fn, ...)
    if not ok then
        errors[#errors + 1] = tostring(result)
        return nil
    end
    return result
end

local function optional(name)
    if package.searchpath(name, package.path) then
        return attempt(require, name)
    end
end

local user = optional("local")
if type(user) ~= "table" then
    user = {}
end
for key, value in pairs(user) do
    if key ~= "after" then
        vars[key] = value
    end
end

require("moodrice.look")
require("moodrice.animations")
require("moodrice.input")
require("moodrice.binds")
require("moodrice.rules")
require("moodrice.autostart")

-- Noctalia writes noctalia.lua on its first start.
if package.searchpath("noctalia", package.path) then
    attempt(function()
        require("noctalia").apply_theme()
    end)
end

-- Written by the theme switcher; comes after Noctalia so the theme's borders win.
optional("moodrice-theme")

if user.after then
    attempt(user.after, vars)
end

if #errors > 0 then
    error(table.concat(errors, "\n"), 0)
end
