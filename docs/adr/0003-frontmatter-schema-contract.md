# ADR-0003: Frontmatter + fixed H2 sections as the machine contract

**Date**: 2026-08-26
**Status**: accepted
**Deciders**: Nam Nguyen

## Context

An agent reading a free-form note must parse prose to answer "what is this
person's current team?" — costing a full-file read and a judgement call, both of
which vary run to run. An agent *writing* to a free-form note has a worse
problem: it must decide where the new fact goes, and with no fixed structure it
appends to the end, duplicates a fact already stated three paragraphs up, or
rewrites the whole file and destroys hand-written nuance.

Name resolution is the other half. Real conversation says "John", "JS", "Smith
san"; the vault says `Jonathan Smith`. Without a declared alias table the agent
either fails to find the page or creates `People/John.md` next to
`People/Jonathan Smith.md`.

## Decision

Every entity page carries YAML frontmatter with a required core — `id`, `type`,
`name`, `aliases`, `updated` — and a fixed, type-specific set of H2 sections in a
fixed order. Structured facts live in frontmatter; narrative lives under a known
H2. `bin/wiki-lint` enforces both, and a page that fails the lint is a bug.

## Alternatives Considered

### Free-form Markdown, agent infers structure
- **Pros**: zero friction to write; humans like it; no schema to maintain.
- **Cons**: every read is a full-file read plus inference. Every write is a merge with no anchor. Non-deterministic across runs.
- **Why not**: makes the write path (ADR-0005) unimplementable — there is nothing to merge *into*.

### Frontmatter only, no section discipline
- **Pros**: structured facts are cheap to query; body stays free.
- **Cons**: narrative is the bulk of the value ("why this project stalled") and it becomes an unsearchable blob. Section-scoped retrieval (ADR-0004) has nothing to scope to.
- **Why not**: half the contract gets you half the benefit and all of the maintenance.

### A real database (SQLite) with Markdown as an export
- **Pros**: actual schema enforcement, real queries, referential integrity.
- **Cons**: the file is no longer the source of truth. Hand-editing, `git diff`, Obsidian, and `rg` all stop working, and the agent needs a query API instead of the file tools it already has.
- **Why not**: plain files *are* the feature — human-editable, diffable, greppable, and readable by any tool for the next twenty years. We accept weaker enforcement for that.

## Consequences

### Positive
- `aliases` makes name resolution a lookup instead of a guess — "ask John about it" resolves to `[[Jonathan Smith]]` deterministically.
- Fixed H2s give the write path an idempotent target: a new decision appends under `## Timeline`, and re-running the same capture does not duplicate it.
- Section-scoped retrieval returns 15 relevant lines instead of a 400-line page, which is the difference between a cheap query and a context-blowing one.
- `updated` and `id` make staleness and identity machine-checkable; `sk-wiki-doctor` can report the whole vault's health without an LLM.

### Negative
- Schema changes are migrations. Adding a required field means touching every existing page.
- Hand-written pages need the lint to stay honest; without running it, drift is invisible until an agent silently mis-parses.
- YAML is a poor schema language — no types, no required-field enforcement, and it will happily parse `aliases: John` (a string) where a list was meant. The linter must catch what YAML will not.

### Risks
- **Schema ossification** — a schema too strict to express reality gets bypassed. Mitigated by keeping the required core small (five fields) and letting each type add optional fields freely.
- **Lint not run** — mitigated by wiring `bin/wiki-lint` into a pre-commit hook in each vault, so a malformed page cannot be committed.
