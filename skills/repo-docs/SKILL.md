---
name: repo-docs
description: Writes and rewrites repository documentation — README.md, CONTRIBUTING.md, AGENTS.md, docs pages, setup/install guides, configuration references — in a terse, command-first house style. Use whenever the user asks to write, add, update, rewrite, compress, de-AI, or clean up any Markdown documentation in a repo, including when they just say "add a README", "document this project", "write setup instructions", or "make the docs less wordy", even if they never use the word documentation.
---

# repo-docs

Turn a repo or a session into documentation someone can act on.

**Formatting source of truth: `references/style.md` in this skill.** Read it before writing anything. It describes how repo docs look, not what to write. If the repo already has an explicit doc style guide (a root `AGENTS.md`/`CONTRIBUTING.md` with formatting rules, or existing docs with a clear house style), follow the repo's rules where they conflict with this default and keep its vocabulary and tone. This skill only defines the workflow.

## 0. Resolve the target

- Scope is the repo or directory the user pointed at, or the current working directory. If it is a git repo, `git rev-parse --show-toplevel` gives the root. Do not write outside that scope.
- Before creating anything, list what docs already exist: root `*.md`, `docs/`, `CONTRIBUTING.md`, `AGENTS.md`, `.github/`, `CHANGELOG.md`.
- Read the nearest existing docs for terminology, heading style, and language.

## Two modes

**Write** (default) — create or extend a doc for new material. Steps 1–6 below.

**Rewrite** — the user names an existing doc and asks to rewrite, compress, de-AI, or clean it up. Same rules applied to an existing file; see *Rewriting* at the end.

If the request is ambiguous ("write up the deploy stuff" when a deploy doc already exists), prefer updating the existing doc over creating a near-duplicate.

## 1. Collect the actual payload

Do not improvise from the prompt alone. Check:

- the conversation: what was asked, decisions, constraints, failed attempts
- the repo: directory tree, manifests (`package.json`, `pyproject.toml`, `go.mod`, `Cargo.toml`, etc.), scripts, `Makefile`/`Taskfile`, Compose/Helm/Kubernetes files, Dockerfile, CI workflows, `.env.example`
- existing docs and code comments for real behavior, config keys, defaults
- commands that were actually run and verified, versus commands that were only written

Never invent a command, path, version, flag, env var, or default that did not appear in the repo or the session. If a command can be checked cheaply (`--help`, `--version`, reading a script), check it; mark anything unverified as untested rather than guessing. Don't run installs, destructive commands, or network deploy steps just to verify prose unless the user asked.

## 2. Pick the destination

| Material | Goes to |
| --- | --- |
| What the project is, install, run, configure, verify | root `README.md` |
| Contributor setup, PR/test expectations, coding rules | `CONTRIBUTING.md` or the existing contributor doc |
| Instructions for coding agents working in the repo | `AGENTS.md` / existing agent doc |
| Topic too big for README (deploy, config reference, architecture, troubleshooting) | `docs/<topic>.md`, linked from README |
| History of releases | existing `CHANGELOG.md` format, or leave alone if generated |

A feature usually needs both a README line and a topic doc only when the README would be bloated otherwise. Do not create a new doc when a section in an existing doc fits. A session that produced no durable facts produces no doc — say so rather than padding one out.

## 3. Check before writing

- Grep existing docs for the topic and its synonyms (and the heading names it would likely live under).
- If a doc already covers it: update or append a section instead of creating a near-duplicate. A near-duplicate is worse than a section.
- If the doc exists but is wrong or out of date, fix it and say what changed.
- Read the target doc before editing so the new text continues its tone, terminology, and language.

## 4. Write

Follow `references/style.md` for headings, `---`, bullets, code blocks, tables, commands, config, verification, and links.

For a README, keep only the sections that earn their place — typically what it is, requirements/install, run, configure, verify, related links. The title and a single one-line "what it is" are allowed; no second intro paragraph. A small repo README can be title + 2 bullets + 1 code block.

Don't add a table of contents, badges, screenshots, or "Features" marketing bullets unless the repo already uses them or the user asked.

## 5. Cut it before showing it

Draft generously, then delete. The default AI doc is three times longer than the thing it documents, and that is the failure this step exists to prevent.

- Delete the first paragraph if it restates the title or the one-line description.
- Delete every sentence with no command, path, version, flag, error string, config key, or decision in it.
- Delete any heading whose section is only explanation.
- Delete the sentence that restates the code block above it.
- Delete caveats and alternatives that never actually came up.
- Delete bold-label lists (`**Pros:**`, `**Note:**`).
- Do not add formatting `references/style.md` doesn't ask for.
- Delete closing summaries, "why this works", emoji, and explanations of what a standard tool is.

Cutting explanation is not the same as cutting specifics. Keep the ugly exact details — the path that differs on this machine, the version that mattered, the literal error, the thing that failed first, the exact config snippet. Those are what make the doc actionable; the prose around them isn't.

If the doc is longer than the procedure, the doc is wrong. Check the result against `references/style.md` before showing it.

## 6. Show, then save

Present the exact doc text (or the diff for an edit) and the list of files to be written before writing them, unless the user's invocation already said to just do it. Then write, and report the changed paths.

Do not run `git add`/`git commit` unless the user explicitly asks.

## Guards

- No secrets, passwords, tokens, private keys, internal IPs, or credentials in docs. Use `<angle-bracket>` placeholders; never copy real values from `.env` or session output into a doc.
- No emoji, no summary paragraphs, no bold-label bullet lists.
- Match the language of the target doc and repo (`AGENTS.md` default: English).
- Leave alone: `LICENSE`, vendored dependencies, lockfiles, and generated docs (API references generated from code, release-tool changelogs, generated config references) unless the user specifically asks.
- If a target file has uncommitted changes from the user, stop and ask before overwriting.
- If the repo isn't a git repo, use file mtimes and the conversation instead of a diff.
- When the user edits a doc mid-flight, treat their edit as the example and apply the same pattern to the rest instead of reverting it.

## Rewriting an existing doc

Same rules, applied to a file that already exists. The content is the payload; the shape is wrong.

1. **Don't touch it if it's dirty.** `git status --short -- <path>` must be empty and `git log -1 --format=%h -- <path>` must show it is committed. If not, stop and ask.
2. **Inventory the payload first**, before writing anything: list every command, path, filename, version, flag, error string, config value, env var, and stated constraint in the doc. Count them. That list is the acceptance test.
3. **Rebuild around the payload** in the shape `references/style.md` defines. Reference material becomes a table of goal → command. Procedures become short bullets with code blocks. Kill essay skeletons — `# The Problem`, `# Why It Happened`, `# What Is a <thing>`, `# Debugging journey`, `# Notes & caveats`, disclaimers, "1. The problem, in one paragraph".
4. **Keep failure history only where it pays forward.** "The client retries 3s after launch and again at ~1min" is a gotcha; "then I tried renaming the binary and it didn't work and I was confused" is a diary. Compress to the fact and the consequence.
5. **Verify nothing was lost.** Diff the fenced code before and after: every command in the old doc exists in the new one unless two were duplicates of each other. If a command vanished, put it back.
6. **Report before/after line counts and what you cut**, not the whole doc. Then write.

Never rewrite: generated docs, vendored files, `LICENSE`, or changelogs maintained by release tooling.

When the doc is worth keeping as-is and only the formatting/frontmatter/section shape is off in a couple of places, fix those and say so — don't perform a rewrite nobody asked for.
