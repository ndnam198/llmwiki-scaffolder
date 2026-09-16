# ADR-0006: Skills installed globally, vault resolved from cwd

**Date**: 2026-08-26
**Status**: accepted
**Deciders**: Nam Nguyen

## Context

ADRs 0001–0005 are only real if the agent follows them, and the agent follows
what is in its context. That leaves a distribution problem: the rules must be
identical in every vault (or the vaults diverge), but the vault *identity* —
which one am I in, what may I write, where does this go — must differ per vault
and must be unambiguous before the first write.

Copying a skill pack into each vault guarantees drift: a fix lands in the work
vault, the personal vault keeps the old merge rule, and the two knowledge bases
slowly stop being the same system.

## Decision

Skills live once in this repository and are installed globally by symlink into
`~/.claude/skills/`. Vault identity is *not* in the skills — it is discovered at
runtime by walking up from the working directory to the nearest `.wiki.yml`
manifest. Every skill resolves the manifest before its first write and aborts if
there is none. Per-vault variation lives in the manifest and in that vault's own
`CLAUDE.md`, never in a forked copy of a skill.

The pack is split by loop stage — `sk-wiki-core`, `sk-wiki-capture`, `sk-wiki-graph-update`,
`sk-wiki-search`, `sk-wiki-brief`, `sk-wiki-enrich`, `sk-wiki-doctor` — with `sk-wiki-core`
holding the shared contract that the others reference.

## Alternatives Considered

### One monolithic `wiki` skill
- **Pros**: one file, no cross-references, nothing to keep consistent.
- **Cons**: every invocation loads capture rules, brief rules, merge rules, and OCR rules regardless of task — thousands of tokens of irrelevant instruction, which measurably degrades instruction-following.
- **Why not**: the stages have genuinely different risk profiles. Search is read-only; graph-update rewrites files. They should not share a trigger.

### Per-vault `.claude/skills/` copies
- **Pros**: a vault is fully self-contained and portable; per-vault customisation is trivial.
- **Cons**: N copies drift. Fixing a merge bug means remembering every vault.
- **Why not**: drift between vaults is the exact failure this architecture cannot tolerate — the whole point is that both vaults behave identically under different policy.

### Skills carry vault paths in their frontmatter/body
- **Pros**: no runtime resolution, no manifest, agent always knows the path.
- **Cons**: hardcodes machine layout into shared files; adding a vault edits the skill pack; a skill invoked from the wrong directory writes to the wrong vault with full confidence.
- **Why not**: makes the most dangerous possible error — writing work content into the personal vault — both easy and silent.

## Consequences

### Positive
- One place to fix a rule; every vault gets it on the next invocation with no sync step.
- Vault confusion is structurally hard: no manifest, no write. Wrong directory, hard abort.
- Stage-scoped skills keep loaded context small and let read-only work (`sk-wiki-search`) run without ever loading write instructions.
- New vaults cost one `.wiki.yml` and one `CLAUDE.md`; there is nothing to install per vault.

### Negative
- Symlinks are a setup step and a thing to explain, and they break if this repo moves.
- A vault checked out on a machine without the skill pack is inert — the data is fine and readable, but the automation is absent.
- Splitting into seven skills means seven descriptions to keep sharp; overlapping trigger conditions cause the wrong skill to fire.

### Risks
- **Skill drift from the ADRs** — the rules exist twice, in `docs/adr/` and in `SKILL.md` files. Mitigated by keeping the ADR as rationale and the skill as procedure, with each skill naming the ADR it implements, so a change to one has an obvious counterpart.
- **Manifest absent or malformed** — mitigated by `sk-wiki-doctor` validating the manifest and by every skill's hard-abort rule; failing loudly beats guessing a vault.
