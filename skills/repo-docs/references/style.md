# Repo doc style

Read this before creating or editing a repository doc. It describes how docs look, not what to write. A repo's own explicit style guide wins where it conflicts.

## Files and names

Use the conventional names where one exists: `README.md`, `CONTRIBUTING.md`, `AGENTS.md`, `CHANGELOG.md`. Topic docs live under `docs/<topic>.md`, lowercase and hyphenated (`docs/http-proxy.md`, `docs/backup-restore.md`), named for the outcome or subject, not the activity. No dates, no `Untitled`, no `notes` suffix.

No frontmatter unless the repo's docs tooling already uses it (e.g. a static site that requires `title`/`sidebar` fields).

## Body

Length is earned by steps, not by explanation. The terse docs are title, a bullet or two, a code block; the verbose ones are the failure mode: full of `---` separators and connective sentences.

- Every non-blank, non-code line is one of: a heading, a bullet, a command, a value, a table row, or a link. A paragraph is a smell.
- A one-line fix is a bullet and a code block. No introduction, no context, no "this guide covers".
- `##` headings are global themes (`## Client`, `## Server / containers`, `## Configure`); `---` on its own line separates global themes only (intro ↔ `## Client` ↔ `## Server / containers`). Never `---` between `###` subsections or before a Related line.
- `###` headings are one per tool or method (`### direnv`, `### environment.d`, `### wrapper`, `### docker compose`, `### kubernetes`), even when the section is a single command. The heading replaces the lead-in bullet — no "Per-project with direnv:" under `### direnv`.
- Reference doc shape: short why/tradeoff bullets before the first `---`, then `## Client` with `###` subsections, `---`, `## Server / containers` with `###` subsections, `- Related: [...]` at the end.
- Prerequisites as a short bullet list before the code block, not a sentence.
- Commands copy-pasteable, `<angle-bracket>` placeholders for per-machine values.
- Editing a config file: show the path and the exact content, never a description of it.
- Verification at the end, as a command or an expected output.
- Cut explanation, never specifics: exact paths, versions, flags, the literal error text, and what you tried that didn't work all stay. "This is especially useful when…" goes.

A README may open with the title and one line stating what the project is. Nothing else is prose: after that line the same rule applies — bullets, commands, tables, links.

Never in a doc: an opening sentence that restates the title, connective lines before a command ("Case-insensitive:"), `---` between subsections or before Related, bold-label lists (`**Pros:**`), prose restating the code above it, "why this works", alternatives considered, closing summaries, explanations of what a standard tool is, emoji, or caveats you never actually hit.

## Linking

Relative Markdown links between repo docs: `[deploy](docs/deploy.md)`, `[CONTRIBUTING](CONTRIBUTING.md)`. Plain Markdown links for the web. Anchor links for headings when one doc is long. No wiki-style `[[...]]` links.

Link a new `docs/` page from README so it is reachable. Referencing a page that doesn't exist yet is fine only when the user plans to add it; otherwise don't leave dead links.

## Language

Match the target doc or repo. English by default.

## Secrets

No secrets, passwords, tokens, private keys, or internal IPs copied out of a session that wasn't specifically about them. Docs use placeholders (`<token>`, `<host>`, `<password>`).
