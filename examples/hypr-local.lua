-- Your own Hyprland settings. moodrice never overwrites this file.
-- Uncomment what you want to change, then run `hyprctl reload`.
return {
    -- terminal = "kitty",
    -- files = "thunar",
    -- browser = "firefox",
    -- mod = "SUPER",

    -- kb_layout = "us,de",
    -- kb_variant = "",
    -- kb_options = "grp:alt_shift_toggle",

    -- Monitor names are listed by `hyprctl monitors`.
    -- monitors = {
    --     { output = "HDMI-A-1", mode = "1920x1080@60", position = "0x0", scale = 1 },
    -- },

    -- Runs last, so it can override anything, including the theme.
    -- `vars` holds the settings above merged with the defaults.
    -- after = function(vars)
    --     hl.config({ general = { gaps_out = 0 }, input = { touchpad = { natural_scroll = false } } })
    --     hl.bind(vars.mod .. " + T", hl.dsp.exec_cmd(vars.terminal .. " btop"))
    -- end,
}
