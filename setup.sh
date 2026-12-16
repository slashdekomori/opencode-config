#!/usr/bin/env bash
# Link OpenCode config (cli.json, skills, commands) from this repo into
# ~/.config/opencode and merge OpenCode Desktop appearance settings.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
OC_CONFIG="$CONFIG_HOME/opencode"
DESKTOP_DIR="$CONFIG_HOME/ai.opencode.desktop"
DESKTOP_SETTINGS="$DESKTOP_DIR/opencode.settings"
DESKTOP_TEMPLATE="$REPO_DIR/desktop.settings.json"

ENTRIES=(cli.json commands skills)
DRY_RUN=0
UNINSTALL=0
WITH_DESKTOP=1
BACKUP_DIR="$CONFIG_HOME/opencode-backups/$(date +%Y%m%d-%H%M%S)"

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Symlinks config entries from $REPO_DIR into $OC_CONFIG and merges
OpenCode Desktop appearance settings into $DESKTOP_SETTINGS.

Options:
  -n, --dry-run     show actions without changing anything
      --uninstall   remove symlinks that point into this repo
      --no-desktop  skip OpenCode Desktop settings merge
  -h, --help        show this help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -n|--dry-run) DRY_RUN=1 ;;
    --uninstall) UNINSTALL=1 ;;
    --no-desktop) WITH_DESKTOP=0 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

run() {
  if [ "$DRY_RUN" = 1 ]; then
    printf '  [dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

if [ "$UNINSTALL" = 1 ]; then
  for entry in "${ENTRIES[@]}"; do
    dst="$OC_CONFIG/$entry"
    if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$REPO_DIR/$entry" ]; then
      echo "removing symlink $dst"
      run rm "$dst"
    else
      echo "skipping $dst (not a symlink into this repo)"
    fi
  done
  exit 0
fi

link_entry() {
  entry="$1"
  src="$REPO_DIR/$entry"
  dst="$OC_CONFIG/$entry"

  if [ ! -e "$src" ]; then
    echo "warning: missing repo entry $src, skipping" >&2
    return
  fi

  if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$src" ]; then
    echo "already linked: $dst -> $src"
    return
  fi

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    echo "backing up $dst -> $BACKUP_DIR/$entry"
    run mkdir -p "$BACKUP_DIR"
    run mv "$dst" "$BACKUP_DIR/$entry"
  fi

  echo "linking $dst -> $src"
  run mkdir -p "$(dirname "$dst")"
  run ln -sfn "$src" "$dst"
}

desktop_running() {
  if pgrep -u "$USER" -f 'opencode-desktop/app\.asar' >/dev/null 2>&1; then
    return 0
  fi
  if [ -L "$DESKTOP_DIR/SingletonLock" ]; then
    lock_target="$(readlink "$DESKTOP_DIR/SingletonLock" 2>/dev/null || true)"
    pid="${lock_target##*-}"
    case "$pid" in
      ''|*[!0-9]*) ;;
      *) kill -0 "$pid" 2>/dev/null && return 0 ;;
    esac
  fi
  return 1
}

reset_desktop_theme() {
  local dir="$DESKTOP_DIR/Local Storage"
  if [ ! -d "$dir" ]; then
    return 0
  fi
  # Desktop stores theme overrides in localStorage (theme-id/color-scheme + cached CSS).
  # Remote/default appearance uses no override, i.e. built-in oc-2 theme + system scheme.
  if ! grep -rlaq 'opencode-theme-id' "$dir" 2>/dev/null; then
    return 0
  fi
  if [ "$DRY_RUN" = 1 ]; then
    echo "  [dry-run] would back up and remove $dir (stored desktop theme override)"
    echo "  [dry-run] would remove stale singleton lock if present"
    return 0
  fi
  if desktop_running; then
    return 1
  fi
  echo "backing up $dir -> $BACKUP_DIR/desktop-local-storage"
  mkdir -p "$BACKUP_DIR" || return 1
  cp -a "$dir" "$BACKUP_DIR/desktop-local-storage" || return 1
  rm -rf "$dir" || return 1
  if [ -L "$DESKTOP_DIR/SingletonLock" ]; then
    rm -f "$DESKTOP_DIR/SingletonLock" || return 1
  fi
  return 0
}

echo "==> OpenCode config"
run mkdir -p "$OC_CONFIG"
for entry in "${ENTRIES[@]}"; do
  link_entry "$entry"
done

if [ "$WITH_DESKTOP" = 1 ]; then
  echo "==> OpenCode Desktop appearance"
  if ! reset_desktop_theme; then
    echo "warning: OpenCode Desktop is running and has stored theme overrides." >&2
    echo "         Close OpenCode Desktop, then rerun this script to reset its theme to the default (oc-2/system)." >&2
    exit 1
  fi
  if ! command -v python3 >/dev/null 2>&1; then
    echo "warning: python3 not found, skipping desktop settings merge" >&2
  else
    if [ -f "$DESKTOP_SETTINGS" ]; then
      echo "backing up $DESKTOP_SETTINGS -> $BACKUP_DIR/desktop-opencode.settings"
      run mkdir -p "$BACKUP_DIR"
      run cp -a "$DESKTOP_SETTINGS" "$BACKUP_DIR/desktop-opencode.settings"
    fi
    run mkdir -p "$DESKTOP_DIR"
    echo "merging $DESKTOP_TEMPLATE -> $DESKTOP_SETTINGS"
    args=("$DESKTOP_TEMPLATE" "$DESKTOP_SETTINGS")
    [ "$DRY_RUN" = 1 ] && args+=(--dry-run)
    python3 - "${args[@]}" <<'PY'
import json, os, sys

template_path, settings_path = sys.argv[1], sys.argv[2]
dry_run = "--dry-run" in sys.argv[3:]

with open(template_path) as f:
    template = json.load(f)

data = {}
if os.path.exists(settings_path):
    try:
        with open(settings_path) as f:
            loaded = json.load(f)
        if isinstance(loaded, dict):
            data = loaded
    except (ValueError, OSError) as e:
        print(f"warning: cannot parse {settings_path}: {e}; starting from empty object", file=sys.stderr)

data.update(template)

if dry_run:
    print("  [dry-run] resulting opencode.settings:")
    print(json.dumps(data, indent="\t", ensure_ascii=False))
else:
    tmp = settings_path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(data, f, indent="\t", ensure_ascii=False)
        f.write("\n")
    os.replace(tmp, settings_path)
PY
  fi
fi

echo "done."
if [ "$DRY_RUN" = 0 ]; then
  echo "notes:"
  echo "  - auth is not synced: run 'opencode auth login' or 'opencode auth import'"
  echo "  - plugins are not synced: reinstall with 'opencode plugin add <name>'"
fi
