# Architecture Decision Records — LLM Wiki

Why this system is shaped the way it is. Read these before changing the vault
layout, the frontmatter schema, or the retrieval path — the skills in
[`skills/`](../../skills/) are written against these decisions and will break
quietly if the decisions change without them.

| ADR | Title | Status | Date |
|-----|-------|--------|------|
| [0001](0001-one-vault-per-trust-domain.md) | One vault per trust domain, physically separated | accepted | 2026-08-26 |
| [0002](0002-entity-first-flat-namespace.md) | Entity-first flat namespace over filing taxonomies | accepted | 2026-08-26 |
| [0003](0003-frontmatter-schema-contract.md) | Frontmatter + fixed H2 sections as the machine contract | accepted | 2026-08-26 |
| [0004](0004-lexical-first-hybrid-retrieval.md) | Lexical-first hybrid retrieval, no vector database | accepted | 2026-08-26 |
| [0005](0005-append-only-capture-agent-merge.md) | Append-only capture, agent-merged entity pages | accepted | 2026-08-26 |
| [0006](0006-skills-as-the-vault-contract.md) | Skills installed globally, vault resolved from cwd | accepted | 2026-08-26 |
| [0007](0007-cross-vault-information-flow.md) | Cross-vault flow: restate, never copy | accepted | 2026-08-26 |

## Status lifecycle

```
proposed → accepted → [deprecated | superseded by ADR-NNNN]
```

Superseding an ADR does not edit it. Write a new one, set the old one's status
to `superseded by ADR-NNNN`, and leave the original text intact — the record of
what we believed at the time is the point.

## Adding one

Copy [`template.md`](template.md), take the next number, append a row above.
Keep it under two minutes of reading.
