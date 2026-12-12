---
name: hmos-skill-reviewer
description: Review and validate Agent Skills for compliance with Claude Skills specification. Use when evaluating SKILL.md files, checking naming conventions, validating content structure, or ensuring skills follow best practices. Provides comprehensive analysis of metadata format, content organization, progressive disclosure, and actionable vs knowledge-based content.
license: MIT
enable: true
publish: summary
metadata:
  author: harmonyos-dev-skills
  version: "2.0.0"
  created: "2026-03-17"
  updated: "2026-12-05"
  keywords: ["skill-review", "validation", "quality-assurance", "agent-skills"]
compatibility: Designed for Claude Code. Requires Bash and Python 3.8+ for automation scripts.
---

# Skill 审查专家

本技能用于流水线门禁场景，对 Agent Skills 进行格式、结构、职责、可操作性、组织引用、测试用例六个维度的全量审查。审查结果以阶段文件增量输出，最终生成完整报告，供流水线拦截或放行。

---

## Detection Rules Overview

> **以下是全部审查规则。**

### 组织结构检查（R-001 ~ R-006, R-008, R-036）

- [ ] **R-001** SKILL.md 是否存在
- [ ] **R-002** SKILL.md < 500 行
- [ ] **R-003** 详细内容在 references/
- [ ] **R-004** Skill.md正文中引用了一层深度的参考文献
- [ ] **R-005** 子目录白名单与引用规范（仅允许 assets/references/scripts/test-cases，除 test-cases 外须在 SKILL.md 中被引用）
- [ ] **R-006** 目录名与 name 字段一致
- [ ] **R-008** test-cases/ 必须存在且直接位于 Skill 根目录下（不得缺失，不得嵌套在 assets/ 内）
- [ ] **R-036** Skill工程如携带README，README存放位置必须在Skill根目录下readme文件夹

### 格式规范检查

#### name 字段审查（R-009 ~ R-015）

- [ ] **R-009** 字段存在且非空
- [ ] **R-010** 字符集：仅小写字母 `a-z`、数字 `0-9`、连字符 `-`
- [ ] **R-011** 长度：1-64 字符
- [ ] **R-012** 不以 `-` 开头或结尾，无连续 `--`
- [ ] **R-013** 前缀：必须为 `hmos-` 或 `deveco-` 开头
- [ ] **R-014** 不包含版本号（如 `-v2`、`-1.0`）
- [ ] **R-015** 与 skill 根目录名完全一致

#### description 字段审查（R-016 ~ R-021）

- [ ] **R-016** 字段存在且非空
- [ ] **R-017** 包含 what（描述做什么）
- [ ] **R-018** 包含 when（描述何时使用/触发场景）
- [ ] **R-019** 使用第三人称（无 I/you/my）
- [ ] **R-020** 长度合理（1-1024 字符）
- [ ] **R-021** 包含动作词（review/check/validate/generate/extract/process/migrate/optimize 等）

#### 其他字段审查（R-022, R-024 ~ R-026）

- [ ] **R-022** license 字段存在且值为 `MIT`
- [ ] **R-024** metadata.version 使用语义化版本并加引号（如 `"1.0.3"`）
- [ ] **R-025** metadata 包含 created 和 updated 日期字段
- [ ] **R-026** compatibility 长度 ≤ 500 字符

#### YAML frontmatter 格式（R-027）

- [ ] **R-027** 文件以 `---` 开头并以 `---` 结束

### 内容类型与可操作性检查（R-028 ~ R-035）

- [ ] **R-028** 主要是"如何做"的指令 (而非"是什么"的解释)
- [ ] **R-029** 包含完整的工作流程
- [ ] **R-030** 工作流程内包含结构化的 `### Input`/`### Output` 子章节（散落提及或外部独立章节不计入）
- [ ] **R-031** 每个步骤都具体明确
- [ ] **R-032** 包含可执行的检查清单
- [ ] **R-033** 包含必要的决策树 (如复杂)
- [ ] **R-034** 理论知识已移至 references/
- [ ] **R-035** 有时间框定 (可选但推荐)

### 详细规则文档

| 文档 | 对应规则 | 内容 |
|------|----------|------|
| [references/org-structure.md](references/org-structure.md) | R-001 ~ R-006, R-008, R-036 | SKILL.md 存在性、行数限制、references 目录结构、引用深度、冗余检查、目录名一致性、test-cases 位置、README 文件的详细规则 |
| [references/format-fields.md](references/format-fields.md) | R-009 ~ R-022, R-024 ~ R-027 | name/description/license/metadata/compatibility 字段审查与 YAML frontmatter 的全部检查项详解与判定标准 |
| [references/content-operability.md](references/content-operability.md) | R-028 ~ R-035 | 核心判断框架、工作流程设计、检查清单设计、决策树设计、渐进式披露、文件引用检查的详细规则 |

---

## Confirmation

> **本环节为问题确认流程，用于在出现待确认项时进行二次复核。**

**确认能力组合**：

- [ ] 只执行Detection Rules Overview定义范围内规则的检查，不在范围内为非问题。
- [ ] 禁止自由发挥扫描问题。
- [ ] 參考该规则下误报排除(如有)中定义的场景，排除误报。
- [ ] 对于标注（“可选”或“可选但推荐”）的规则，问题只写入md格式报告用于给人工查看，不在json格式文件中体现，如果写入需要删除。json报告和md报告中问题数量不一致是正常现象。
- [ ] 报告的字段，必须与模板定义字段严格一致，禁止私自添加`pipeline_findings`字段。

## Output

- [ ] 问题需分别写入md格式和json格式的文件。
- [ ] 对于标注（“可选”或“可选但推荐”）的规则，问题只写入md格式报告用于给人工查看，不在json格式文件中体现，如果写入需要删除。
- [ ] json报告和md报告中问题数量不一致是正常现象。
- [ ] 报告的字段，必须与模板定义字段严格一致，禁止私自添加`pipeline_findings`字段。

```markdown
# Skill 审查报告

## 审查概要
- **审查时间**: {YYYY-MM-DD HH:mm}
- **审查范围**: {skill 路径}
- **文件总数**: {count}

## 发现汇总

| 优先级 | 规则编号 | 规则名称 | 已确认 | 待确认 | 误报 | 合计 |
|--------|----------|----------|--------|--------|------|------|
| P1 | R-001 | SKILL.md 文件存在 | {n} | {n} | {n} | {n} |
| ... | ... | ... | ... | ... | ... | ... |
| **合计** | | | **{n}** | **{n}** | **{n}** | **{n}** |

```


```json
{
  "schema_version": "2.0",
  "skill": "hmos-skill-reviewer",
  "audit_time": "2026-12-05T14:30:00+08:00",
  "scope": "{被审查 skill 路径}",
  "checked_rules": ["R-001", "R-002", "...", "R-045"],
  "total_findings"："10"
  "findings": [
    {
      "severity": "blocker",
      "file_path": "SKILL.md",
      "line_number": 2,
      "title": "name 字符合法",
      "message": "name 字段值为 'Skill-Name'，包含大写字母",
      "suggestion": "改为全小写: skill-name",
      "rationale": "[R-004] name 字段值为 'Skill-Name'，包含大写字母，违反字符集规范（仅允许 [a-z0-9-]）"
    }
  ]
}
```

## Audit Workflow

### Input

- Skill根目录路径

### Workflow

1. **阅读Skill结构**：阅读Skill文件夹结构。
2. **创建输出文件**：在被审计Skill目录下创建 `hmos-skill-reivewer-report.json`和`hmos-skill-reivewer-report.md`。内容必须严格遵照Output章节定义的规则和模板。
3. **组织结构检查**：逐条审查组织结构下8条规则，不确认标记为存疑。规则不可量化的，必须加载references/读取对应正反例明确判断依据。每执行完一条规则的检视，立即执行报告写入。
4. **格式规范检查**：逐条审查格式规范下3个字段+yaml文件格式规则，不确认标记为存疑。规则不可量化的，必须加载references/读取对应正反例明确判断依据。每执行完一条规则的检视，立即执行报告写入。
5. **内容类型检查**：逐条审查组织结构下5条规则，不确认标记为存疑。规则不可量化的，必须加载references/读取对应正反例明确判断依据。每执行完一条规则的检视，立即执行报告写入。
6. **可操作性检查**：逐条审查组织结构下4条规则，不确认标记为存疑。规则不可量化的，必须加载references/读取对应正反例明确判断依据。每执行完一条规则的检视，立即执行报告写入。
7. **问题二次复核**： 执行confirmation流程对标记存疑的问题进行二次复核，是问题保留，不是问题删除。

### Output
- json格式和md格式的检查报告