---
name: wrap
description: Writes an end-of-session wrap-up into the user's Obsidian vault — resolved at runtime from Obsidian's own vault registry, not a fixed path — and rewrites existing notes into the vault's house style: reproduction steps become a note in Files/Notes, decisions and state get appended to the relevant project note. Use when the user runs /wrap, asks to save/write down what this session did or how to reproduce it, or asks to rewrite, compress, retag, de-AI or clean up an existing note in the vault.
---

# wrap

Turn the session that just ended into vault notes that the future-you can act on.

**Formatting source of truth: `AGENTS.md` at the vault root.** Resolve the vault first (step 0), then read its `AGENTS.md` and follow it for layout, frontmatter, tags/aliases, filenames, headings, `---`, linking, and language. If that file does not exist, stop and ask — do not guess the vault conventions. This skill only defines the workflow.

## 0. Resolve the vault

Never hardcode a vault path or assume it sits in `~`. Obsidian records every vault it has opened:

| Platform | Registry |
| --- | --- |
| Linux | `~/.config/obsidian/obsidian.json` |
| macOS | `~/Library/Application Support/obsidian/obsidian.json` |
| Windows | `%APPDATA%\obsidian\obsidian.json` |

- Shape: `{"vaults":{"<id>":{"path":"<dir>","ts":<epoch ms>,"open":true}}}`.
- Take the entry with `"open": true`. If several are open or none is, take the highest `ts`; if that is still ambiguous, ask.
- Registry missing or empty: search `~` and `~/Documents` for directories containing `.obsidian/`, and prefer the one with a root `AGENTS.md`. Ask if more than one candidate qualifies.
- Never create the vault directory or its `AGENTS.md`, and never write into a second vault because the first was unreachable.
- Every vault-relative path below — `Files/Notes/`, `Projects/`, `Areas/`, `Clippings/`, `Archive/` — is relative to that resolved root.

## Two modes

**Wrap** (default) — the session goes into the vault. Steps 1–7 below.

**Rewrite** — the user names an existing note and asks to rewrite, compress, retag or clean it up. Then the same rules apply to an existing file instead of a new one; see *Rewriting* at the end.

If the request is ambiguous ("wrap the find note"), prefer rewrite when a note is named and the session produced no new material, and wrap when the session did.

## 1. Collect what actually happened

Do not improvise from memory of the conversation alone. Check:

- the conversation: decisions, dead ends, why something was rejected
- `git status --short` and `git diff` in the session's working directory (uncommitted work is usually the real content)
- files created or edited this session
- commands that were run and verified, versus commands that were only written

Mark anything untested as untested. Never invent a command, path, or version that did not appear in the session or in the code.

## 2. Split the material

Classify each fact, then decide destinations:

| Material | Goes to |
| --- | --- |
| Commands, configs, installs, fixes, reproduction steps | new note in `Files/Notes/` |
| What was built, decisions and their reasons, current state, next steps | append to `Projects/<name>/` |
| Project background that a newcomer needs | `Projects/<name>/Context.md` |
| Instructions for agents working in that project | `Projects/<name>/AGENTS.md` |

A session usually produces both. A session that is only "we talked about it" produces no `Files/Notes` note — say so rather than padding one out.

## 3. Check before writing

- Glob/grep `Files/Notes/` and `Projects/` for the same topic, including the `aliases` the new note would get.
- If a note already covers this: append a section to it instead of creating a near-duplicate. A near-duplicate is worse than a section.
- If the note exists but is wrong or out of date, fix it and say what you changed.
- Read the target project's note before appending so the new section continues the existing tone and language.

## 4. Tags and aliases are your job, not the user's

Never ask which tags or aliases to use, and never leave them empty for the user to fill in. Derive them per `AGENTS.md`, and show the result as one line (`tags: linux, docker · aliases: docker proxy, http proxy`) so it's cheap to veto before the file lands. If you're appending to a note with missing/empty frontmatter, backfill tags and aliases then too.

## 5. Write

Follow `AGENTS.md` for note shape (`##` global themes, `###` per tool/method, `---` between global themes only, reference notes, frontmatter). Name the note for the outcome.

**Project append** — a dated section at the end of the relevant note:

```md
## 2026-12-14 — short title of what changed

- what changed and why
- gotcha that cost time
- what's left

Repro: [[name of the Files/Notes note]]
```

Drop the `Repro:` line when there is no such note.

Link the two directions: the new note links back to the project, the project section links to the new note.

## 6. Cut it before showing it

Draft generously, then delete. The default AI note is three times longer than the thing it documents, and that is the failure this step exists to prevent.

- Delete the first paragraph. It almost always sets context that the filename already gave.
- Delete every sentence with no command, path, version, flag, error string, or decision in it.
- Delete any heading whose section is only explanation.
- Delete the sentence that restates the code block above it.
- Delete caveats and alternatives that never came up in this session.
- Delete bold-label lists.
- Do not add formatting `AGENTS.md` doesn't ask for, and keep the separators it does allow only where it allows them.

Then check the result against the note shape in `AGENTS.md`. If the note is longer than the procedure, the note is wrong.

Cutting explanation is not the same as cutting specifics. Keep the ugly exact details — the path that differs on this machine, the version that mattered, the literal error, the thing that failed first. Those are what make it reproducible; the prose around them isn't.

## 7. Show, then save

Present the exact note text and the list of files to be written before writing them, unless the user's invocation already said to just do it. Then write, and report the changed paths.

Do not run `git add`/`git commit` — Obsidian Git handles the vault.

## Guards

- No secrets, passwords, tokens, or internal IPs copied out of a session that wasn't specifically about them.
- No emoji, no "🚀", no summary paragraphs, no bold-label bullet lists.
- Match the language of the target note.
- If the session's working directory isn't a git repo, use file mtimes and the conversation instead of a diff.
- If the vault has uncommitted changes from the user in the same files, stop and ask before overwriting.
- When the user edits a note mid-flight, treat their edit as the example and apply the same pattern to the rest of the note instead of reverting it.

## Rewriting an existing note

Same rules, applied to a file that already exists. The note's content is the payload; the shape is wrong.

1. **Don't touch it if it's dirty.** `git status --short <path>` must be empty and `git log -1 --format=%h -- <path>` must show it's committed. If not, stop and ask.
2. **Inventory the payload first**, before writing anything: list every command, path, filename, version, flag, error string, config value, and stated constraint in the note. Count them. That list is the acceptance test.
3. **Rebuild around the payload** in the shape `AGENTS.md` defines. Reference material becomes a table of goal → command. Procedures become short bullets with code blocks. Kill essay skeletons — `# The Problem`, `# Why It Happened`, `# What Is a <thing>`, `# Debugging journey`, `# Notes & caveats`, disclaimers, "1. The problem, in one paragraph".
4. **Keep failure history only where it pays forward.** "Denuvo checks 3s after launch and again at ~1min" is a gotcha; "then I tried renaming the dll and it didn't work and I was confused" is a diary. Compress to the fact and the consequence.
5. **Verify nothing was lost.** Diff the fenced code before and after: every command in the old note exists in the new one, unless two were duplicates of each other. If a command vanished, put it back.
6. **Frontmatter** stays unless it's missing or empty — then add tags and aliases per `AGENTS.md`.
7. **Report before/after line counts and what you cut**, not the whole note. Then write.

Never rewrite: anything under `Clippings/`, notes tagged `clippings` (they're the raw record of an outside conversation), `Files/Attachments/`, Excalidraw drawings, journal entries in `Areas/`, or notes whose code blocks are `dataviewjs`/`dataview`/`kanban` doing real work.

When the note is worth keeping as-is and only the tags are wrong, fix the tags and say so — don't perform a rewrite nobody asked for.
