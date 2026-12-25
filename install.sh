#!/usr/bin/env bash
# Link moodrice's configs into the home directory, and undo it again.
set -euo pipefail

usage() {
  cat <<'USAGE'
usage: ./install.sh [install|uninstall|status] [options]

  install       link the configs and apply a theme (default)
  uninstall     remove the links and restore your previous files
  status        show what is linked

  --dry-run     print what would happen, change nothing
  --packages    also install the packages in packages/
  --theme NAME  theme to apply (default: the active one, else cozy)
  -h, --help    show this help
USAGE
}

die() {
  echo "error: $*" >&2
  exit 1
}

repo="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"

command=install
dry=0
with_packages=0
theme=""
while (($#)); do
  case "$1" in
  install | uninstall | status) command="$1" ;;
  --dry-run) dry=1 ;;
  --packages) with_packages=1 ;;
  --theme)
    [[ $# -ge 2 ]] || die "--theme needs a name"
    theme="$2"
    shift
    ;;
  -h | --help)
    usage
    exit 0
    ;;
  *) die "unknown argument: $1 (see --help)" ;;
  esac
  shift
done

[[ "$(id -u)" -ne 0 ]] || die "do not run as root; sudo is only used for pacman"
[[ -n "${HOME:-}" && -d "$HOME" ]] || die "HOME is not a directory"

HOME="${HOME%/}"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
config="${config%/}"
state="${XDG_STATE_HOME:-$HOME/.local/state}"
state="${state%/}/moodrice"
manifest="$state/manifest"
bindir="$HOME/.local/bin"
# Written by bin/moodrice; ours to overwrite and to remove.
generated=(
  "$config/noctalia/zz-moodrice.toml"
  "$config/kitty/moodrice-theme.conf"
  "$config/hypr/moodrice-theme.lua"
)
# Files you own, as "name in examples/:destination".
local_files=(
  "hypr-local.lua:$config/hypr/local.lua"
  "kitty-local.conf:$config/kitty/local.conf"
)

# What the repo wants linked: target -> source.
declare -A want=()
targets=()
want_link() {
  want["$2"]="$1"
  targets+=("$2")
}
while IFS= read -r -d '' file; do
  want_link "$file" "$config/${file#"$repo/config/"}"
done < <(find "$repo/config" -type f ! -name '*~' ! -name '*.swp' -print0 | LC_ALL=C sort -z)
want_link "$repo/bin/moodrice" "$bindir/moodrice"

# The manifest records what we linked, what we moved away and which
# directories we made.
declare -A m_source=() m_backup=()
m_dirs=()

load_manifest() {
  local kind a b c
  [[ -f "$manifest" ]] || return 0
  while IFS=$'\t' read -r kind a b c; do
    case "$kind" in
    link)
      m_source["$a"]="$b"
      m_backup["$a"]="$c"
      ;;
    dir) m_dirs+=("$a") ;;
    esac
  done <"$manifest"
}

save_manifest() {
  local entry
  ((dry)) && return 0
  {
    for entry in "${m_dirs[@]}"; do
      printf 'dir\t%s\n' "$entry"
    done
    for entry in "${!m_source[@]}"; do
      printf 'link\t%s\t%s\t%s\n' "$entry" "${m_source[$entry]}" "${m_backup[$entry]}"
    done
  } >"$manifest.tmp"
  mv -f -- "$manifest.tmp" "$manifest"
}

say() {
  if ((dry)); then
    echo "would $*"
  else
    echo "$*"
  fi
}

run() {
  ((dry)) || "$@"
}

exists() {
  [[ -e "$1" || -L "$1" ]]
}

points_to() {
  [[ -L "$1" && "$(readlink -- "$1")" == "$2" ]]
}

# Refuse to write through a symlinked directory: the files in it belong to
# something else, often another dotfiles repository.
check_parents() {
  local path
  path="$(dirname -- "$1")"
  while [[ "$path" != / && "$path" != . && "$path" != "$HOME" ]]; do
    if [[ -L "$path" && "$path" == "$HOME"/* ]]; then
      die "$path is a symlink; its target would be changed. Nothing was changed."
    fi
    path="$(dirname -- "$path")"
  done
  path="$(dirname -- "$1")"
  while ! exists "$path"; do
    path="$(dirname -- "$path")"
  done
  [[ -d "$path" ]] || die "$path is not a directory. Nothing was changed."
  [[ -w "$path" ]] || die "$path is not writable. Nothing was changed."
}

preflight() {
  local path entry
  for path in "${targets[@]}" "${!m_source[@]}" "${generated[@]}" "$manifest"; do
    check_parents "$path"
  done
  for entry in "${local_files[@]}"; do
    check_parents "${entry#*:}"
  done
}

# Create a directory and remember every level that did not exist.
declare -A planned_dirs=()
make_dir() {
  local path="$1" missing=() i
  while [[ ! -d "$path" && -z "${planned_dirs[$path]:-}" ]]; do
    missing+=("$path")
    path="$(dirname -- "$path")"
  done
  for ((i = ${#missing[@]} - 1; i >= 0; i--)); do
    path="${missing[i]}"
    planned_dirs["$path"]=1
    say "create directory $path"
    m_dirs+=("$path")
    save_manifest
    run mkdir -- "$path"
  done
}

# The manifest lives in the state directory, so that one is created first.
make_state_dir() {
  local path="$state" missing=()
  while [[ ! -d "$path" ]]; do
    missing+=("$path")
    path="$(dirname -- "$path")"
  done
  ((${#missing[@]})) || return 0
  say "create directory $state"
  run mkdir -p -- "$state"
  m_dirs+=("${missing[@]}")
  save_manifest
}

# Sets $backup to a new path in this run's backup directory.
backup_run=""
new_backup_path() {
  local target="$1" relative stamp n=1
  case "$target" in
  "$config"/*) relative="config/${target#"$config/"}" ;;
  "$bindir"/*) relative="bin/${target#"$bindir/"}" ;;
  *) relative="other/${target#/}" ;;
  esac
  if [[ -z "$backup_run" ]]; then
    stamp="$state/backups/$(date +%Y%m%d-%H%M%S)"
    while [[ -e "$stamp-$n" ]]; do
      n=$((n + 1))
    done
    backup_run="$stamp-$n"
  fi
  backup="$backup_run/$relative"
}

link_one() {
  local target="$1" source="${want[$1]}" known=0 original="" backup=""
  if [[ -n "${m_source[$target]:-}" ]]; then
    known=1
    original="${m_backup[$target]}"
  fi

  if points_to "$target" "$source"; then
    if [[ "${m_source[$target]:-}" != "$source" ]]; then
      m_source["$target"]="$source"
      m_backup["$target"]="$original"
      save_manifest
    fi
    return 0
  fi

  make_dir "$(dirname -- "$target")"

  if ((known)) && points_to "$target" "${m_source[$target]}"; then
    say "relink $target"
    run rm -- "$target"
  elif exists "$target"; then
    if ((known)) && { [[ -z "$original" ]] || exists "$original"; }; then
      # The original is already dealt with; this appeared since.
      new_backup_path "$target"
      say "move your newer $target to $backup (uninstall will not restore this one)"
    else
      # Either new to us, or an earlier run stopped before the move.
      backup="$original"
      [[ -n "$backup" ]] || new_backup_path "$target"
      original="$backup"
      say "back up $target to $backup"
    fi
    # Recorded before moving, so an interrupted run can be undone.
    m_source["$target"]="$source"
    m_backup["$target"]="$original"
    save_manifest
    run mkdir -p -- "$(dirname -- "$backup")"
    run mv -- "$target" "$backup"
  fi

  m_source["$target"]="$source"
  m_backup["$target"]="$original"
  save_manifest
  say "link $target -> $source"
  run ln -s -- "$source" "$target"
}

forget() {
  unset 'm_source[$1]' 'm_backup[$1]'
  save_manifest
}

# Take one recorded link away and put the original back.
remove_one() {
  local target="$1" original="${m_backup[$1]}"

  if points_to "$target" "${m_source[$target]}"; then
    say "remove link $target"
    run rm -- "$target"
  elif exists "$target"; then
    if [[ -n "$original" ]] && exists "$original"; then
      echo "keeping $target (no longer our link); your original is at $original"
      return 0 # stays recorded, so a later run can still restore it
    fi
    echo "keeping $target (not our link)"
    forget "$target"
    return 0
  fi

  if [[ -n "$original" ]] && exists "$original"; then
    say "restore $target from $original"
    run mv -- "$original" "$target"
  fi
  forget "$target"
}

read_packages() {
  sed -e 's/#.*//' -e 's/[[:space:]]*//g' -e '/^$/d' "$repo/packages/$1"
}

missing_packages() {
  local all
  mapfile -t all < <(read_packages "$1")
  ((${#all[@]})) || return 0
  # pacman -T prints the unsatisfied ones and then exits non-zero.
  pacman -T "${all[@]}" || true
}

handle_packages() {
  local official aur helper="" candidate
  if ! command -v pacman >/dev/null; then
    ((! with_packages)) || die "--packages needs pacman"
    echo "pacman not found: install the programs in packages/ yourself."
    return 0
  fi
  mapfile -t official < <(missing_packages official.txt)
  mapfile -t aur < <(missing_packages aur.txt)
  if ((! with_packages)); then
    if ((${#official[@]} + ${#aur[@]})); then
      echo "missing packages:" "${official[@]}" "${aur[@]}"
      echo "install them with: ./install.sh --packages"
    fi
    return 0
  fi

  if ((${#official[@]})); then
    say "run: sudo pacman -S --needed ${official[*]}"
    run sudo pacman -S --needed -- "${official[@]}" || die "installing packages failed; no configs were changed"
  fi
  ((${#aur[@]})) || return 0
  for candidate in paru yay; do
    if command -v "$candidate" >/dev/null; then
      helper="$candidate"
      break
    fi
  done
  if [[ -z "$helper" ]]; then
    echo "not installed, from the AUR: ${aur[*]}"
    echo "install paru or yay, or build them from https://aur.archlinux.org/packages/<name>"
    return 0
  fi
  say "run: $helper -S --needed ${aur[*]}"
  run "$helper" -S --needed -- "${aur[@]}" || echo "warning: AUR packages failed: ${aur[*]}" >&2
}

has_theme() {
  "$repo/bin/moodrice" list | grep -xF -- "$1" >/dev/null
}

apply_theme() {
  local active
  active="$("$repo/bin/moodrice" current)"
  if [[ -n "$theme" ]]; then
    say "apply theme $theme"
    run "$repo/bin/moodrice" set "$theme"
  elif has_theme "$active"; then
    say "re-apply theme $active if its files changed"
    run "$repo/bin/moodrice" refresh
  else
    say "apply theme cozy"
    run "$repo/bin/moodrice" set cozy
  fi
}

do_install() {
  local target entry destination
  [[ -z "$theme" ]] || has_theme "$theme" || die "unknown theme: $theme"
  preflight
  handle_packages
  make_state_dir

  # Links whose file has left the repo.
  for target in "${!m_source[@]}"; do
    [[ -n "${want[$target]:-}" ]] || remove_one "$target"
  done
  for target in "${targets[@]}"; do
    link_one "$target"
  done
  for entry in "${local_files[@]}"; do
    destination="${entry#*:}"
    ! exists "$destination" || continue
    make_dir "$(dirname -- "$destination")"
    say "create $destination"
    run cp -- "$repo/examples/${entry%%:*}" "$destination"
  done
  apply_theme
}

do_uninstall() {
  local file dir target
  if [[ ! -f "$manifest" ]]; then
    echo "nothing to uninstall."
    return 0
  fi
  preflight

  for target in "${!m_source[@]}"; do
    remove_one "$target"
  done
  for file in "${generated[@]}" "$state/current" "$state/wallpaper" "$state/wallpaper-pending" "$state/lock"; do
    exists "$file" || continue
    say "remove $file"
    run rm -f -- "$file"
  done
  for file in "${local_files[@]}"; do
    ! exists "${file#*:}" || echo "keeping your ${file#*:}"
  done

  if ((dry)); then
    echo "would remove the directories moodrice created, if empty"
    return 0
  fi
  # Something is still recorded: keep the manifest for a later run.
  ((${#m_source[@]} == 0)) || return 0
  rm -f -- "$manifest"
  [[ ! -d "$state/backups" ]] || find "$state/backups" -depth -type d -empty -delete
  # Reverse order puts children before their parents.
  while IFS= read -r dir; do
    [[ -n "$dir" && -d "$dir" ]] || continue
    rmdir -- "$dir" 2>/dev/null || true # not empty: something else lives there
  done < <(printf '%s\n' "${m_dirs[@]}" | LC_ALL=C sort -r)
  echo "done. Log out and back in to get your previous setup."
}

do_status() {
  local target missing
  for target in "${targets[@]}"; do
    if points_to "$target" "${want[$target]}"; then
      echo "linked   $target"
    elif exists "$target"; then
      echo "other    $target"
    else
      echo "missing  $target"
    fi
  done
  echo "theme: $("$repo/bin/moodrice" current)"
  if command -v pacman >/dev/null; then
    missing="$({
      missing_packages official.txt
      missing_packages aur.txt
    } | tr '\n' ' ')"
    echo "missing packages: ${missing:-none}"
  fi
}

load_manifest
case "$command" in
install) do_install ;;
uninstall) do_uninstall ;;
status) do_status ;;
esac
