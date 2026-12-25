hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")

hl.on("hyprland.start", function()
    hl.exec_cmd("noctalia -d")
    -- Sets the wallpaper if the theme was chosen while Noctalia was not running.
    hl.exec_cmd('"$HOME/.local/bin/moodrice" sync')
end)
