# Contributing

Open an issue first, then a pull request from a branch off `main`. Commits follow
[Conventional Commits](https://www.conventionalcommits.org/).

## Add a theme

A theme is a folder in `themes/`, named with `a-z`, `0-9` and `-`:

| File | Content |
|---|---|
| `label` | name shown in the menu |
| `hypr.lua` | gaps, borders, rounding, shadows. Colours come from `require("moodrice.colors")` |
| `kitty.conf` | kitty overrides |
| `noctalia.toml` | bar style and colour source |
| `wallpaper.png` or `wallpaper.jpg` | the wallpaper |

Copy an existing theme and edit it. A fixed palette goes in
`config/noctalia/palettes/<Name>.json` and is named by `custom_palette` in
`noctalia.toml`. Add new built-in themes to `tests/run.sh` too.

## Tests

```sh
tests/run.sh
shellcheck install.sh bin/moodrice tests/run.sh
shfmt -d .
```

The tests use a temporary home and stubs, so your desktop is not touched. Checks
that need Hyprland or Noctalia are skipped if they are not installed;
`MOODRICE_REQUIRE_ALL=1` turns a skip into a failure.

## Rules

- Wallpapers and other files must be your own work or under a licence that allows
  redistribution. Record the source and licence in `THIRD_PARTY.md`.
- No private details: no user names, mail addresses, host names, monitor names,
  home paths or keys.
- Do not copy configs from distributions or projects with a licence that is not
  compatible with MIT.
