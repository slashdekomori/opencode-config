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
DESKTOP_DB="$DESKTOP_DIR/drafts.sqlite"
DESKTOP_UI_TEMPLATE="$REPO_DIR/desktop.ui-settings.json"

ENTRIES=(cli.json commands skills AGENTS.md)
DRY_RUN=0
UNINSTALL=0
WITH_DESKTOP=1
BACKUP_DIR="$CONFIG_HOME/opencode-backups/$(date +%Y%m%d-%H%M%S)"

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Symlinks config entries from $REPO_DIR into $OC_CONFIG and merges
OpenCode Desktop appearance/UI settings into $DESKTOP_DIR (close
OpenCode Desktop before running).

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

merge_desktop_ui_settings() {
  local template="$DESKTOP_UI_TEMPLATE"
  local db="$DESKTOP_DB"
  [ -f "$template" ] || return 0
  if [ ! -f "$db" ]; then
    echo "warning: $db not found; start and close OpenCode Desktop once, then rerun" >&2
    return 0
  fi
  if [ "$DRY_RUN" = 1 ]; then
    python3 - "$template" "$db" dry-run <<'PY'
import json, sqlite3, sys

template_path, db_path, mode = sys.argv[1], sys.argv[2], sys.argv[3]

def load_template(path):
    with open(path) as f:
        return json.load(f)

def merge(base, patch):
    if isinstance(base, dict) and isinstance(patch, dict):
        out = dict(base)
        for key, value in patch.items():
            out[key] = merge(base.get(key), value) if key in base else value
        return out
    return patch

template = load_template(template_path)
conn = sqlite3.connect(db_path)
row = conn.execute(
    "SELECT value FROM state WHERE name=? AND key=?",
    ("default.dat", "settings.v3"),
).fetchone()
conn.close()
current = json.loads(row[0]) if row else {}
merged = merge(current, template)
if merged == current:
    print("  [dry-run] desktop UI settings already up to date")
else:
    print(f"  [dry-run] would merge desktop UI settings into {db_path} (default.dat/settings.v3)")
PY
    return 0
  fi

  local rc=0
  python3 - "$template" "$db" check <<'PY' || rc=$?
import json, sqlite3, sys

template_path, db_path, mode = sys.argv[1], sys.argv[2], sys.argv[3]

def load_template(path):
    with open(path) as f:
        return json.load(f)

def merge(base, patch):
    if isinstance(base, dict) and isinstance(patch, dict):
        out = dict(base)
        for key, value in patch.items():
            out[key] = merge(base.get(key), value) if key in base else value
        return out
    return patch

template = load_template(template_path)
conn = sqlite3.connect(db_path)
row = conn.execute(
    "SELECT value FROM state WHERE name=? AND key=?",
    ("default.dat", "settings.v3"),
).fetchone()
conn.close()
current = json.loads(row[0]) if row else {}
merged = merge(current, template)
sys.exit(10 if merged != current else 0)
PY
  if [ "$rc" = 10 ] && desktop_running; then
    echo "warning: OpenCode Desktop is running and its UI settings need updating." >&2
    echo "         Close OpenCode Desktop, then rerun this script." >&2
    return 1
  elif [ "$rc" != 0 ] && [ "$rc" != 10 ]; then
    echo "warning: failed to inspect desktop UI settings in $db" >&2
    return 1
  fi
  if [ "$rc" = 0 ]; then
    echo "desktop UI settings already up to date"
    return 0
  fi

  echo "backing up $db -> $BACKUP_DIR/desktop-drafts.sqlite"
  run mkdir -p "$BACKUP_DIR"
  python3 - "$template" "$db" "$BACKUP_DIR/desktop-drafts.sqlite" apply <<'PY'
import json, os, sqlite3, sys, time

template_path, db_path, backup_path, mode = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]

def load_template(path):
    with open(path) as f:
        return json.load(f)

def merge(base, patch):
    if isinstance(base, dict) and isinstance(patch, dict):
        out = dict(base)
        for key, value in patch.items():
            out[key] = merge(base.get(key), value) if key in base else value
        return out
    return patch

template = load_template(template_path)
os.makedirs(os.path.dirname(backup_path), exist_ok=True)
conn = sqlite3.connect(db_path)
backup = sqlite3.connect(backup_path)
with backup:
    conn.backup(backup)
backup.close()

row = conn.execute(
    "SELECT value FROM state WHERE name=? AND key=?",
    ("default.dat", "settings.v3"),
).fetchone()
current = json.loads(row[0]) if row else {}
merged = merge(current, template)
value = json.dumps(merged, separators=(",", ":"), ensure_ascii=False)
now_ms = int(time.time() * 1000)
with conn:
    conn.execute(
        "INSERT INTO state (name, key, value, updated_at) VALUES (?, ?, ?, ?) "
        "ON CONFLICT(name, key) DO UPDATE SET value=excluded.value, updated_at=excluded.updated_at",
        ("default.dat", "settings.v3", value, now_ms),
    )
conn.close()
print(f"merged desktop UI settings -> {db_path} (default.dat/settings.v3)")
PY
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
    if ! merge_desktop_ui_settings; then
      exit 1
    fi
  fi
fi

echo "done."
if [ "$DRY_RUN" = 0 ]; then
  echo "notes:"
  echo "  - auth is not synced: run 'opencode auth login' or 'opencode auth import'"
  echo "  - plugins are not synced: reinstall with 'opencode plugin add <name>'"
fi
