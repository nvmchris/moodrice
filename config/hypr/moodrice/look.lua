local c = require("moodrice.colors")

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 12,
        border_size = 2,
        col = { active_border = c.primary, inactive_border = c.surface },
        layout = "dwindle",
    },
    decoration = {
        rounding = 8,
        blur = { enabled = true, size = 6, passes = 2 },
        shadow = { enabled = true, range = 12, render_power = 3 },
    },
    dwindle = { preserve_split = true },
    -- Noctalia draws the wallpaper; keep Hyprland's own from flashing up first.
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true },
})
