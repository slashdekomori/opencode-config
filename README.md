# opencode-config

Personal OpenCode config: appearance/UX settings, skills, commands, and desktop settings.
Linked into `~/.config/opencode` by symlinks, so edits in the repo apply live.

## Install

```bash
git clone <url> ~/Projects/opencode-config
cd ~/Projects/opencode-config
./setup.sh --dry-run
./setup.sh
```

`setup.sh` symlinks `cli.json`, `commands/`, `skills/`, and `AGENTS.md` into `~/.config/opencode/` (backing up existing files to
`~/.config/opencode-backups/<timestamp>/`) and merges desktop appearance keys from `desktop.settings.json` into
`~/.config/ai.opencode.desktop/opencode.settings`, keeping the machine's `windowIds`.

Desktop stores its theme overrides (`opencode-theme-id`, `opencode-color-scheme`, cached theme CSS) in
`~/.config/ai.opencode.desktop/Local Storage` LevelDB, which overrides `opencode.settings` / defaults. If those keys
exist, `setup.sh` backs up and removes `Local Storage` so the desktop falls back to built-in `oc-2` + `system` (same as
default/remote setup).

The desktop UI layout (tabs on the left sidebar `tabLayout: vertical`, timeline density, diffs, sounds, notifications)
is stored in `~/.config/ai.opencode.desktop/drafts.sqlite` (`state`, `default.dat` / `settings.v3`). `setup.sh` deep-merges
`desktop.ui-settings.json` into it, preserving machine-specific keys such as `keybinds`, `workspaces.lastUsed`, and
window state. The app must be closed while this runs; the script backs up the database to
`~/.config/opencode-backups/<timestamp>/desktop-drafts.sqlite` and exits with a warning if the desktop is running and
needs changes. Restart the desktop app after running `setup.sh` to see the new appearance/layout.

Options: `--dry-run`, `--uninstall`, `--no-desktop`.

## Per-machine (not synced)

- `~/.config/opencode/service.json`
- `~/.config/opencode/opencode.json(c)`, `package.json`, `node_modules/`
- `~/.local/share/opencode/` (`opencode.db`, logs, snapshots, shell)
- `~/.config/ai.opencode.desktop/` other than merged keys in `opencode.settings` and `drafts.sqlite` (`window-state-*.json`, caches, Cookies, drafts/documents in other tables)
- Credentials: `opencode auth login` or `opencode auth import < auth.json`
- Plugins: `opencode plugin add <name>`

## Contents

- `cli.json` — TUI + Desktop appearance/UX (theme, diffs, session, animations, tabs, scroll, prompt, attention, terminal)
- `AGENTS.md` — global token-discipline and clarify-before-acting instructions
- `skills/` — `repo-docs`, `wrap`, `unslop` (CC-BY-4.0, Damir Sokolovsky)
- `commands/wrap.md` — `/wrap` slash command
- `desktop.settings.json` — desktop appearance subset (`opencode.settings`)
- `desktop.ui-settings.json` — desktop UI/layout settings (`drafts.sqlite` `settings.v3`)
