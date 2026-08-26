# ADR-0007: Cross-vault flow: restate, never copy

**Date**: 2026-08-26
**Status**: accepted
**Deciders**: Nam Nguyen

## Context

ADR-0001 separates vaults, but real life does not. A colleague is also a friend;
a conference is both work travel and a personal trip; a technique learned at
work is worth remembering personally. Without a defined path, one of two things
happens: the separation is honoured and the personal vault loses genuinely
useful knowledge, or it is quietly violated by pasting a work paragraph into the
personal vault — where it is now outside the boundary, permanently, with no
marker saying so.

The second failure is the dangerous one, because it looks like it worked.

## Decision

Vaults never read each other and agents never copy text across the boundary.
Movement happens in one direction only, initiated by a human, as a *restatement*:
the human writes the generalised fact into the destination vault in their own
words, with no client names, no internal identifiers, and no verbatim source
text. Shared entities exist as two pages joined by a stable `id` in frontmatter,
not by a link one vault can follow into the other.

## Alternatives Considered

### Symlink or git-submodule shared entities between vaults
- **Pros**: one file, no duplication, no drift, edits appear in both places.
- **Cons**: a shared file is a hole in the boundary. Anything appended to it from the work side is instantly present in the personal vault, and `rg` in either vault reads it.
- **Why not**: reintroduces exactly the leak ADR-0001 exists to prevent, with a false sense of control.

### An agent-run "sanitiser" that redacts and copies automatically
- **Pros**: automated, no human step, keeps both vaults rich.
- **Cons**: redaction is a judgement call about what is confidential, made by the component least able to be held responsible for it. A missed identifier is an NDA breach that nobody reviewed.
- **Why not**: automating the boundary crossing removes the only reliable check — a human deciding this specific fact is safe to move.

### Strict isolation, no flow at all
- **Pros**: simplest possible rule, zero leak surface, nothing to get wrong.
- **Cons**: guarantees the workaround. People will paste, and an undocumented paste is worse than a documented restatement.
- **Why not**: rejected as unrealistic. A narrow, explicit, human-driven path is safer than a rule that gets bypassed.

## Consequences

### Positive
- The boundary has exactly one crossing, it requires a human, and it produces original wording — so verbatim confidential text cannot arrive by accident.
- Shared entities stay joined for humans (matching `id`) without any agent being able to traverse the join.
- The direction is auditable: personal-vault knowledge is either originally personal or deliberately restated, and `git log` shows a human author either way.

### Negative
- Manual, and therefore often skipped. Knowledge that should have moved sits in one vault.
- The two halves of a shared entity drift, and reconciling them is hand work.
- Restating well takes effort — the generalisation has to survive without the specifics that made it concrete.

### Risks
- **Restatement that is still identifying** — "the client who had the Q3 outage" names nobody and identifies one company. Mitigated only by judgement; the rule is to write what you would say publicly, not what you would say to a colleague.
- **Agents asked to help restate** — an agent inside the work vault may summarise, but the human carries the summary across by hand. No agent session ever has both vaults in context, which is the invariant that makes the rest of this hold.
