# ADR-0002: Entity-first flat namespace over filing taxonomies

**Date**: 2026-08-26
**Status**: accepted
**Deciders**: Nam Nguyen

## Context

Human note systems (PARA, Zettelkasten folders, `Projects/2026/Q3/client-x/`)
optimise for a human deciding where a note *goes*. An agent has the opposite
problem: it needs to decide where a note *is*, before it has read anything. Deep
or semantic hierarchies force it to guess — is the note on a colleague under
`Areas/Team/`, `Projects/Migration/people/`, or `Resources/Contacts/`? Each wrong
guess is a directory listing, a failed glob, and a retry, and the agent will
eventually create a duplicate page in the wrong place rather than fail.

The write path is where this bites hardest. Retrieval can brute-force with
search; *updating* an existing entity requires resolving a name to exactly one
canonical path, deterministically, on the first attempt.

## Decision

Entities live in a flat, type-named directory at the vault root — `People/`,
`Teams/`, `Projects/`, `Services/`, `Companies/`, `Topics/` — one file per
entity, filename derived from the canonical name. Structure is expressed through
`[[wiki-links]]` and frontmatter fields, never through nesting. No subdirectories
inside entity directories.

## Alternatives Considered

### PARA (Projects / Areas / Resources / Archive)
- **Pros**: well-understood, good for human filing, natural lifecycle via Archive.
- **Cons**: category depends on *current relevance*, which changes. A project moving to Archive changes its path, breaking every link and every cached agent assumption.
- **Why not**: paths that move are a poor primary key. Lifecycle belongs in a `status:` field, not a directory.

### Nested by relationship (`Projects/Atlas/People/nam.md`)
- **Pros**: locality — everything about a project in one subtree.
- **Cons**: entities belong to several parents, so you pick one and duplicate or symlink the rest. Name resolution becomes a search problem again.
- **Why not**: the graph is not a tree, so encoding it as one loses edges.

### Fully flat, single directory, type in frontmatter only
- **Pros**: maximally simple path resolution.
- **Cons**: `rg` and `ls` lose the cheapest possible filter. Scoping a search to people means reading frontmatter of every file.
- **Why not**: type-named directories give a free, zero-cost index for the most common filter, at no cost in ambiguity.

## Consequences

### Positive
- Name → path is a pure function: `People/Jonathan Smith.md`. The agent constructs the path instead of searching for it.
- `rg --glob 'People/*.md'` is a type-scoped query with no index and no frontmatter parsing.
- Adding a relationship is appending a link, not moving a file. Links never break from re-filing because nothing is ever re-filed.
- Directory listing is a complete entity inventory — the agent can enumerate what exists before deciding to create.

### Negative
- Entity directories get large and visually flat. `People/` with 400 files is unpleasant to browse by hand.
- Rename is a real operation: the file moves and inbound `[[links]]` must be rewritten (`sk-wiki-doctor` handles this; doing it by hand is error-prone).
- Requires discipline about what *is* an entity. "Q3 planning" is not — it is a `Topics/` page or a meeting note, and letting it become a directory reintroduces the taxonomy.

### Risks
- **Namespace collisions** (two people named Nguyen Van A) — mitigated by ADR-0003's stable `id` field and disambiguated filenames; `sk-wiki-doctor` fails the lint on a collision rather than letting the agent pick.
- **Type sprawl** — every new top-level directory is a new thing the agent must learn. Adding one is an ADR-worthy change, not a casual `mkdir`.
