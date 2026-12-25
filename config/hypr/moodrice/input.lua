local vars = require("moodrice.variables")

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
for _, monitor in ipairs(vars.monitors) do
    hl.monitor(monitor)
end

hl.config({
    input = {
        kb_layout = vars.kb_layout,
        kb_variant = vars.kb_variant,
        kb_options = vars.kb_options,
        follow_mouse = 1,
        touchpad = { natural_scroll = true },
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
