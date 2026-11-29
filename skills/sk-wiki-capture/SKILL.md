---
name: sk-wiki-capture
description: Ingest raw material - meeting transcripts, call notes, voice memos, pasted threads, scratch notes - into today's daily note in the current wiki vault. Use when the user says "capture this", "log this meeting", "add to my notes", "here's the transcript", or pastes raw meeting content. Stage 2 of the wiki loop; it writes raw capture only and never touches entity pages.
---

# Wiki Capture

Raw material in, faithful daily note out. This skill is deliberately **dumb about
meaning** — it preserves what was said. Turning it into knowledge is
`sk-wiki-graph-update`'s job, and keeping the two separate is what makes the raw
layer trustworthy (ADR-0005).

Follow [`sk-wiki-core`](../sk-wiki-core/SKILL.md) for vault resolution and write safety.

## Procedure

1. **Resolve the vault.** No `.wiki.yml` → stop. Confirm the vault `class` with
   the user if the material looks like it belongs to the other one — work
   content in a personal vault is the failure mode of ADR-0001, and it is
   permanent once written.

2. **Open today's daily note.** `Daily/YYYY-MM-DD.md`. Create with
   `wiki-new daily` if absent. Use the date the material is *about* if it is not
   today, and say which file you used.

3. **Append — never edit.** Add a new block under `## Meetings` (for anything
   with attendees) or `## Captured` (everything else):

   ```markdown
   ### 10:00 Atlas cutover sync
   Attendees: [[Jonathan Smith]], [[Priya Raman]]
   Source: transcript, pasted 2026-08-26

   John pushed for region-by-region cutover instead of big bang. ATLAS-4417
   blocks Singapore. Rollback plan stays per region.
   ```

4. **Link every entity you can resolve.** Search aliases before deciding a page
   is missing:

   ```bash
   wiki-search -t person --json -k 3 "John"
   ```

   - Resolved → link it `[[Jonathan Smith]]`.
   - Genuinely new → leave it as **bare text** and list it under "New entities"
     in your reply. Do **not** create the page here; creation is
     `sk-wiki-graph-update`'s call, made once, with context.
   - Ambiguous → settle it from the vault and Slack first; fix obvious
     transcript slips. Still unsure → link nothing, ask (`sk-wiki-core` §4).

5. **Extract action items** into `## Follow-ups` as unchecked boxes, one per
   line, each naming its owner as a link:
   ```markdown
   - [ ] [[Jonathan Smith]] confirm ATLAS-4417 owner
   ```
   Link the owner even when it is the user — `wiki-todo -o <name>` filters on
   those links, and an unowned todo is invisible to that filter.

   **Closing a todo** is the one edit permitted to a raw note: flip `- [ ]` to
   `- [x]` **in the note where it was written**, leaving the text unchanged.
   Never re-type it into today's note and never delete it — todos are not
   copied forward, they are derived by `wiki-todo` from wherever they live.
   To find one: `wiki-todo -o "John"`.

6. **Commit** with the marker from `sk-wiki-core` §8.

7. **Report**: the file written, entities linked, entities unresolved, follow-ups
   found. Then offer to run `sk-wiki-graph-update` — do not run it automatically.

## Fidelity rules

- **Compress, do not interpret.** Cutting filler and repetition is fine. Deciding
  what a disagreement "really meant" is not.
- **Keep disagreement.** If two people contradicted each other, both positions go
  in. A transcript flattened to consensus is a false record.
- **Typed beats transcript.** When Slack or chat disagrees with auto-generated
  meeting notes (e.g. Gemini), use the typed figure and note the other as
  superseded. Don't ask.
- **Preserve identifiers verbatim** — ticket keys, service names, numbers, dates.
  These carry the retrieval weight (ADR-0004) and a paraphrase destroys them.
- **Mark uncertainty inline**: `(unclear on the recording)`, `(name not caught)`.
- **Never invent attendees, times, or outcomes.** If the source does not say who
  attended, write `Attendees: not recorded`.
- If material is long, capture it in full. Do not summarise to save tokens — the
  daily note is the thing the entity pages will be checked against.

## Refuse to capture

- Into a vault whose `class` contradicts the material, until the user confirms.
- Credentials, API keys, or passwords found in pasted content — flag and skip
  the line. A vault is plaintext and often synced.
- Anything the user marked off the record.
