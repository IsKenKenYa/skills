---
name: hmos-one-sdk-skill
description: Must be loaded first for any HarmonyOS development task that implements a feature using HarmonyOS SDK Kit API (ArkTS or C/C++ NDK) — before writing any code. Covers the vast majority of HarmonyOS Kits across media, network, sensor, auth, crypto, vision, wearable, weather, XEngine, and more. Provides precise matching to development guidance for HarmonyOS development workflows. Applies to any "how do I implement XXX" / "how to do XXX feature" type question in HarmonyOS development.
license: MIT
metadata:
  author: Huawei Developer Team
  version: "1.0.0"
---

# HarmonyOS One SDK Skill

本技能负责 HarmonyOS SDK 技能的检索与路由。技能存储于三个目录中，每个目录包含 SUB_SKILL.md 文件，内附官方参考文档和示例代码。

| 目录 | Kit 数 | 技能数 | 路由索引 |
|-----------|------|--------|---------------|
| `hmos-sdk-basic-skill/` | 83 | 169 | `kit-routing.md` |
| `hmos-sdk-advance-skill/` | 7 | 14 | `kit-routing.md` |
| `hmos-sdk-dfx-skill/` | — | 8 | `skill-routing.md` |
| **合计** | **88**（去重前 90 — 2 个 Kit 同时存在于 basic 和 advance 中） | **191** | |

## 技能库结构

### 1. hmos-sdk-basic-skill/ — 基础技能库（83 Kits, 169 skills）

覆盖 83 个 Kit，包括配件、账号、AR/图形、音视频编解码、后台任务、日历、通话服务、相机、车机、连接（蓝牙/WLAN/NFC/星闪）、联系人、内容嵌入、核心语音/视觉、加密、数据增强/保护、桌面扩展、设备证书/安全、分布式服务、驱动开发、DRM、企业 Kit、FAST、文件管理、函数流运行时、游戏手柄/服务、图形加速、健康服务、图片、输入法、输入、意图、IPC、内核增强、Linx、本地化、定位、地图、MDM、力学、媒体/媒体库、MindSpore、多模态感知、自然语言、网络、神经网络运行时、在线认证、PDF、预览、阅读器、远程通信、铃声、场景融合、屏幕时间守护、传感器服务、服务支持、空间重建、语音、电话、UI 设计、通用密钥库、用户认证、视觉、钱包、穿戴引擎、天气、XEngine 等。

目录命名：小写加连字符（如 `account-kit`、`connectivity-kit`、`health-service-kit`）。完整的 Kit→技能映射请参阅 `hmos-sdk-basic-skill/kit-routing.md`。

### 2. hmos-sdk-advance-skill/ — 高级技能库（7 Kits, 14 skills）

高级技能，提供更深入的集成指南、代码模板和场景驱动的工作流。SUB_SKILL.md 结构与基础技能库相同。

| Kit | 目录 | 功能领域 |
|-----|------|---------|
| Account Kit | `hmos-sdk-advance-skill/account-kit/` | 华为账号一键登录 |
| Ads Kit | `hmos-sdk-advance-skill/ads-kit/` | 广告变现 |
| Live View Kit | `hmos-sdk-advance-skill/live-view-kit/` | 实况窗 |
| Map Kit | `hmos-sdk-advance-skill/map-kit/` | 位置与地图 |
| Payment Kit | `hmos-sdk-advance-skill/payment-kit/` | 支付 |
| Push Kit | `hmos-sdk-advance-skill/push-kit/` | 推送服务 |
| Scan Kit | `hmos-sdk-advance-skill/scan-kit/` | 扫码 |

详细映射请参阅 `hmos-sdk-advance-skill/kit-routing.md`。

### 3. hmos-sdk-dfx-skill/ — DFX 诊断与多设备适配技能库（8 skills）

DFX（Development for eXperience）技能，用于 API 故障诊断和多设备适配。与基础技能库和高级技能库不同，本目录不使用 Kit 级包装 — 技能目录直接放在顶层。

| 技能 | 目录 | 功能领域 |
|------|------|---------|
| hmos-apifault-analysis | `hmos-sdk-dfx-skill/hmos-apifault-analysis/` | 故障诊断 |
| hmos-multidevice-scenario-entry | `hmos-sdk-dfx-skill/hmos-multidevice-scenario-entry/` | 多设备适配（入口路由） |
| hmos-multidevice-avoid-areas | `hmos-sdk-dfx-skill/hmos-multidevice-avoid-areas/` | 多设备适配 |
| hmos-multidevice-fold-state | `hmos-sdk-dfx-skill/hmos-multidevice-fold-state/` | 多设备适配 |
| hmos-multidevice-hardware-access | `hmos-sdk-dfx-skill/hmos-multidevice-hardware-access/` | 多设备适配 |
| hmos-multidevice-interaction-methods | `hmos-sdk-dfx-skill/hmos-multidevice-interaction-methods/` | 多设备适配 |
| hmos-multidevice-natural-orientation | `hmos-sdk-dfx-skill/hmos-multidevice-natural-orientation/` | 多设备适配 |
| hmos-multidevice-screen-window-size | `hmos-sdk-dfx-skill/hmos-multidevice-screen-window-size/` | 多设备适配 |

详细映射请参阅 `hmos-sdk-dfx-skill/skill-routing.md`。


## 检索流程

根据用户需求检索技能，按以下优先级顺序执行：

### 步骤 1：判断请求类型

| 用户意图 | 检索策略 |
|---------|---------|
| "XXX API"、"XXX 接口"、"XXX 方法" | 关键词检索（精确关键词） |
| "怎么做XXX"、"如何实现XXX" | 关键词检索 + 查阅 kit-routing.md |
| "XXX 报错"、"XXX 不工作" | 关键词检索 + 阅读 SUB_SKILL.md 错误码说明 |
| 提到了 Kit 名称 | 查阅对应的 `kit-routing.md`（basic-skill、advance-skill）/ `skill-routing.md`（dfx-skill）定位 Kit 目录 |
| 不确定 | 使用 `node scripts/search.js "<关键词>"` 在三个目录中全文检索 |

### 步骤 2：定位 Kit 目录

有两种方式定位 Kit：

**方式 A：用户提到了 Kit 名称** — 查阅对应的路由文件：
- `hmos-sdk-basic-skill/kit-routing.md` — 83 个基础 Kit
- `hmos-sdk-advance-skill/kit-routing.md` — 7 个高级 Kit（广告、支付、高级账号/推送/扫码/地图/实况窗）
- `hmos-sdk-dfx-skill/skill-routing.md` — 8 个 DFX 技能（故障诊断、多设备适配）

**方式 B：用户仅描述功能需求** — 查阅相关 `kit-routing.md` / `skill-routing.md` 底部的"功能路由速查"表，该表从"用户想做什么"路由到对应的 Kit 或技能。

### 步骤 3：检索并阅读

> **关键 — 检索前 Kit 校验**：在运行 `search.js` 之前，先确认用户的查询与三个目录中支持的 Kit/技能相关。如果用户提到的 Kit 名称不在任何目录中，不要运行检索 — 检索引擎内置拒答机制会返回空结果（`count: 0`），但仍建议预先告知用户该 Kit 不在当前技能库中，并建议查看支持的 Kit 列表。

**校验规则**：

1. **用户提到了 Kit 名称**（如 "SpeechKit"、"AudioKit"、"MediaKit"）→ 检查三个目录中的 Kit 表。如果 Kit 未列出，停止并告知用户。不要检索。
2. **用户提到了 API/类名**（如 "AICaptionController"、"PhotoViewPicker"）→ 可以运行检索，但如果结果不相关或分数较低，应告知用户。
3. **用户描述了功能/需求**（如 "怎么扫码"、"蓝牙连接"、"折叠屏适配"、"广告接入"）→ 直接检索。

**优先级**：规则 1 优先于规则 2。如果某个 API/类名可以归属于一个不在任何目录中的 Kit，则按规则 1 处理 — 停止并告知用户。规则 2 仅适用于无法确定 API 属于哪个 Kit 的情况。

**示例**：
- ✅ "Account Kit 一键登录" → Account Kit 同时存在于 basic-skill 和 advance-skill → 继续检索
- ✅ "蓝牙扫描" → 描述了一个功能 → 继续检索
- ✅ "广告接入" → Ads Kit 在 advance-skill 中 → 继续检索
- ✅ "折叠屏适配" → fold-state 在 dfx-skill 中 → 继续检索
- ✅ "API 调用报错 5400xxx" → apifault-analysis 在 dfx-skill 中 → 继续检索
- ❌ "SpeechKit 字幕" → SpeechKit 不在任何目录中 → **不要检索**，告知用户

使用内置**检索工具**在三个目录中的全部 191 个技能定义文件中精确定位 Top N 最相关技能，然后阅读全文以提供完整回答。

#### 工具位置

- 索引构建器：[scripts/build_index.js](scripts/build_index.js)
- 检索入口：[scripts/search.js](scripts/search.js)
- 索引产物：`scripts/index/`（包含 docs.json.gz、inverted.json.gz、meta.json、query_lexicon.json.gz、corpus.json.gz）

#### 检索命令

```bash
# 关键词检索（推荐）
node scripts/search.js "蓝牙连接" --category "Connectivity Kit" --top 8 --snippet

# 按 Kit 分类过滤（支持全名/英文简称/中文）
node scripts/search.js "AAID" --category "hmos-sdk-basic-skill" --top 5
node scripts/search.js "Token" --category "hmos-sdk-advance-skill" --top 5
node scripts/search.js "错误码" --category "hmos-sdk-dfx-skill" --top 5

# 精确 API 名称/类名匹配
node scripts/search.js "liveViewManager startLiveView" --category "hmos-sdk-advance-skill" --top 5 --snippet

# 机器可读 JSON 输出
node scripts/search.js "自定义界面扫码" --category "hmos-sdk-advance-skill" --top 5 --json

# 不指定 --category（仅在不确定 Kit 时使用）
node scripts/search.js "启动WiFi扫描" --top 5 --json

# 指定拒答模式（default / conservative / aggressive）
node scripts/search.js "折叠屏适配" --category "hmos-sdk-dfx-skill" --top 5 --mode conservative
```

> **首次运行**：如果索引不存在，`search.js` 会自动调用 `build_index.js` 构建索引（约 5 秒）。如果检测到三个技能目录中有更新，也会自动重建。查询通常在 1ms 内返回（索引加载后），不依赖模型。

#### 标准检索流程

1. **构造查询** — 从用户问题中提取核心关键词。精确查询（如 API 名称、类名、错误码）效果最佳；也可以使用中文关键词描述功能需求。
2. **执行检索** — 运行 `node scripts/search.js "<查询>" --top 8 --snippet`，获取按分数排序的候选技能列表（包括路径、标题、分类、分数和上下文摘要）。
3. **阅读 top 技能** — 根据分数和摘要，使用 Read 工具阅读 top 1–3 个 `.md` 技能的全文。优先阅读 SUB_SKILL.md（包含完整的调用规范、错误码和示例代码）。
4. **按分类过滤** — 如果用户明确提到了某个 Kit，使用 `--category` 缩小检索范围。
5. **回退策略** — 如果 Top N 结果较差或检索被拒答（返回 `count: 0`）：尝试拆分/组合关键词、使用 Kit 的英文名称、切换拒答模式（`--mode conservative`），或查阅相关的 `kit-routing.md` / `skill-routing.md` 进行功能路由。

#### 输出示例

```
Top 5 results for "扫码" (searched 191 skills in 0.001s)

[1] score=11.34  hmos-sdk-advance-ski  hmos-sdk-advance-skill/scan-kit/hmos-scan-kit-defaultscan/SUB_SKILL.md
    Title: hmos-scan-kit-defaultscan
    Breadcrumb: 帮助开发者快速接入华为 Scan Kit 默认界面扫码能力...
    Snippet: ...
```

#### 索引维护

- **自动维护**：`search.js` 在启动时自动检查所有技能文件的最新 mtime，如过期则自动重建。
- **强制重建**：`node scripts/build_index.js --force`（约 5 秒）。
- **索引覆盖**：覆盖 `hmos-sdk-basic-skill/`、`hmos-sdk-advance-skill/` 和 `hmos-sdk-dfx-skill/` 下的所有 SUB_SKILL.md 文件。

#### 拒答机制

检索引擎内置基于 BM25 加权分数和查询覆盖率的**双门控拒答机制**。当查询与技能库内容相关性不足时，引擎会自动拒绝返回结果，避免误导用户。

**拒答表现**：
- JSON 模式：返回 `count: 0, results: []`
- 非 JSON 模式：返回 `建议选择其他检索方法`

**拒答模式**（通过 `--mode` 参数控制）：

| 模式 | 说明 | 适用场景 |
|------|------|---------|
| `default` | 默认档，平衡召回率与精确率 | 大多数场景 |
| `conservative` | 更宽松，允许更多结果通过 | 需要更高召回率时 |
| `aggressive` | 更严格，拒绝低质量结果 | 需要高精确率时 |

```bash
# 使用 conservative 模式（更宽松）
node scripts/search.js "音频播放" --top 5 --mode conservative

# 使用 aggressive 模式（更严格）
node scripts/search.js "Account Kit 一键登录" --top 5 --mode aggressive
```


## SUB_SKILL.md 技能结构

每个功能技能的 SUB_SKILL.md 遵循统一模板：

- **功能描述** — 能力概述和核心特性
- **使用场景** — 触发词、能做/不能做什么、补充说明
- **调用规范和规则** — 输入约束、调用环境要求
- **调用流程和步骤** — 完整的实现步骤和代码示例
- **错误码说明** — 常见错误码和处理方法
- **编译和修复问题** — 常见编译问题和修复方法
- **常见问题与解决方法** — FAQ
- **输出结果报告** — 成功调用后返回结果的描述
- **参考文档** — 相关官方文档链接
- **完整示例代码** — 可直接使用的示例代码

检索到 SUB_SKILL.md 后，阅读全文以获取调用规范、错误码和示例代码。

## 编译项目

在加载完SUB_SKILL 并且完成对应功能场景开发之后，务必使用 `devecocli build` 对工程进行编译；如果存在编译报错，请针对报错信息进行修复，直至编译通过

如若环境中没有安装 `devecocli`，可使用如下命令进行安装 
```bash
npm install -g @deveco/deveco-cli
```

## 技能路径格式

所有技能路径相对于 `hmos-one-sdk-skill/` 根目录：

```
hmos-one-sdk-skill/
├── hmos-sdk-basic-skill/                 # 基础技能库 (83 Kits, 169 skills)
│   ├── kit-routing.md                    # Kit 路由索引
│   └── {kit-name}/                       # 83 个 Kit 目录（小写加连字符）
│       └── {skill-name}/
│           ├── SUB_SKILL.md              # 技能定义
│           └── references/               # 官方文档 (.md)
│
├── hmos-sdk-advance-skill/               # 高级技能库 (7 Kits, 14 skills)
│   ├── kit-routing.md                    # Kit 路由索引
│   └── {kit-name}/                       # 7 个 Kit 目录（小写加连字符）
│       └── {skill-name}/
│           ├── SUB_SKILL.md
│           └── references/
│
├── hmos-sdk-dfx-skill/                   # DFX 诊断与多设备适配 (8 skills)
│   ├── skill-routing.md                 # 技能路由索引
│   └── {skill-name}/                    # 技能目录直接放顶层（无 Kit 包装）
│       ├── SUB_SKILL.md
│       └── references/
│
└── scripts/                              # 检索引擎
    ├── build_index.js                    # 索引构建入口
    ├── search.js                         # 检索入口
    ├── runtime/                          # 预编译 JavaScript 运行时
    │   ├── retrieval.js                  # BM25 + 拒答引擎
    │   ├── rejection.js                  # 拒答门控逻辑
    │   ├── tokenizer.js                  # Jieba 分词器
    │   └── ...
    ├── data/jieba-0.42.1/                # Jieba 词典与 HMM 模型（仅建库时加载）
    └── index/                            # 预构建索引产物
        ├── docs.json.gz
        ├── inverted.json.gz
        ├── meta.json
        ├── query_lexicon.json.gz
        └── corpus.json.gz
```
