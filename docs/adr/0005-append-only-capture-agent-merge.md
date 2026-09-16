# ADR-0005: Append-only capture, agent-merged entity pages

**Date**: 2026-08-26
**Status**: accepted
**Deciders**: Nam Nguyen

## Context

The value of this system comes from an agent writing to it unattended — a
transcript arrives, entity pages update, and tomorrow's brief reflects it. That
also makes it the most dangerous part. An agent rewriting an entity page can
delete a hand-written paragraph, restate yesterday's fact as if new, or
hallucinate a decision that was never made and then cite it forever, because
next week's retrieval cannot distinguish a real note from a fabricated one.

Running the same capture twice must not double the vault. And when something
does go wrong, there must be a way to see exactly what the agent changed and
undo it.

## Decision

Two classes of file with different rules. **Raw capture is append-only and
immutable**: transcripts and notes land in `Daily/YYYY-MM-DD.md` and `Inbox/`
and are never edited by an agent afterwards. **Entity pages are derived** and
may be rewritten by the agent, but only by merging into the H2 sections defined
in ADR-0003, and every derived claim carries a `[[Daily/YYYY-MM-DD]]`
backlink to the raw capture it came from. Git is the review surface and the
undo: agents commit, humans read `git diff`.

The loop runs in four stages, each a separate skill (ADR-0006) — brief, capture,
graph-update, enrich — so a failure in one does not corrupt the others.

## Alternatives Considered

### Agent edits entity pages directly, no raw layer
- **Pros**: one write instead of two; no duplication between daily note and entity page.
- **Cons**: the original wording is gone. When a derived claim looks wrong there is nothing to check it against, and a bad merge is unrecoverable except from git.
- **Why not**: destroys provenance, which is the only defence against an agent's own errors compounding.

### Raw capture only, derive entity views at query time
- **Pros**: single source of truth, no merge step, no staleness, no duplication.
- **Cons**: every question about a person re-reads and re-summarises months of daily notes — expensive, slow, and inconsistent between runs. There is no stable page for a human to correct.
- **Why not**: the entity page *is* the cache that makes retrieval affordable, and the artefact a human can edit.

### Append-only entity pages (never rewrite, only append)
- **Pros**: trivially safe, perfect history, no merge logic at all.
- **Cons**: pages grow without bound and contradict themselves. "Current team" appears eleven times with different answers and the reader must date-sort by hand.
- **Why not**: pushes the merge cost onto every future read instead of paying it once at write time.

### Full human approval gate on every agent write
- **Pros**: no bad write ever lands.
- **Cons**: destroys the unattended property; a system needing approval per note gets abandoned in a week.
- **Why not**: git *is* the gate, applied after the fact. The agent commits to a branch or leaves changes staged, and review is a batched `git diff` at whatever cadence suits — not a modal prompt per fact.

## Consequences

### Positive
- Every derived fact is traceable to a raw capture in one hop. A suspicious line links to the transcript that produced it.
- Re-running a capture is idempotent: the merge targets a known section and dedupes by source backlink, so nothing doubles.
- `git diff` shows precisely what the agent changed, in prose a human can read, with no special tooling.
- Hand-written content survives, because merge rules append within sections rather than regenerating pages.
- Stage separation means a failed enrichment leaves the graph untouched; stages are independently re-runnable.

### Negative
- The same fact exists twice, in the daily note and the entity page. That redundancy is deliberate and costs disk and some search noise.
- Merge rules are the most complex part of the system and the most likely to have bugs.
- Requires git discipline. A vault that is never committed loses the undo and the review surface, and the whole safety argument collapses.

### Risks
- **Hallucinated facts entering the graph** — mitigated by the backlink requirement: a claim with no source link is a lint error, and `sk-wiki-doctor` reports unsourced claims in derived sections.
- **Silent overwrite of hand-written text** — mitigated by merge-within-section rules plus the pre-commit lint; git reflog is the last resort.
- **Unreviewed commits piling up** — mitigated by keeping agent commits clearly marked, so `git log --author` separates agent writes from human ones.
