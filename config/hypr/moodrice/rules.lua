-- Apps asking to be maximised would fight the tiling.
hl.window_rule({
    name = "moodrice-no-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Empty XWayland helper windows steal focus while dragging.
hl.window_rule({
    name = "moodrice-xwayland-drag",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Blur behind the shell's translucent surfaces, but not behind empty pixels.
hl.layer_rule({
    name = "moodrice-shell-blur",
    match = { namespace = "^noctalia-.*$" },
    blur = true,
    ignore_alpha = 0.5,
})
