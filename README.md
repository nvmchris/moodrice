# moodrice

Switch the mood of your whole Hyprland desktop: dotfiles for Arch Linux with
matching themes for Hyprland, Noctalia and kitty.

## Themes

The pictures are each theme's wallpaper, not screenshots.

| neon | cozy | dusk |
|---|---|---|
| ![neon wallpaper](themes/neon/wallpaper.png) | ![cozy wallpaper](themes/cozy/wallpaper.png) | ![dusk wallpaper](themes/dusk/wallpaper.png) |
| sharp corners, glow, glass | round, solid, colours from the wallpaper | soft, very round, translucent |

## What is included

| Part | What you get |
|---|---|
| Hyprland | Lua config: key binds, look, animations, rules, autostart |
| Noctalia | bar, palettes, colour templates for kitty, btop and Hyprland |
| kitty | font, padding, theme colours |
| fish | a `conf.d` snippet: `~/.local/bin` on `PATH`, a few abbreviations |
| btop, fastfetch | small configs |
| `moodrice` | theme switcher |
| `install.sh` | links the files, backs up yours, undoes it again |

## Requirements

- Arch Linux or a distribution based on it
- Hyprland 0.55 or newer (Lua config)
- Noctalia v5

The full list is in [packages/](packages/).

## Install

```sh
git clone https://github.com/nvmchris/moodrice.git
cd moodrice
./install.sh --dry-run    # shows every action, changes nothing
./install.sh --packages   # installs packages, links the configs, applies cozy
```

Then log in to Hyprland. Keep the folder: the configs are links into it.

- Without `--packages` the script only lists what is missing.
- AUR packages need `paru` or `yay`.
- `--theme neon` picks another theme. `./install.sh status` shows what is linked.
- Files already in the way are moved to
  `~/.local/state/moodrice/backups/`, never deleted.
- The script refuses to write through a symlinked config folder, so it does not
  change another dotfiles repository.
- An existing `hyprland.conf` is left alone, but `hyprland.lua` takes precedence.

## Keys

| Keys | Action |
|---|---|
| Super + Return | terminal |
| Super + E / W | files / browser |
| Super + Space | launcher |
| Super + X | control centre |
| Super + V | clipboard |
| Super + L | lock |
| Super + Alt + C | session menu |
| Super + Q | close window |
| Super + F | fullscreen |
| Super + arrows | move focus |
| Super + Shift + arrows | move window |
| Super + 1 to 0 | go to workspace |
| Super + Shift + 1 to 0 | move window to workspace |
| Super + S / Shift + S | scratchpad / move window there |
| Super + mouse drag | move (left) or resize (right) |
| Super + Y | next theme |
| Super + Shift + Y | theme menu |
| Print | screenshot of a region |
| media, volume, brightness keys | as labelled |

The number keys are bound by position, so they also work on AZERTY.

## Themes from the terminal

```sh
moodrice list
moodrice set neon
moodrice next
```

## Customise

Do not edit the linked files; use these, which are never overwritten:

| File | For |
|---|---|
| `~/.config/hypr/local.lua` | apps, keyboard layout, monitors, extra binds, any Hyprland option |
| `~/.config/kitty/local.conf` | kitty settings |
| `~/.config/fish/config.fish` | fish settings |

`local.lua` has commented examples: plain fields replace the defaults, and the
`after` function runs last, so it wins over the theme.

Settings you change in Noctalia's settings window are stored in
`~/.local/state/noctalia/settings.toml` and win over moodrice's, including over
the themes. If a theme switch seems to do nothing to the bar or colours, look
there.

GTK and Qt apps keep their own look. To colour them too, turn on the GTK and Qt
templates in Noctalia's settings. Noctalia then edits your `gtk.css`, which
moodrice does not back up or restore.

## Your own theme

Copy a folder from `themes/` to `~/.config/moodrice/themes/<name>/` and edit it.
The file list is in [CONTRIBUTING.md](CONTRIBUTING.md). A theme with the name of
a built-in one replaces it.

## Update

```sh
git pull
./install.sh
```

## Uninstall

```sh
./install.sh uninstall
```

This removes the links and restores your earlier files. A file you replaced
yourself is kept, and the script says where the backup is. Your `local.lua` and
`local.conf` stay. Files Noctalia generated also stay.

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md).

Owner: nvmchris. Licence: [MIT](LICENSE). See [THIRD_PARTY.md](THIRD_PARTY.md).
