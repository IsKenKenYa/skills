# hmos-multidevice-web-layout-repair

AI agent skill `hmos-multidevice-web-layout-repair`: diagnoses and fixes responsive webpage layout bugs on a HarmonyOS device in three scenes — a single defect, one state normal and the other broken (folded/unfolded, portrait/landscape), or both states broken.

- [SKILL.md](../SKILL.md) — the skill instructions
- [test-cases/trigger.md](../test-cases/trigger.md) — positive and negative trigger cases
- [test-cases/functional.md](../test-cases/functional.md) — functional, boundary and failure cases
- [test-cases/test-prompts.md](../test-cases/test-prompts.md) — test prompt entry point required by the repository README

Works with any AI agent that supports `SKILL.md` skills (e.g. Claude Code) and can run shell commands, read images, and use MCP.
Requires `hdc` and Chrome DevTools MCP.

## Local validation

Run the repository checks from the repository root:

```bash
bash -c 'if source .aw-skills/hmos-skill-reviewer/scripts/check-skill-format.sh 06-solutions/multi-device/hmos-multidevice-web-layout-repair/SKILL.md; then exit 0; else exit $?; fi'
python .aw-skills/hmos-skill-reviewer/scripts/validate-frontmatter.py 06-solutions/multi-device/hmos-multidevice-web-layout-repair/SKILL.md
```

The Python check requires PyYAML. The conditional Bash invocation avoids the existing checker's `set -e` / post-increment early exit while retaining its checks and final failure status. The shared gate files are not modified.

Use the repository reviewer for content review, then execute the case inputs and compare each criterion. In this local workflow, Codex may execute the cases instead of Claude, as authorized by the contributor. Keep expected answers out of the execution context when possible. Offline fixture cases validate decisions and proposed outputs, not a real device repair. A device integration case requires hdc, Chrome DevTools MCP, an authorized reproducible page and an operator; unavailable prerequisites must be recorded as SKIP, never PASS.

Local evidence and optional dependencies in `test-cases/.local/` are for local validation only. Explicitly exclude this directory when staging changes or packaging the skill. The repository gate passes with no critical content findings, at most three warnings, and no failed cases; document any skipped integration work before publishing.
