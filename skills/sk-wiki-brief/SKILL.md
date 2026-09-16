---
name: sk-wiki-brief
description: Prepare a briefing for upcoming meetings by pulling the relevant people, projects, and open follow-ups from the wiki vault. Use for "morning brief", "what's on today", "prep me for this meeting", "who am I meeting", or before a call with someone. Stage 1 of the wiki loop; read-only.
---

# Wiki Brief

Context assembled ahead of the meeting, so the vault earns its keep before it is
queried. Read-only — briefing never writes.

Follow [`sk-wiki-core`](../sk-wiki-core/SKILL.md) for vault resolution.

## Procedure

1. **Resolve the vault.** Note its `class`: a work vault briefs work meetings.
   Do not go looking in the other vault for a missing attendee (ADR-0001).

2. **Get the schedule.** Calendar tool if one is connected; otherwise ask the
   user to paste the day, or read `## Follow-ups` from recent daily notes. If
   there is no schedule available, say so and brief on open follow-ups instead
   of inventing a day.

3. **Per meeting, resolve each attendee:**
   ```bash
   wiki-search -t person --json -k 2 "Jonathan Smith"
   ```
   Unknown attendee → say so plainly. That is useful signal, not a gap to paper
   over, and it is a candidate for a new page after the meeting.

4. **Open the day with what is outstanding:**
   ```bash
   wiki-todo                     # every open todo, oldest first
   wiki-digest                   # documents awaiting extraction or promotion
   ```
   A todo open more than a week is flagged. Surface those — an ageing todo is
   usually a decision the user is avoiding, and it is the most useful thing a
   brief can point at.

5. **Pull the thread for each attendee and topic:**
   ```bash
   wiki-search -s Timeline --expand -k 4 "atlas migration"
   wiki-todo -o "Jonathan Smith"      # open todos, oldest first, with age
   ```
   Aim at: last interaction and what came of it, open follow-ups either way,
   current state of shared projects, and any recorded contradiction or open
   question.

6. **Write the brief to the reply.** Do not create a file. If the user wants it
   saved, that is a capture into today's daily note under `## Captured`.

## Format

```markdown
## 10:00 — Atlas cutover sync
**With** [[Jonathan Smith]] (staff eng, Payments · tech lead [[Payments Gateway]])
**Last** 2026-08-19 — agreed region-by-region cutover [[Daily/2026-08-19]]
**Open**
- [ ] You owe him the rollback doc — 8 days
- [ ] He owes ATLAS-4417 owner confirmation
**Watch** Timeline records the Singapore blocker unresolved as of 2026-08-26
**Stale** His page last updated 2026-06-02 — team may have changed
```

Keep it scannable. This is read in the two minutes before a call.

## Rules

- **Cite everything.** Each line traceable to a page.
- **Flag staleness** rather than presenting an old note as current.
- **Surface open loops in both directions** — what they owe, what you owe. This
  is the single most valuable part of the brief.
- **Never invent history.** No vault record → "nothing recorded". An empty brief
  is an honest brief.
- **No speculation about people.** Report what the notes say, not what you infer
  about someone's motives or mood.
