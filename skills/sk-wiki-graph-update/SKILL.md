---
name: sk-wiki-graph-update
description: Promote facts from daily notes into entity pages - people, projects, teams, services - merging into the right sections with source backlinks. Use after capturing a meeting, or when the user says "update the wiki", "update the graph", "roll this into the notes", or "process today's notes". Stage 3 of the wiki loop; this is the only skill that rewrites entity pages.
---

# Wiki Graph Update

Reads raw capture, updates the entity graph. This is the **only** skill that
writes to entity pages, and the most dangerous one in the pack: it is where a
hallucination becomes a permanent, citable "fact". Follow
[`sk-wiki-core`](../sk-wiki-core/SKILL.md) §5 exactly.

## Procedure

1. **Resolve the vault.** No `.wiki.yml` → stop.

2. **Pick the source.** Default `Daily/<today>.md`; otherwise the file the user
   names, or everything `wiki-digest` reports as `EXTRACTED`:
   ```bash
   wiki-digest              # what is outstanding, and why
   ```
   Process one document at a time — a batch run that fails halfway leaves an
   ambiguous set of `digested:` markers. **Read each source in full.** Never work from a summary of it, including your
   own from earlier in the session.

3. **Enumerate touched entities** — every `[[link]]` plus every bare name the
   capture flagged as unresolved.

4. **Resolve each one before writing:**
   ```bash
   wiki-search -t person --json -k 3 "Jonathan Smith"
   ls "People/Jonathan Smith.md"
   ```
   - Exists → that is the target. Never make a second page.
   - Alias of an existing page → use that page, and add the new form to `aliases`.
   - Genuinely new person → **create it, don't ask**:
     `wiki-new person "Name" -a Alias` (add Slack ID and aliases when known).
   - Genuinely new anything else → ask before creating, unless the vault or
     Slack already makes it clear (`sk-wiki-core` §4). Give the name, type, and
     the line that motivates it. Vault clutter is cheap to create and expensive
     to clean.

5. **Extract claims per entity.** A claim is something the source *states*. For
   each, decide its section:

   | Goes in | What |
   |---|---|
   | `## Timeline` | dated events — decisions, changes, incidents |
   | `## Work` / `## Status` / `## Operations` | current state, ownership, what they are doing now |
   | `## Decisions` | a choice made, with its reason |
   | `## Context` / `## Profile` | durable traits — working style, timezone, history |
   | `## Links` | new relationships |

6. **Merge — read, check, append.** For each target page:
   - Read the whole page.
   - **Skip if the source is already cited in that section** — the capture has
     already been processed; appending again duplicates it.
   - Append inside the existing section. Do not rewrite the file, do not reorder
     sections, do not touch human-written lines.
   - **Every appended line carries its source backlink:**
     ```markdown
     - 2026-08-26 Owns the region-by-region cutover plan [[Daily/2026-08-26]]
     ```
   - Contradiction with an existing line → append the new dated line, leave the
     old one. Note the contradiction in your report. Do not silently reconcile.
   - Bump `updated:` to today.

7. **Todos are not automatically facts.** A daily note's `## Follow-ups` is
   mostly chores, and promoting them wholesale is the fastest way to fill the
   graph with noise. Promote a todo **only** if it names an entity **and** it
   records a commitment or an outcome:

   | Todo | Promote? |
   |---|---|
   | `- [ ] Book the Q4 planning room` | no — a chore, no entity, no durable signal |
   | `- [x] Send [[Jonathan Smith]] the rollback doc` | yes — a commitment, now discharged |
   | `- [ ] Chase [[Jonathan Smith]] on ATLAS-4417` | no — still open; it is already visible via `wiki-todo` |
   | `- [x] Agreed with [[Payments]] to defer the cutover` | yes — a decision, goes to `## Decisions` |

   Open todos need no promotion at all — `wiki-todo` derives them from `Daily/`
   on demand, so copying them into entity pages duplicates state that will drift.
   Promote the *completed* ones that changed something, and the outcome, not the
   task: "Sent the rollback doc" is the fact, not "had a task to send it".

8. **Mark the source digested.** Add `digested: <today>` to the frontmatter of
   whatever you processed — daily note, PDF sidecar, or loose `Inbox/` file —
   **even if you promoted nothing**. This is the one edit to a raw note that is
   permitted (`sk-wiki-core` §5), and without it `wiki-digest` cannot tell
   "reviewed, nothing to add" from "never processed".

   If the source is a sidecar with no frontmatter (a loose file someone
   dropped in), add the minimum required block first so it is markable and
   lintable; do not skip the marker because the file was untidy.

9. **Validate before committing.** Non-negotiable:
   ```bash
   wiki-lint -w
   ```
   Errors → fix them. Do not commit a vault that fails the lint.

10. **Commit** (`sk-wiki-core` §8), then **report**: pages updated, claims added per
   page, entities created, contradictions found, anything you declined to write.
   Tell the user to review with `git diff HEAD~1` — that is the approval gate
   (ADR-0005), and it only works if they know there is something to look at.

## The line you do not cross

**Every claim must be traceable to a line in the source.** If you cannot point
at the sentence that supports it, it does not go in the vault.

That means no:
- inference dressed as fact — "John owns this" because he talked about it most
- filler completing a pattern — a `## Context` line because the section is empty
- outside knowledge — anything from your own training, however true
- tidying prose into claims the source never made

An empty section is correct when there is nothing to say. Under-writing is
recoverable; a fabricated fact with a real-looking backlink is not, because next
month's retrieval will surface it and it will look exactly as trustworthy as the
real ones.

When a fact matters but the source is ambiguous, write the ambiguity:
`- 2026-08-26 Cutover owner unclear - John or Priya [[Daily/2026-08-26]]`
