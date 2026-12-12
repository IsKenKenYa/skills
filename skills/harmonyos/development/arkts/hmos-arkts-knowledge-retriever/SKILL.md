---
name: hmos-arkts-knowledge-retriever
description: Retrieve grounded ArkTS references for pure non-UI ArkTS work and ArkTS API usage. Use when writing, reviewing, testing, validating, or running ArkTS code, or debugging ArkTS language-level questions, where answers must be backed by local repository sources (language guide, API reference, linter-derived constraints, lint tool docs) instead of model memory, especially for syntax rules, ArkTS-specific restrictions, and API/module lookup. Not for crash log, tombstone, or fault log analysis (SIGSEGV, SEGV_MAPERR, crash stacks, Reason:Signal) — route those to hmos-dfx-analyzer instead of answering from runtime or GC documentation.
license: MIT
metadata:
  author: harmonyos-dev-skills
  version: "1.0.0"
compatibility: Requires Python 3 for scripts/search_docs.py; the bundled linter-cli additionally requires Node.js/npm.
---

# ArkTS Retrieval Skill

Use this skill to find real ArkTS documentation quickly and return traceable references.

This skill is for retrieval. It does not default to running validation or execution tools automatically. In this copied package, prefer commands that work inside the package itself.

In the source repository, this skill lives under `skills/arkts-skill/`. This copied package is self-contained. Open cited markdown files under `docs/ArkTS-Language-Guide/`, `docs/ArkTS-API-Reference/`, or `docs/linter/` when you need the original context.

## What this skill covers

- Pure non-UI ArkTS syntax and language rules from `docs/ArkTS-Language-Guide/02-Basic-Syntax`
- ArkTS-specific syntax constraints and boundary cases summarized from `docs/linter/ArkTS_Syntax_Knowledge_From_Linter.md`
- Common-library usage from `docs/ArkTS-Language-Guide/03-Common-Library`
- OpenHarmony ArkTS API reference material from `docs/ArkTS-API-Reference/`, including imports, parameters, return values, API versions, system capabilities, and error codes
- Lightweight ArkTS lint workflow notes from `docs/linter/linter-cli.md` and the bundled `linter-cli/` package
- Concurrency, runtime, toolchain, migration, and related language-guide sections when the query clearly points there
- Snippet-level validation metadata derived from the repository's snippet framework
- Grounded references for pure non-UI `.ets` topics inside this copied package, without assuming external validation tools are present
- Out of scope: crash, tombstone, and fault log analysis (SIGSEGV, SEGV_MAPERR, crash stacks, `Reason:Signal` lines). Those belong to `hmos-dfx-analyzer`. Do not answer them from `05-Runtime` or GC FAQ docs in this package

## Required behavior

1. Ground the answer in local repository sources, not in vague prior knowledge.
2. Treat `docs/ArkTS-Language-Guide/` as the primary source for normative language explanations, `docs/ArkTS-API-Reference/` as the primary source for API/module/member details, and `docs/linter/ArkTS_Syntax_Knowledge_From_Linter.md` as implementation-derived evidence for ArkTS-specific restrictions and edge cases.
3. Prefer pure non-UI and validation-backed references when multiple sections could fit.
4. When a result comes from the linter summary, say that clearly instead of presenting it as official spec text. When a result comes from the API reference, do not treat its examples as pure non-UI snippet validation evidence.
5. If the task mentions testing, validation, running, or debugging, add command hints as optional next steps rather than automatically executing them.
6. If the first retrieval pass is weak, broaden to neighboring sections or adjacent categories before answering.
7. If you still cannot find a grounded reference, say that clearly and name the searches you attempted.
8. Never read `references/*.json` directly. They are multi-megabyte machine-generated indexes consumed only by `scripts/search_docs.py`; opening them whole can stall or time out the session. When the script is unavailable or fails, search `docs/` markdown files by text instead.
9. If the request is crash, tombstone, or fault log analysis (for example a `Reason:Signal SIGSEGV` line or a crash stack), treat it as out of scope: say so and point the user to `hmos-dfx-analyzer` instead of answering from runtime or GC documentation.
10. Return concise, useful citations by default:
   - file path
   - section path
   - source kind
   - short summary
   - why the section matched

## Retrieval workflow

1. Run the retrieval script first, before any file exploration:

```bash
python3 scripts/search_docs.py --query "<user request>"
```

Pass the user's question through verbatim, including module-style API questions such as `@arkts.collections 的 Map 有没有 delete 方法`. The script resolves module/class/member sections (for example `arkts-apis-arkts-collections-Map.md > Class (Map) > delete`) in about one second, so exploring `docs/` by hand first is always slower. Do not list, browse, or grep `docs/` before this step returns.

If `python3` or `scripts/search_docs.py` is unavailable or fails, fall back to text search over `docs/` markdown files (search section headings, rule IDs like `arkts-no-var`, or keywords). Never open `references/*.json` to recover: `doc_index.json` is several megabytes and will stall the session.

2. Read the top results.
3. Open the cited markdown file under `docs/ArkTS-Language-Guide/`, `docs/ArkTS-API-Reference/`, or `docs/linter/` only for the cited section, and read it bounded: locate the section by heading or `grep -n`, then read a 100-200 line window around it. Several API reference files exceed 100 KB, and reading them whole can stall the session.
4. If a shell tool is missing (for example `rg` is not installed), do not switch to manual exploration of the docs tree. Retry `python3 scripts/search_docs.py`, or use `grep -n` plus a bounded read of the window it points to.
5. Answer using the result structure below.

Prefer `grouped_results` when it is present. Treat `results` as the raw flat candidate list kept for compatibility and debugging.

## Result structure

Use this format unless the user wants something else:

```markdown
- Topic: <topic label>
- Reference: <path>
- Section: <section path>
- Source: <official-guide | openharmony-arkts-api | linter-summary>
- Why it matches: <one sentence>
- Guidance: <one or two sentences grounded in the doc>
- Next step: <optional command hint>
```

## Delivery checklist

Before returning results, verify:

- [ ] every cited file path exists under `docs/` in this package
- [ ] each citation states its source kind (official-guide / openharmony-arkts-api / linter-summary)
- [ ] verification_level is surfaced when it affects trust (snippet_validated / snippet_present / doc_only)
- [ ] conclusions stay within what the cited sections actually say
- [ ] linter-summary results are labeled as linter summary, never presented as official spec text

## When to expand past the top result

Expand further when:

- the top result is from `04-Concurrency`, `05-Runtime`, or `07-Compilation-Toolchain` but the user question is still ambiguous
- the top result is from `docs/ArkTS-API-Reference/` but the user is asking about ArkTS syntax restrictions rather than API signatures or module behavior
- the top result is from `docs/linter/ArkTS_Syntax_Knowledge_From_Linter.md` and you still need an official guide section for broader context
- `grouped_results` mixes only one source kind and the question looks restriction-heavy or diagnostic
- the result has `verification_level = doc_only`
- the user needs runnable or compile-checkable examples
- multiple syntax rules interact, such as classes plus generics, or enums plus control flow

## Validation follow-ups

This copied package bundles `linter-cli/`, so you may suggest local lightweight lint commands from this directory when validation or diagnostics are relevant.
Before first use, install its runtime dependencies inside `linter-cli/`.
This package still does not bundle `arkts-cli` or `tools/snippets_cli.py`, so do not suggest those as local commands here.

Preferred local lint command:

```bash
cd linter-cli && npm install && npm run install-runtime-deps
```

```bash
cd linter-cli && node ./bin/linter-cli.js --input /abs/path/file.ets
```

## Index assets

These index files are machine-generated inputs for `scripts/search_docs.py`, not reading material. Do not open, grep-browse, or whole-read them:

- `references/doc_index.json` (multi-megabyte)
- `references/snippet_index.json`
- `references/cli_index.json`
- `references/topic_aliases.json`

If the script cannot run in the current environment, search `docs/` markdown files directly instead of consulting these indexes.

The indexed repository sources are:

- `docs/ArkTS-Language-Guide/**/*.md`
- `docs/ArkTS-API-Reference/**/*.md`
- `docs/linter/ArkTS_Syntax_Knowledge_From_Linter.md`

This package is generated from the source repository. Rebuild it there with:

```bash
python3 tools/release_arkts_skill.py
```
