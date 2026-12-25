#!/usr/bin/env bash
# Every test works on a throwaway HOME. Programs that would reach a running
# desktop are replaced by stubs, so this is safe to run inside a session.
set -euo pipefail

[[ "$(id -u)" -ne 0 ]] || {
  echo "run the tests as a normal user: install.sh and Hyprland refuse root" >&2
  exit 1
}

source_repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'chmod -R u+w "$tmp"; rm -rf "$tmp"' EXIT

# Looked up before any stub exists; used only for offline config checks.
real_hyprland="$(command -v Hyprland || true)"
real_noctalia="$(command -v noctalia || true)"
templates=/usr/share/noctalia/assets/templates

stubs="$tmp/stubs"
log="$tmp/calls"
mkdir -p "$stubs" "$tmp/runtime"
chmod 700 "$tmp/runtime"

stub() {
  printf '#!/usr/bin/env bash\n%s\n' "$2" >"$stubs/$1"
  chmod +x "$stubs/$1"
}
# shellcheck disable=SC2016 # expanded by the stub, not here
{
  stub noctalia 'echo "noctalia $*" >>"$CALLS"
[[ "$1" != dmenu ]] || { cat >/dev/null; echo "${PICK:-}"; }
exit "${NOCTALIA_RC:-0}"'
  stub hyprctl 'echo "hyprctl $*" >>"$CALLS"
[[ "$1" != dispatch ]] || echo ok
exit "${HYPRCTL_RC:-0}"'
  stub pkill 'echo "pkill $*" >>"$CALLS"'
  stub pgrep 'exit 1'
  stub sleep 'exit 0'
  stub pacman 'exit 0'
  stub sudo 'echo "sudo must not be called in tests" >&2; exit 1'
  stub paru 'exit 1'
  stub yay 'exit 1'
}

failures=0
fail() {
  echo "  FAIL: $*"
  failures=$((failures + 1))
}
check() {
  local what="$1"
  shift
  "$@" >/dev/null 2>&1 || fail "$what"
}
not() {
  ! "$@"
}
contains() {
  [[ "$1" == *"$2"* ]]
}
same_link() {
  [[ -L "$1" && "$(readlink -- "$1")" == "$2" ]]
}
has_content() {
  [[ -f "$1" && ! -L "$1" && "$(<"$1")" == "$2" ]]
}
skip() {
  echo "  SKIP: $*"
  [[ "${MOODRICE_REQUIRE_ALL:-0}" != 1 ]] || fail "skipped although MOODRICE_REQUIRE_ALL=1: $*"
}

# Run a command with nothing of the real environment.
in_home() {
  env -i HOME="$home" \
    XDG_CONFIG_HOME="$home/.config" \
    XDG_STATE_HOME="$home/.local/state" \
    XDG_DATA_HOME="$home/.local/share" \
    XDG_RUNTIME_DIR="$tmp/runtime" \
    PATH="${test_path:-$stubs:/usr/bin:/bin}" \
    CALLS="$log" NOCTALIA_RC="${noctalia_rc:-0}" HYPRCTL_RC="${hyprctl_rc:-0}" PICK="${pick:-}" \
    "$@"
}
install() { in_home "$repo/install.sh" "$@"; }
moodrice() { in_home "$home/.local/bin/moodrice" "$@"; }

# Names, types, modes, link targets and file contents.
snapshot() {
  (
    cd -- "$1"
    find . -printf '%P|%y|%m|%l\n' | LC_ALL=C sort
    find . -type f -print0 | LC_ALL=C sort -z | xargs -0r sha256sum
  )
}

# A fresh copy of the repo and an empty home for one test.
new_case() {
  echo "== $1"
  local dir="$tmp/$2"
  repo="$dir/repo"
  home="$dir/home"
  mkdir -p "$repo" "$home"
  cp -R "$source_repo"/{install.sh,bin,config,examples,themes,packages} "$repo/"
  : >"$log"
}

# Things a user might already have: a file, a symlink and a directory in the way.
seed_home() {
  mkdir -p "$home/.config/hypr" "$home/.config/kitty" "$home/.config/btop/btop.conf" "$home/.local/bin" "$home/.local/state"
  echo "my hyprland" >"$home/.config/hypr/hyprland.lua"
  echo "my local" >"$home/.config/hypr/local.lua"
  echo "my kitty" >"$home/elsewhere.conf"
  ln -s "$home/elsewhere.conf" "$home/.config/kitty/kitty.conf"
  echo "inside" >"$home/.config/btop/btop.conf/file"
  echo "my script" >"$home/.local/bin/moodrice"
}

# The snapshot without the override file install.sh created.
restored() {
  rm -f "$home/.config/kitty/local.conf"
  snapshot "$home"
}

linked_files() {
  local file
  while IFS= read -r -d '' file; do
    same_link "$home/.config/${file#"$repo/config/"}" "$file" || return 1
  done < <(find "$repo/config" -type f -print0)
  same_link "$home/.local/bin/moodrice" "$repo/bin/moodrice"
}

backup_runs() {
  find "$home/.local/state/moodrice/backups" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l
}

# --- install.sh ---------------------------------------------------------------

new_case "dry run changes nothing" dry
seed_home
before="$(snapshot "$home")"
out="$(install --dry-run)"
check "dry run left the tree alone" [ "$(snapshot "$home")" == "$before" ]
check "dry run lists backups" contains "$out" "would back up $home/.config/hypr/hyprland.lua"
check "dry run lists links" contains "$out" "would link $home/.local/bin/moodrice"
check "dry run lists the theme" contains "$out" "would apply theme cozy"
check "dry run ran no programs" [ ! -s "$log" ]
install >/dev/null
before="$(snapshot "$home")"
out="$(install uninstall --dry-run)"
check "uninstall dry run left the tree alone" [ "$(snapshot "$home")" == "$before" ]
check "uninstall dry run lists restores" contains "$out" "would restore $home/.config/hypr/hyprland.lua"

new_case "fresh install" fresh
check "install succeeds" install
check "all files linked" linked_files
check "local.lua created" [ -f "$home/.config/hypr/local.lua" ]
check "kitty local.conf created" [ -f "$home/.config/kitty/local.conf" ]
check "default theme is cozy" [ "$(moodrice current)" == cozy ]
check "theme files written" cmp -s "$repo/themes/cozy/noctalia.toml" "$home/.config/noctalia/zz-moodrice.toml"
check "status reports links" contains "$(install status)" "linked   $home/.config/kitty/kitty.conf"
install uninstall >/dev/null
left="$(cd "$home" && find . ! -type d | LC_ALL=C sort)"
check "only your override files remain" [ "$left" == $'./.config/hypr/local.lua\n./.config/kitty/local.conf' ]
check "created directories are gone" [ ! -e "$home/.local" ]

new_case "existing files are backed up and restored" existing
seed_home
original="$(snapshot "$home")"
check "install succeeds" install
check "all files linked" linked_files
check "local.lua untouched" has_content "$home/.config/hypr/local.lua" "my local"
check "one backup run" [ "$(backup_runs)" == 1 ]
installed="$(snapshot "$home")"
check "second run succeeds" install
check "second run changes nothing" [ "$(snapshot "$home")" == "$installed" ]
check "uninstall succeeds" install uninstall
check "original tree restored" [ "$(restored)" == "$original" ]
check "second uninstall is harmless" contains "$(install uninstall)" "nothing to uninstall"
check "tree still original" [ "$(snapshot "$home")" == "$original" ]

new_case "a link you replaced is kept" replaced
seed_home
original="$(snapshot "$home")"
install >/dev/null
rm "$home/.config/hypr/hyprland.lua"
echo "newer" >"$home/.config/hypr/hyprland.lua"
out="$(install uninstall)"
check "your newer file stays" has_content "$home/.config/hypr/hyprland.lua" "newer"
check "uninstall names the backup" contains "$out" "your original is at $home/.local/state/moodrice/backups/"
out="$(install)"
check "reinstall moves the newer file aside" contains "$out" "move your newer"
check "newer file is kept in a backup" [ -n "$(grep -rl newer "$home/.local/state/moodrice/backups")" ]
install uninstall >/dev/null
check "the first original comes back" has_content "$home/.config/hypr/hyprland.lua" "my hyprland"

new_case "a symlinked parent is refused" symlinked
mkdir -p "$home/dotfiles/hypr" "$home/.config"
echo "theirs" >"$home/dotfiles/hypr/hyprland.lua"
ln -s "$home/dotfiles/hypr" "$home/.config/hypr"
before="$(snapshot "$home")"
check "install fails" not install
check "it says why" contains "$(install 2>&1 || true)" "is a symlink"
check "nothing changed" [ "$(snapshot "$home")" == "$before" ]

new_case "an unwritable parent is refused" readonly
mkdir -p "$home/.config/kitty"
chmod 500 "$home/.config/kitty"
before="$(snapshot "$home")"
check "install fails" not install
check "nothing changed" [ "$(snapshot "$home")" == "$before" ]

new_case "a moved repo is relinked" moved
seed_home
original="$(snapshot "$home")"
install >/dev/null
mv "$repo" "$repo moved"
repo="$repo moved"
check "install succeeds" install
check "links point to the new place" linked_files
check "no new backup" [ "$(backup_runs)" == 1 ]
check "wallpaper path updated" contains "$(<"$home/.local/state/moodrice/wallpaper")" "$repo/themes/"
install uninstall >/dev/null
check "original tree restored" [ "$(restored)" == "$original" ]

new_case "a file dropped from the repo" dropped
mkdir -p "$home/.config/fastfetch"
echo "my fastfetch" >"$home/.config/fastfetch/config.jsonc"
install >/dev/null
rm "$repo/config/fastfetch/config.jsonc"
install >/dev/null
check "its backup is restored" has_content "$home/.config/fastfetch/config.jsonc" "my fastfetch"

new_case "an interrupted install can be undone or finished" interrupted
seed_home
original="$(snapshot "$home")"
stub ln 'exit 1'
check "install fails" not install
rm "$stubs/ln"
check "uninstall succeeds" install uninstall
check "original tree restored" [ "$(restored)" == "$original" ]
stub ln 'exit 1'
install >/dev/null 2>&1 || true
rm "$stubs/ln"
check "install finishes the job" install
check "all files linked" linked_files
install uninstall >/dev/null
check "original tree restored again" [ "$(restored)" == "$original" ]

new_case "a HOME with spaces" "with space"
home="$tmp/with space/my home"
mkdir -p "$home"
seed_home
original="$(snapshot "$home")"
check "install succeeds" install
check "all files linked" linked_files
check "switching works" moodrice set neon
install uninstall >/dev/null
check "original tree restored" [ "$(restored)" == "$original" ]

# --- bin/moodrice -------------------------------------------------------------

new_case "switching themes" switch
install >/dev/null
check "built-in order" [ "$(moodrice list | tr '\n' ' ')" == "neon cozy dusk " ]
for name in zebra alpha; do
  mkdir -p "$home/.config/moodrice/themes/$name"
  cp "$repo"/themes/neon/{hypr.lua,kitty.conf,noctalia.toml} "$home/.config/moodrice/themes/$name/"
  : >"$home/.config/moodrice/themes/$name/wallpaper.jpg"
done
check "own themes follow, sorted" [ "$(moodrice list | tr '\n' ' ')" == "neon cozy dusk alpha zebra " ]
: >"$log"
check "set works" moodrice set dusk
check "current follows" [ "$(moodrice current)" == dusk ]
check "wallpaper is set" grep -qF "noctalia msg wallpaper-set $repo/themes/dusk/wallpaper.png" "$log"
check "Hyprland reloads" grep -qx "hyprctl reload" "$log"
check "kitty reloads" grep -q "^pkill -USR1 -x -u .* kitty$" "$log"
check "kitty snippet written" cmp -s "$repo/themes/dusk/kitty.conf" "$home/.config/kitty/moodrice-theme.conf"
check "hypr snippet written" cmp -s "$repo/themes/dusk/hypr.lua" "$home/.config/hypr/moodrice-theme.lua"
moodrice next >/dev/null
check "next goes on" [ "$(moodrice current)" == alpha ]
check "jpg wallpapers work" grep -qF "alpha/wallpaper.jpg" "$log"
moodrice zebra >/dev/null
moodrice next >/dev/null
check "next wraps around" [ "$(moodrice current)" == neon ]
pick=Dusk moodrice menu >/dev/null
check "the menu picks by label" [ "$(moodrice current)" == dusk ]
before="$(snapshot "$home")"
for bad in nope ../neon Neon "" "a b"; do
  check "'$bad' is rejected" not moodrice set "$bad"
done
check "bad names change nothing" [ "$(snapshot "$home")" == "$before" ]

new_case "switching without a running desktop" offline
noctalia_rc=1
hyprctl_rc=1
out="$(install)"
check "install still applies a theme" [ "$(moodrice current)" == cozy ]
check "it says so" contains "$out" "Noctalia is not running"
check "theme files written" cmp -s "$repo/themes/cozy/hypr.lua" "$home/.config/hypr/moodrice-theme.lua"
check "wallpaper is pending" [ -e "$home/.local/state/moodrice/wallpaper-pending" ]
noctalia_rc=0
hyprctl_rc=0
: >"$log"
check "sync succeeds" moodrice sync
check "sync sets the wallpaper" grep -qF "wallpaper-set $repo/themes/cozy/wallpaper.png" "$log"
check "nothing pending" [ ! -e "$home/.local/state/moodrice/wallpaper-pending" ]
: >"$log"
moodrice sync
check "a later sync leaves your wallpaper alone" [ ! -s "$log" ]

# Only the tools the switcher needs, so noctalia, hyprctl and pkill are absent.
mkdir "$tmp/minimal"
for tool in bash cat cp mv mkdir rm readlink dirname basename flock sort head cmp id; do
  ln -s "$(command -v "$tool")" "$tmp/minimal/$tool"
done
test_path="$tmp/minimal"
check "set works without the programs" moodrice set neon
check "theme recorded" [ "$(moodrice current)" == neon ]
test_path=""

# --- the programs themselves --------------------------------------------------

new_case "Noctalia's own hooks leave the repo alone" hooks
if [[ -f "$templates/hyprland/apply.sh" ]]; then
  install >/dev/null
  before="$(snapshot "$repo")"
  for hook in hyprland kitty btop; do
    check "$hook hook runs" in_home bash "$templates/$hook/apply.sh" apply
  done
  check "repo unchanged" [ "$(snapshot "$repo")" == "$before" ]
  check "files still linked" linked_files
  # Control: without the marker the hook does write, so the check above means something.
  sed -i '/require("noctalia")/d' "$repo/config/hypr/hyprland.lua"
  in_home bash "$templates/hyprland/apply.sh" apply >/dev/null 2>&1
  check "hook appends when the marker is missing" grep -qF 'require("noctalia").apply_theme()' "$repo/config/hypr/hyprland.lua"
else
  skip "Noctalia templates not installed"
fi

verify_hypr() {
  local out
  out="$(in_home "$real_hyprland" --verify-config -c "$home/.config/hypr/hyprland.lua" 2>&1)" &&
    [[ "$out" == *$'\nconfig ok'* ]] && return 0
  verify_output="$(sed -n '/Config parsing result/,$p' <<<"$out")"
  return 1
}
expect_hypr_ok() {
  verify_output=""
  verify_hypr || fail "Hyprland rejects the config ($1): $verify_output"
}
expect_hypr_error() {
  ! verify_hypr || fail "Hyprland did not report: $1"
}

new_case "Hyprland accepts the config" hypr
if [[ -n "$real_hyprland" ]]; then
  install >/dev/null
  local_lua="$home/.config/hypr/local.lua"
  noctalia_lua="$home/.config/hypr/noctalia.lua"
  for theme in neon cozy dusk; do
    moodrice set "$theme" >/dev/null
    rm -f "$noctalia_lua"
    expect_hypr_ok "$theme, no noctalia.lua"
    sed 's/{{[^}]*}}/89b4fa/g' "$templates/hyprland/hyprland.lua" >"$noctalia_lua"
    expect_hypr_ok "$theme, with noctalia.lua"
  done
  cat >"$local_lua" <<'EOF'
return {
    kb_layout = "de",
    monitors = { { output = "HDMI-A-1", mode = "preferred", position = "0x0", scale = 1 } },
    after = function(vars)
        hl.config({ general = { gaps_out = 0 } })
        hl.bind(vars.mod .. " + T", hl.dsp.exec_cmd(vars.terminal))
    end,
}
EOF
  expect_hypr_ok "with local settings"
  # Controls: each file must really be loaded and its errors noticed.
  echo 'return { after = function() hl.config({ general = { no_such_key = 1 } }) end }' >"$local_lua"
  expect_hypr_error "an unknown key in local.lua"
  echo 'this is not lua (' >"$local_lua"
  expect_hypr_error "a syntax error in local.lua"
  cp "$repo/examples/hypr-local.lua" "$local_lua"
  expect_hypr_ok "with the example local.lua"
  echo 'error("broken theme")' >"$home/.config/hypr/moodrice-theme.lua"
  expect_hypr_error "a broken theme snippet"
  moodrice set cozy >/dev/null
  echo 'error("broken colours")' >"$noctalia_lua"
  expect_hypr_error "a broken noctalia.lua"
else
  skip "Hyprland not installed"
fi

validate_noctalia() {
  local out
  out="$(in_home "$real_noctalia" config validate "$1" 2>&1)" && [[ "$out" != *WARN* && "$out" != *ERR* ]] && return 0
  validate_output="$out"
  return 1
}
expect_noctalia_ok() {
  validate_output=""
  validate_noctalia "$1" || fail "Noctalia rejects $2: $validate_output"
}

new_case "Noctalia accepts the config" noctalia
if [[ -n "$real_noctalia" ]]; then
  install >/dev/null
  expect_noctalia_ok "$repo/config/noctalia/config.toml" "the base config"
  for theme in neon cozy dusk; do
    moodrice set "$theme" >/dev/null
    expect_noctalia_ok "$home/.config/noctalia/zz-moodrice.toml" "theme $theme"
    expect_noctalia_ok "$home/.config/noctalia" "base plus $theme"
  done
  printf '[bar.default]\nno_such_key = 1\n' >"$home/.config/noctalia/zz-moodrice.toml"
  check "a broken theme is noticed" not validate_noctalia "$home/.config/noctalia"
else
  skip "noctalia not installed"
fi

echo
if ((failures)); then
  echo "$failures check(s) failed"
  exit 1
fi
echo "all checks passed"
