-- moodrice theme "cozy". Copied to ~/.config/hypr/moodrice-theme.lua by moodrice; edit it here.
local c = require("moodrice.colors")

hl.config({
    general = {
        gaps_in = 8,
        gaps_out = 16,
        border_size = 3,
        col = { active_border = { colors = { c.primary }, angle = 45 } },
    },
    decoration = {
        rounding = 8,
        shadow = { range = 3, render_power = 4, offset = { 6, 6 }, color = "rgba(00000099)" },
        glow = { enabled = false },
    },
})
