# ADR-0001: One vault per trust domain, physically separated

**Date**: 2026-08-26
**Status**: accepted
**Deciders**: Nam Nguyen

## Context

An agent-maintained knowledge base accumulates whatever you feed it: client
meeting transcripts, internal architecture, compensation talk, medical notes,
family logistics. Work material is under NDA and personal material is not, but a
retrieval layer cannot tell them apart — it matches tokens. Given one corpus, a
question about a client will happily pull a personal note into the same request,
and a personal question will pull client names. Retrieval quality degrades too:
every BM25 query scores against a larger, more heterogeneous corpus, and 1-hop
link expansion (ADR-0004) crosses into domains that were never relevant.

## Decision

One vault per trust domain. Each vault is its own directory tree, its own git
repository, its own remote, and carries a `.wiki.yml` manifest at its root
declaring `id`, `class`, and egress policy. An agent session resolves exactly
one vault from its working directory and never opens a second.

## Alternatives Considered

### Single vault, `visibility:` frontmatter tag
- **Pros**: one place to look; entities that span both domains exist once; trivial to set up.
- **Cons**: enforcement is advisory — every retrieval path must remember to filter, and one unfiltered `rg` undoes it. The corpus stays large.
- **Why not**: a filter you must remember to apply is not a boundary. The failure is silent and the blast radius is an NDA.

### Single vault, directory-level filesystem permissions
- **Pros**: real OS enforcement, one repo.
- **Cons**: the agent runs as you, with your uid. Permissions that stop the agent also stop you.
- **Why not**: does not defend against the actual threat, which is *your own* agent over-retrieving.

### Separate vaults, shared parent directory
- **Pros**: cheap to set up, still separate trees.
- **Cons**: a session started at the parent can glob both; one careless `git add` mixes remotes.
- **Why not**: kept as the *layout*, rejected as the *boundary* — hence separate git repos and separate remotes, not just separate folders.

## Consequences

### Positive
- A leak requires crossing a filesystem boundary *and* a repository boundary, not forgetting a flag.
- Each vault indexes and searches independently; a 3k-note work vault does not slow personal queries.
- Backup, retention, encryption, and sync are per-vault policy. The work vault can sync to a company-approved remote; the personal one need not sync at all.
- The work vault is surrenderable — it can be handed to an employer or wiped on offboarding without touching anything personal.

### Negative
- Entities that genuinely span domains (a colleague who is also a friend) exist twice, and the two pages drift.
- Cross-domain questions ("did I meet this person through work or through climbing?") need two sessions and a human to join the answer.
- More setup, more manifests, more repos to keep current.

### Risks
- **Duplicate-entity drift** — mitigated by ADR-0007: the two pages link by stable `id`, and only non-sensitive facts are restated across the boundary.
- **Manifest treated as security** — it is not. `.wiki.yml` is an agent-facing guardrail that makes the correct behaviour obvious and the incorrect behaviour explicit. The real boundary is the separate tree and remote. Do not add a policy field and believe it enforces anything.
