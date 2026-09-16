# This directory is an LLM Wiki vault

The operating rules live in the **`sk-wiki-core` skill**, which is installed
globally and symlinked back to the llmwiki repo — so it is always current.

**Do not restate those rules in this file.** A copied rule is a rule that goes
stale, and a stale rule here outranks the correct one there. If something is
true of every vault, it belongs in `sk-wiki-core`, not in this file.

Before writing anything:

- Read `.wiki.yml` — this vault's identity, class, and policy.
- Resolve the vault (`sk-wiki-core` §1). No manifest, no write.
- Follow write safety (`sk-wiki-core` §5) and the document lifecycle (§5a).
- `wiki-lint -w` must pass before you commit.

## Daily note creation

When creating a daily note for this vault, use the `create-daily-note` CLI tool:

```bash
create-daily-note ~/wiki/work
```

This tool:
- Scaffolds today's daily note if it doesn't exist
- Populates all required frontmatter automatically
- Creates the Daily directory if needed
- Is idempotent (safe to run multiple times)

Do not use `wiki-new daily` for routine daily note creation — reserve that for special cases.

## Vault-specific notes

<!-- Only what is true of THIS vault and nothing else: house vocabulary and
     acronyms, which meetings get captured, retention rules, people whose
     aliases are not obvious, systems named differently here than elsewhere.
     Anything general belongs in sk-wiki-core. -->
