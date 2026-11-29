---
name: sk-wiki-doctor
description: Diagnose and repair a wiki vault - schema violations, broken links, duplicate entities, orphans, stale pages, unsourced claims. Use for "check my wiki", "lint the vault", "find broken links", "why isn't this page showing up in search", "clean up duplicates", or when renaming an entity.
---

# Wiki Doctor

Vault health. Everything the other skills rely on — deterministic name
resolution (ADR-0002), the schema contract (ADR-0003), provenance (ADR-0005) —
degrades silently, so it has to be checked deliberately.

Follow [`sk-wiki-core`](../sk-wiki-core/SKILL.md) for vault resolution and write safety.

## Health check

```bash
wiki-lint -w
```

Errors are contract violations and must be fixed. Warnings are judgement calls
to bring to the user.

| Finding | Severity | Meaning | Fix |
|---|---|---|---|
| no frontmatter / missing field | error | agents cannot resolve or date the page | add the field; `updated` = today |
| type ≠ directory | error | ADR-0002 path function broken | move the file or fix `type` |
| name ≠ filename | error | `[[links]]` will not resolve | rename to match, then fix inbound links |
| duplicate `id` | error | two entities claim one identity | give the newer one a fresh `id` |
| missing / out-of-order sections | error | merge targets missing; writes land wrong | insert the section, empty is fine |
| broken `[[link]]` | error | dead edge; expansion stops here | create the page, fix the spelling, or add an alias |
| unsourced claim in a derived section | warn | unverifiable — may be fabricated | find the source and cite it, or delete it |
| orphan | warn | unreachable by graph expansion | link it from a related page, or archive |
| stale `updated` | warn | may be reported as current | confirm with the user, refresh or mark `status: dormant` |

## Repairs

### Rename an entity
The one operation that must be done atomically — a half-rename leaves dead links
everywhere.

```bash
OLD="Jon Smith"; NEW="Jonathan Smith"
rg -l --glob '*.md' "\[\[$OLD" .            # inbound links first
git mv "People/$OLD.md" "People/$NEW.md"
rg -l --glob '*.md' "\[\[$OLD" . | xargs sed -i '' "s/\[\[$OLD/[[$NEW/g"
```
Then update `name:` in the frontmatter, **add the old name to `aliases`** so
existing references and human memory keep resolving, and re-run `wiki-lint`.
`id` does **not** change — it is stable across renames by design.

### Merge duplicate entities
1. Show the user both pages and confirm they are the same entity — never assume.
2. Keep the page with the richer history and the older `id`.
3. Move claims across **with their source backlinks intact**. A claim that
   arrives without its `[[Daily/...]]` link becomes unverifiable.
4. Fold the loser's `name` and `aliases` into the survivor's `aliases`.
5. Repoint inbound links (as in rename), then `git rm` the duplicate.
6. `wiki-lint` must be clean before committing.

### Fix a broken link
Decide which it is: a typo (fix the link), an alias not registered (add to
`aliases` on the target), or a genuinely missing page (create it if it is a
person; ask before creating anything else).
Do not create pages to silence the linter — an empty page satisfies the lint and
lies to search.

### "Why doesn't this page show up in search?"
In order: is it under an entity directory (files elsewhere are not indexed);
does it use the vocabulary being searched for; are the alternate names in
`aliases`; is `-t`/`-s` scoping excluding it. Fix by adding aliases and the
missing terms to the page, not by loosening the search.

## Rules

- **Show the diagnosis before repairing.** Report what is wrong, then propose
  fixes. Bulk-fixing a vault unasked is how hand-written content disappears.
- **Never delete content to satisfy the linter.** Empty a section, add a
  citation, mark something dormant — but a lint error is not a licence to remove
  a human's writing.
- **Repairs are commits like any other** (`sk-wiki-core` §8), and they are exactly
  the case where `git diff` review matters most.
- Run after any bulk import, and periodically on a vault that agents write to
  unattended.
