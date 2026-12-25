-- moodrice theme "neon". Copied to ~/.config/hypr/moodrice-theme.lua by moodrice; edit it here.
local c = require("moodrice.colors")

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 12,
        border_size = 2,
        col = { active_border = { colors = { c.primary, c.secondary }, angle = 45 } },
    },
    decoration = {
        rounding = 3,
        shadow = { range = 24, render_power = 3, offset = { 0, 0 }, color = "rgba(00000066)" },
        glow = { enabled = true, range = 14, render_power = 3, color = c.primary, color_inactive = "rgba(00000000)" },
    },
})
