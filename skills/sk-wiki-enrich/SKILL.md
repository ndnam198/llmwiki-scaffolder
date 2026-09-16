---
name: sk-wiki-enrich
description: Convert PDFs, images, screenshots, and scanned documents in the vault Inbox into searchable structured Markdown. Use for "process my inbox", "extract this PDF", "OCR these screenshots", or when a binary lands in the vault that lexical search cannot read. Stage 4 of the wiki loop.
---

# Wiki Enrich

Binaries are invisible to lexical search (ADR-0004) — a PDF in the vault is a
file that scores zero on every query. This skill turns them into text that ranks.

Follow [`sk-wiki-core`](../sk-wiki-core/SKILL.md) for vault resolution and write safety.

## Procedure

1. **Resolve the vault.** No `.wiki.yml` → stop.

2. **Find unprocessed binaries.**
   ```bash
   wiki-digest        # anything marked RAW needs extraction
   ```
   `RAW` means no text exists for it yet. Skip anything already `EXTRACTED` or
   `DIGESTED` unless the user asks for a redo.

3. **Extract, by type:**

   **Text-layer PDF** — try text extraction first, it is exact and cheap:
   ```bash
   pdftotext -layout "Inbox/spec.pdf" - | head -100
   ```
   Empty or garbage output means a scanned PDF; fall through to OCR.

   **Scanned PDF or image:**
   ```bash
   tesseract "Inbox/whiteboard.png" - --psm 3 2>/dev/null
   ```

   **Screenshot of a UI, diagram, or handwriting** — read it directly with the
   Read tool. Vision handles layout, diagrams, and handwriting that OCR mangles.
   Prefer this when the content is visual rather than a page of prose.

4. **Write a sidecar** next to the source, `<name>.md`, as a `topic` page:
   ```markdown
   ---
   id: topic-atlas-cutover-spec
   type: topic
   name: Atlas Cutover Spec
   aliases: []
   updated: 2026-08-26
   source: Inbox/atlas-cutover-spec.pdf
   extraction: pdftotext
   ---

   ## Summary
   One paragraph: what this document is and why it is in the vault.

   ## Notes
   [extracted text, structure preserved]

   ## Timeline

   ## Links
   - [[Atlas Migration]]
   ```
   Keep the original binary. The sidecar is derived, the binary is the source.

   **`source:` is mandatory** — the vault-relative path of the binary. It is
   what lets `wiki-digest` see the binary as extracted; omit it and every
   future sweep re-extracts the same file.

   **Do not set `digested:`.** Extraction is not digestion: the text is
   searchable now, but its facts are not in the graph until
   `sk-wiki-graph-update` promotes them and sets that marker.

5. **Link it into the graph.** Add `[[links]]` under `## Links` to entities the
   document mentions, resolving each with `wiki-search` first. This is what makes
   the document reachable by expansion rather than only by exact keyword.

6. **Validate and commit.** `wiki-lint -w`, then commit per `sk-wiki-core` §8.

7. **Report**: files processed, method used for each, files skipped and why,
   anything that failed extraction.

## Extraction honesty

- **Mark the method** in `extraction:` — `pdftotext`, `tesseract`, `vision`.
  A reader needs to know whether a number was parsed or guessed.
- **OCR output is unreliable.** Do not silently clean it up into confident prose.
  Mark uncertain passages `(ocr uncertain)`. Preserve the original line breaks
  where they carry structure — tables especially.
- **Never fill gaps.** An unreadable region is `[unreadable]`, not a plausible
  reconstruction. A confidently wrong figure in a spec is worse than a hole.
- **Do not summarise away the detail.** The point is to make the document
  searchable; a three-line summary of a twenty-page spec defeats it. Summary in
  `## Summary`, full text in `## Notes`.
- **Large documents**: extract in full. If it is genuinely huge, split into
  several topic pages by chapter and link them together.

## Before you extract

Check the vault `class` against the document. A client PDF in a personal vault
is an ADR-0001 violation that OCR is about to make searchable — stop and ask.
