-- moodrice theme "dusk". Copied to ~/.config/hypr/moodrice-theme.lua by moodrice; edit it here.
local c = require("moodrice.colors")

hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 14,
        border_size = 2,
        col = { active_border = { colors = { c.primary, c.secondary }, angle = 45 } },
    },
    decoration = {
        rounding = 12,
        shadow = { range = 24, render_power = 3, offset = { 0, 0 }, color = "rgba(00000066)" },
        glow = { enabled = false },
    },
})
