# ADR-0004: Lexical-first hybrid retrieval, no vector database

**Date**: 2026-08-26
**Status**: accepted
**Deciders**: Nam Nguyen

## Context

The obvious way to make notes agent-queryable is to embed them into a vector
store and do semantic search. That imports a real system: an embedding model, a
database, a chunking strategy, and a re-index pipeline that must run on every
edit or the index silently goes stale — which is worse than no index, because
the agent trusts it.

The queries this vault actually receives are mostly lexical. "What did we decide
about the Atlas migration?" "Who is on the payments team?" "Find the ticket ID."
Names, project codenames, service names, and ticket keys are *exactly* the terms
where embeddings underperform — a rare token carries enormous signal, and
cosine similarity dilutes it. Meanwhile the vault has a structure that a vector
store throws away: typed directories (ADR-0002), fixed sections (ADR-0003), and
an explicit `[[link]]` graph.

## Decision

Retrieval is lexical-first and runs directly on the `.md` files with no
persistent index required. Four layers, applied in order, all in
`bin/wiki-search`: BM25 scoring over the raw files; header-scoped extraction so
hits return their section, not the whole page; type-scoped globbing for filtered
queries; and 1-hop `[[link]]` expansion from the top hits. Semantic search is an
optional add-on (`qmd`), never a dependency.

## Alternatives Considered

### Vector database (Chroma / LanceDB / pgvector) with a local embedding model
- **Pros**: genuine conceptual recall; finds "the thing about slow deploys" when the note says "pipeline latency".
- **Cons**: a stale index is a lying index. Re-embedding on every edit means a daemon. Rare tokens — the majority of real queries — retrieve *worse*. Chunking discards the section structure we deliberately built.
- **Why not**: the failure mode is silent and the queries it wins are the minority. Kept as an optional layer for the conceptual minority, not the substrate.

### Ripgrep alone, no scoring
- **Pros**: zero code, instant, already installed, no index at all.
- **Cons**: no ranking. A query hitting 60 files returns 60 files in path order, and the agent reads them all or picks arbitrarily.
- **Why not**: `rg` is the right *primitive* and the wrong *interface*. We use it underneath, wrapped in scoring. It remains the escape hatch for exact-string work.

### Full-text index (SQLite FTS5, Tantivy)
- **Pros**: proper BM25, fast on large corpora, mature.
- **Cons**: an index file to build, invalidate, and keep in sync — the same staleness problem as vectors, in a smaller package. Only pays off past corpus sizes a personal vault will not reach for years.
- **Why not**: at a few thousand notes, scoring on the fly is fast enough (tens of ms) and cannot go stale. Revisit if a vault passes ~20k notes.

## Consequences

### Positive
- Zero index means zero staleness. A note is searchable the instant it is saved, including uncommitted edits.
- Exact identifiers — `ATLAS-4417`, `payments-gateway`, a person's name — rank first, which is what the write path needs to resolve entities correctly.
- Section-scoped results cut retrieved tokens by roughly an order of magnitude versus whole-file reads, which is what makes a large vault usable inside a context window.
- Graph expansion recovers most of what semantic search would have given: the note you wanted is usually one link from the note you found.
- No embedding model means nothing leaves the machine, and no GPU, daemon, or Python environment is required.

### Negative
- Genuine paraphrase queries miss. "Notes on team morale" will not find a page that only says "retention risk" unless a shared term appears.
- Scoring cost is linear in corpus size — fine at 5k files, and it will get slower.
- Vocabulary discipline moves onto the human and the capture skill: `aliases` and consistent terminology carry the recall that embeddings would otherwise have provided.

### Risks
- **Silent recall failure** — the agent finds nothing and confidently answers from parametric memory instead. Mitigated by `wiki-search` reporting the query, the corpus size, and an explicit "0 hits" that the skills are instructed to surface rather than paper over.
- **Linear scan outgrowing the vault** — mitigated by the layered design: `qmd` or FTS5 can be dropped in behind the same `bin/wiki-search` interface without touching a single skill.
