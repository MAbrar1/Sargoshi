# docs/blueprint (read-only)

The v6 blueprint. Agents never read it whole. Print only what a slice needs:

```
node tools/section.mjs --list 06          # headings of section 06
node tools/section.mjs 06 6.11            # one subsection
node tools/section.mjs 07-registry.md#anchor
```

| Path | What it is |
|---|---|
| `sections/` | 22 Markdown files, 00-guide to 21-appendices. The single source of the text |
| `Sargoshi-Blueprint-v6.pdf` | Human edition built from `sections/` and `figures/` (same text, same tables, same 24 figures) |
| `Sargoshi-Audit-and-Upgrade-v6.pdf` | Short report: what the audit found and what changed from v5 |
| `figures/` | Figures 1 to 24 as SVG source (fonts: Inter, Plus Jakarta Sans, JetBrains Mono, Noto Naskh Arabic, Noto Nastaliq Urdu) |
| `screens/` | The same 24 figures as 2x PNG, safe to open anywhere. Sections link to these |
| `logo/` | Logo kit: mark, lockups (outlined text), app icon, Android adaptive layers, notification icon, Vault mark, splash, PNG exports |
| `design-tokens.json` | Section 6.14 tokens: 11 themes, 12 accents, type, spacing, motion |

Data tables behind the text live in `docs/spec-data/` and feed the ledger.
