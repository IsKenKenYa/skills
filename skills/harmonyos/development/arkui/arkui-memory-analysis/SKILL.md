---
name: arkui-memory-analysis
description: 检查 ArkUI 应用源码和 inspector dump 中的 19 类内存反模式（不可见页面、Tabs 缓存/预加载/动画、长列表非懒加载、CachedCount 不合理、布局冗余、页面栈过深、缓存池未释放、XComponent/命令式节点未释放、Image 超大图、Canvas 渐变、ImageAnimator/Video 常驻、ArkWeb 预创建过多、BuilderNode 销毁流程不完整、缓存池清空使能未设置、Web 离线组件未设置 onInactive/onActive）。通过关键词/正则 + 反模式匹配分析 .ets 源码，通过节点树结构分析 dump 文件，输出定性报告（Markdown）+ 标准化 schema（JSON）+ 内存测试用例构造指南。适用于内存劣化排查、不可见页面检测、缓存池泄漏诊断、组件树优化等诉求。
license: MIT
compatibility: scripts/ 下包含 Node.js ESM 脚本（.mjs），需 Node.js 18+ 环境执行
metadata:
  author: keerecles
  version: "1.2.0"
---

# ArkUI 内存热点分析

分析 ArkUI 应用源码（.ets）和/或 inspector dump 文件，识别内存反模式，输出定性报告 + 标准化 schema。

> **⚠️ 硬性规则（FAIL 级）**：使用本 Skill 时，AI 对「已安装的 Skill 与工具」**只读**，绝对不能修改以下任何内容：
> 1. **本 Skill 自身的全部文件**：`SKILL.md`、`scripts/`、`references/`、`assets/`、`test-cases/`，以及已安装副本（如 `~/.agents/skills/arkui-memory-analysis/`、各仓 `.agents/skills/` 下的副本）。Skill 定义与脚本由维护者在 skills 仓库统一管理，AI 只能调用（运行脚本），不得编辑、覆盖、重命名、删除或新增任何文件。
> 2. **ArkUIDumpViewer 工具**：npm 包 `arkui-dump-viewer` 全局安装目录、源码仓的 `src/`、`dist/`、`scripts/install.sh` 及 npm 包内的任何文件。工具代码由维护者统一管理，AI 只能调用（运行脚本/CLI）。
>
> 如遇 Skill 或工具问题（误报/漏报/崩溃），AI 只能向用户报告问题现象和修改建议，由用户决定是否修改。Skill 的迭代只能在 skills 仓库由维护者进行（或用户明确授权的开发流程内），不允许在使用过程中就地修改。

> **目录结构例外说明**：`test-cases/` 位于 skill 根目录（而非 `assets/` 下），是因为 hmos-skill-test-runner 流水线只识别 `<skill>/test-cases/` 固定路径。此为兼容性需要，非推荐结构。详见 `assets/README.md`。

## 场景路由

```
用户输入
├─ 仅 .ets 源码 → 源码分析模式（[源码检查项](#源码检查项)）
├─ 仅 .dump/.json dump → Dump 分析模式（[Dump 检查项](#dump-检查项)）
├─ 源码 + dump → 综合分析模式（各自分析后合并）
└─ 无有效输入 → 询问用户提供 .ets 或 .dump/.json 文件
```

## 决策树

> 场景路由决定分析模式后，以下决策树处理分析过程中的细粒度判断场景。

```
综合分析模式（source + dump 同时命中）
├─ source 与 dump 信号一致（同一热点类型两侧都命中）
│  └─ 合并为 1 条 finding，location 标注「源码 + dump 双侧确认」，severity 取较高侧
├─ source 命中但 dump 未命中（代码有反模式但运行时未触发）
│  └─ 保留 source 侧 finding，severity 降一级（运行时未验证），description 注明「dump 未观察到」
├─ dump 命中但 source 未命中（运行时表现异常但源码无直接证据）
│  └─ 保留 dump 侧 finding（运行时事实优先），description 注明「源码未定位直接成因，建议结合动态 trace」
└─ source 与 dump 信号冲突（如源码用 LazyForEach 但 dump 显示非懒加载）
   └─ 以 dump 为准（运行时实际行为），source 侧标注「代码声明与运行时不符」作为补充 finding

同类发现合并/去重
├─ 同一 hotspot_type + 同一 location（节点/文件行）→ 合并为 1 条，severity 取最高
├─ 同一 hotspot_type + 不同 location → 各保留，按 severity 排序
└─ 不同 hotspot_type + 同一 location → 各保留（一个节点可能同时有多种问题）

严重度排序与人工确认阈值
├─ high（不可见页面、Tabs 缓存、长列表不懒加载等）→ 报告置顶，建议立即修复
├─ medium（Canvas 渐变、ImageAnimator、命令式节点等）→ 报告次序，建议排期修复
├─ low（Video 常驻等）→ 报告末尾，建议评估
└─ ≥3 条 high 或总 findings ≥20 → 建议人工确认是否需拆分多轮修复（避免单次改动过大）

ForEach 与 LazyForEach 并存
├─ 同一滚动容器内 ForEach 与 LazyForEach 同时存在 → 容器整体判定不命中 H-05（该容器已启用懒加载；「List>30 个 ListItem 且无 LazyForEach」等容器级路径据此跳过）。注意：ForEach 子节点 ≥5 口径按每个 ForEach 独立判定、不受并存影响——该 ForEach 自身全量构建与容器是否另有懒加载无关
├─ 仅 ForEach（无 LazyForEach）→ 命中 H-05
├─ 仅 LazyForEach → 不命中（合规）
└─ ForEach 在非滚动容器内（如 Column/Row 静态布局）→ 不命中 H-05（≥5 口径仅限滚动容器；非滚动容器无法通过 LazyForEach/Repeat 虚拟化回收，修复建议不适用），可结合原则 4（数量比率失调）评估
```

## 工作流程

### 输入

用户提供 .ets 源码文件/目录、.dump/.json dump 文件，或两者都有。支持三种分析模式：

### 处理（AI Agent + 脚本结合）

**Step 1：脚本快速扫描（确定性检测）**

根据输入类型执行对应脚本，获取机械检测结果（秒级，标准化 schema）：
- 源码分析：`node scripts/analyze-arkui-source.mjs <文件或目录>` → 源码 schema
- Dump 分析：`node scripts/analyze-arkui-dump.mjs <dump文件>` → dump schema

**Step 2：AI Agent 深度分析（语义补充）**

AI Agent 加载本 SKILL.md 的 19 类热点规则，基于 Step 1 的脚本结果做深度分析：
- 按「[快速检测规则](#快速检测规则)」逐类匹配，补充脚本未覆盖的语义问题
- 对脚本检出的 finding，补充上下文分析（如 Service 常量间接控制、跨文件关联）
- 检测脚本已覆盖 Image autoResize 未启用（false 或未设置，`detectImageAutoSizeMismatch`）、ForEach 全局比率（`detectForEachRatio`）；AI 侧对这些模式做补充增强（如逐节点上下文归因），并覆盖脚本无法判定的语义级泄漏
- 合并脚本发现 + AI 补充发现，去重后输出完整 schema
- **零命中输出约束（FAIL 级）**：脚本与语义分析均无命中时，按「报告聚焦约束·零命中时」条款输出（该条款为唯一定义处，此处不重述）

**Step 3：生成产出**

```bash
# 方式 A：手动指定 schema + dump 文件/目录
node scripts/generate-arkui-report.mjs \
  --source-schema <源码schema> \
  --dump-schema <dump-schema> \
  --dump-file <dump文件或目录> \
  --source-dir <源码目录> \
  --output-dir arkui_memory_analysis

# 方式 B：自动遍历 dump 目录（推荐）
node scripts/generate-arkui-report.mjs \
  --source-schema <源码schema> \
  --dump-dir <dump目录> \
  --source-dir <源码目录> \
  --output-dir arkui_memory_analysis
```

`--dump-dir` 自动遍历目录下所有 .dump 文件，逐个调用 `analyze-arkui-dump.mjs` 生成 schema 并合并，同时传目录给 CLI 生成 HTML。无需手动预扫描。
`--source-dir` 传入源码目录用于从源码提取页面导航结构（@Entry/Button/NavPathStack），生成含具体页面跳转+按钮操作步骤的用例构造指南；不传则指南降级为通用版。用例构造指南仅从源码分析生成（不依赖 dump）。

### 输出

产出目录 `arkui_memory_analysis/`（生成在当前工作目录下）：

```
arkui_memory_analysis/
├── arkui-memory-report.md     # Skill 定性报告（含问题诊断/修改建议/严重度分级）
├── arkui-memory-schema.json   # Skill 标准化 JSON 数据（hotspot_type/severity/file/line/...）
├── arkui-test-guide.md        # 内存测试用例构造指南（仅源码分析生成，应用侧真机操作步骤+导航路径）
└── arkui_dump_viewer/         # 工具解析 dump 生成的所有文件
    ├── index.html             # HTML 可视化（交互式组件树+内存热力+使用指南）
    ├── *.js                   # JSON 数据文件（dataset/usecase）
    └── *.xlsx + images/       # 统计表 + SVG 图表
```

- **Markdown 报告**：给人看，含分析汇总、热点分布、详细问题诊断、优化建议
- **标准化 JSON**：给机器消费，可被下游工具（CI/CD、趋势追踪）直接解析
- **测试用例构造指南**：**仅从源码分析生成**（不依赖 dump）——源码分析→指南→开发者据指南测试获取 dump→dump 反馈 skill+可视化工具，形成数据飞轮。覆盖泄漏检测/回收验证/压力测试三类维度，含具体页面导航路径+按钮操作步骤（从源码提取 @Entry/Button/NavPathStack），不提供自动执行脚本，不生成框架用例；无源码分析时不生成指南
- **HTML 可视化**：工具解析 dump 后生成的所有文件，含交互式 SVG 组件树、JSON 数据、统计表、图表

## 快速检测规则

> **性能优先**：先按以下关键词快速匹配代码，命中即输出结论，无需逐条深度分析。未命中关键词的规则跳过。
>
> 检测方式不限——源码静态分析和 dump 动态分析均可用于任何热点类型，建议混合使用以达最佳检测效果。

| 关键词/模式 | 命中热点 | 严重度 |
|-------------|----------|--------|
| `visibility(Visibility.Hidden)` | H-01 不可见页面 | High |
| `Tabs()` 无 `cachedMaxCount` 且 TabContent ≥ 3（修复模板：`.cachedMaxCount(1, TabsCacheMode.CACHE_BOTH_SIDE)`，枚举为单数 SIDE） | H-02 Tabs 缓存过多 | High |
| `.preloadItems(` | H-03 预加载不可见 Tab 页 | High |
| `Tabs` ≥ 3 TabContent 无 `NO_ANIMATION`（源码侧）；dump 侧：`animationMode != NO_ANIMATION` 且 `animationDuration != 0`（任一合规即不报） | H-04 冗余加载中间页 | Medium |
| 滚动容器内 `ForEach` 直接构建子节点 ≥ 5（dump 侧）；或滚动容器内 `ForEach` 非 `LazyForEach` | H-05 长列表不懒加载 | High |
| `.cachedCount(` 值 > 3 | H-06 CachedCount 不合理 | Medium |
| 连续容器组件（Stack/Column/Row/Flex/Grid/Navigation 等）> 8 层 或 三层嵌套 ForEach | H-07 布局冗余低效 | Medium |
| NavDestination 数 > 5 或只 push 无 pop | H-08 页面栈过深 | High |
| 游离缓存根节点未释放 | H-09 缓存池未释放 | High |
| `XComponent` 无 `onDestroy` 释放 | H-10 XComponent 未释放 | Medium |
| Image 加载位图资源（`$r('app.media.*')`/网络 URL）且数量多或展示尺寸大 | H-11 不合理超大图（源码侧仅提示：源码无法判断像素尺寸，主判定在 dump 侧 rawImageSize/DMA） | Medium |
| 命令式节点 API（BuilderNode/NodeController/FrameNode/ArkUI_NodeHandle 等）无对应 dispose | H-12 命令式节点缓存 | Medium |
| `Canvas` + `createLinearGradient` | H-13 Canvas 渐变 | Medium |
| `ImageAnimator` frameCount > 10 | H-14 帧集过量 | Medium |
| `Video` + `controller.start()` + `onFinish` | H-15 Video 常驻 | Low |
| `createNWeb` ≥ 2 或 `Web` 节点 ≥ 2（权威建议离线缓存数量 < 2） | H-16 ArkWeb 预创建过多 | Medium（数量=2 取 Low，≥3 取 Medium，≥5 取 High） |
| `new BuilderNode` 未按 3 步销毁（NodeContainer(undefined)→update(undefined)→dispose()） | H-17 BuilderNode 销毁流程不完整 | Medium（缺 ③dispose() 步取 High，其余缺步取 Medium） |
| dump 中 `MemOpt`/`RepeatMemOpt` 未启用（LazyForEach/Repeat，节点自身即池宿主）；`ReusableMemOpt` 未启用**且 JSView 父节点为 `__Recycle__`**（@Reusable 标记，未标记组件无缓存池不报） | H-18 缓存池清空使能未设置 | Medium |
| 源码 `Web(`/`createNWeb(` 无 `.onInactive(`/`.onActive(`；dump 中 Web 节点处于不可见上下文或游离 | H-19 Web 离线组件未设置 onInactive/onActive | Medium |

## 源码检查项

- [ ] **H-01** `visibility(Visibility.Hidden)` 后跟复杂 build() → 不可见页面被构建
- [ ] **H-02** `Tabs()` 无 `.cachedMaxCount(...)` 且 TabContent ≥ 3 → 缓存数量过多（修复模板：`.cachedMaxCount(1, TabsCacheMode.CACHE_BOTH_SIDE)`，枚举为单数 SIDE）
- [ ] **H-03** `.preloadItems(` 调用，尤其在 `onAppear` 中 → 预加载不可见 Tab 页
- [ ] **H-04** `Tabs` 有 ≥ 3 个 TabContent 且无 `NO_ANIMATION` → 冗余加载中间页
- [ ] **H-05** 滚动容器（List/Swiper/Grid/WaterFlow 等）内用 `ForEach` 而非 `LazyForEach` → 长列表不懒加载
- [ ] **H-06** `.cachedCount(` 值 > 3 → 滚动预加载不合理
- [ ] **H-07** 连续容器组件（Stack/Column/Row/Flex/Grid/Navigation 等）嵌套 > 8 层 或 三层嵌套 ForEach → 布局冗余低效
- [ ] **H-08** `NavPathStack` 只 push 无 pop 或 NavDestination 数 > 5 → 页面栈过深
- [ ] **H-09** 游离缓存根节点（LazyForEach缓存/Repeat缓存）未释放 → 缓存池未释放
- [ ] **H-10** `XComponent` 无 `onDestroy` 释放 nativeWindow → XComponent 未释放
- [ ] **H-11** `Image` 加载位图资源（`$r`/URL）且数量多或展示尺寸大 → 人工核对 dump 侧 rawImageSize/DMA（源码无法判断像素尺寸，H-11 主判定在 dump 侧）→ 不合理超大图
- [ ] **H-12** 命令式节点 API（BuilderNode/NodeController/FrameNode/ArkUI_NodeHandle 等）后无对应 dispose/release → 命令式节点缓存
- [ ] **H-13** `Canvas` + `createLinearGradient`/`fillRect` → Canvas 替代原生渐变
- [ ] **H-14** `ImageAnimator` 且 frameCount > 10 或 `iterations(-1)` → 帧集过量
- [ ] **H-15** `Video({ src })` + `controller.start()` + `onFinish` 循环 → Video 常驻
- [ ] **H-16** `createNWeb` ≥ 2 或 `Web` 节点 ≥ 2 且无 `aboutToDisappear` 释放（权威建议按机型限制预创建数量，离线缓存 < 2）→ ArkWeb 预渲染/预热过多
- [ ] **H-17** `new BuilderNode` 实例未按 3 步销毁流程：① NodeContainer(undefined) 下UI树 → ② builder.update(undefined) → ③ builder.dispose()，缺任一步 → BuilderNode 销毁流程不完整
- [ ] **H-19** `Web({`/`createNWeb(` 创建处所在文件无对应 `.onInactive()`/`.onActive()` 生命周期调用 → Web 离线组件未设置 onInactive/onActive

## Dump 检查项

- [ ] **H-01** `VisibleAndActive: '0'` 的节点下有 > 10 个后代或 > 1MB → 不可见页面
- [ ] **H-02** 单个 `Tabs` 的 `TabContent` 总数 ≥ 3 且当前可见页**之前**有 ≥ 2 个已构建（后代 > 0）且不可见的页签（已访问缓存范畴；可见页之后的构建页属 H-03 预加载，不重复计）→ Tabs 缓存过多（按 Tabs 逐个评估，嵌套层独立判定）
- [ ] **H-03** 当前页签**之后**的 TabContent 已构建（有 > 5 个后代）→ 预加载不可见页（当前页之前的不可见构建页属 H-02 缓存范畴，不重复报）
- [ ] **H-04**（dump 侧信号）Tabs 动画未关闭：`animationMode` 不为 `NO_ANIMATION` 且 `animationDuration` 不为 0；`animationMode=NO_ANIMATION` 或 `animationDuration=0` 任一成立即合规不报（权威口径：两种方式均可关闭滑动动画）；无 mode 字段时 `duration>0` 为弱信号（与源码侧 H-04 同根因，合并去重）
- [ ] **H-05** 滚动容器（List/Grid/Swiper/WaterFlow/Scroll）内 ForEach 节点直接构建的子节点 ≥ 5（含 5）→ 长列表不懒加载（detectListNonLazy 子节点数量口径，按 ForEach 独立判定、不受同容器 LazyForEach 并存影响；非滚动容器不命中，仅可结合原则 4 评估）
- [ ] **H-05** List 直接子项 ListItem > 30 且无 LazyForEach → 长列表不懒加载（detectListNonLazy 路径）
- [ ] **H-05** 滚动容器（List/Grid/Swiper/WaterFlow）内使用 ForEach/全量构建 Repeat（无 LazyForEach/懒加载 Repeat）且迭代子项 > 10、不可见项 > 3 或子项 > 20 → 长列表不懒加载（detectGridSwiperNotLazy 路径）
- [ ] **H-06** LazyForEach缓存/Repeat缓存 游离根单根后代 > 20 → CachedCount 不合理（深缓存路径）
- [ ] **H-06** 宿主 LazyForEach/Repeat 的 `CachedItems` 缓存项数 > 3 → cachedCount 设置过大（浅缓存多根场景；与源码侧 H-06 的 >3 对齐）
- [ ] **H-06** 主树中单个懒加载容器（LazyForEach 或带 cachedItems 的 Repeat）下、非隐藏页面/页签内的不可见 ListItem/GridItem/FlowItem > 5 → CachedCount 不合理（树内路径）
- [ ] **H-07** `maxDepth` > 15 且容器组件（Stack/Column/Row/Flex/Grid/Navigation 等）连续嵌套 > 5 → 布局冗余低效
- [ ] **H-08** NavDestination 节点数 > 5 → 页面栈过深
- [ ] **H-09** 游离缓存根节点数 > 100 → 缓存池未释放
- [ ] **H-10** XComponent 节点在页面离开后仍存在 → XComponent 未释放
- [ ] **H-11** 未下采样（autoResize≠true）的 rawImageSize > 500×500 大图合计理论 DMA > 20MB（≥1 张即报，单张超大图如 6000×4000≈91MB 亦命中）→ 不合理超大图（detectLargeImages DMA 路径）
- [ ] **H-11** rawImageSize/显示尺寸比率 > 4 的错配 > 3 张且范围内存在未启用 autoResize 的真实错配 → 尺寸错配浪费（detectImageAutoSizeMismatch ratio 路径）
- [ ] **H-11** rawImageSize 大于显示尺寸且未启用 autoResize（false 或未设置）的 Image 数 > 10 且无明显真实错配 → 系统性未下采样（detectImageAutoSizeMismatch 系统性分支）
- [ ] **H-12** 命令式节点（IsCNode/IsArkTsFrameNode/IsRootBuilderNode/IsArkTsRenderNode/NodeContainer）游离 → 命令式节点缓存
- [ ] **H-13** `Canvas` 节点 frame > 500×500 → 全屏 Canvas（DMA surface）
- [ ] **H-14** `ImageAnimator` 下 Image 子节点 > 10 → 帧集过量
- [ ] **H-15** `Video` 节点存在 → 常驻
- [ ] **H-16** `Web` 节点 ≥ 2（含游离 Web 节点；权威建议按机型限制预创建数量，离线缓存 < 2）→ ArkWeb 预渲染/预热过多
- [ ] **H-18** `MemOpt`（LazyForEach）/`RepeatMemOpt`（Repeat）字段存在但值为 false/0；或 `ReusableMemOpt` 为 false/0 **且该 JSView 父节点为 `__Recycle__`**（@Reusable 标记——未标记的自定义组件本身无缓存池，不报）→ 缓存池清空使能未设置
- [ ] **H-19** 源码侧：`Web({`/`createNWeb(` 创建处无对应 `.onInactive()`/`.onActive()` 生命周期调用；dump 侧：Web 节点处于不可见上下文（自身或祖先 `VisibleAndActive=0`）或游离根下（渲染完成未 onInactive 的代理信号）→ Web 离线组件未设置 onInactive/onActive

## 报告格式

输出 Markdown 报告，章节顺序按命中情况分两种：

- **有命中时**：分析汇总 → ArkUI 内存可视化工具（推荐，dump 命中时）→ 热点分布 → 详细问题诊断（位置/描述/修复建议/严重度）→ 以下场景未发现已知故障（存在零热点来源或内容无效文件时，逐来源一行提示，超 10 个封顶概括）→ 总体优化建议 → 标准化 schema（JSON）→ 测试用例构造闭环与可视化验证
- **零命中时**：报告在标题信息（生成时间/分析输入）后按「报告聚焦约束·零命中时」条款的**脚本报告章节条目式**输出（该条款为唯一定义处，此处不重述），不渲染分析汇总表/工具/热点分布/详细问题诊断/Schema/闭环章节

**报告聚焦约束（强制，适用于两种场景）：**

- **有命中时**：只展开命中的热点（位置/描述/修复建议/严重度）。未命中的检查项**一律不得罗列**——禁止未命中表格、未命中清单、未命中的热点编号集合（如「H-01/03/05/…/19 均无对应信号」也属罗列，禁止）；如需提及仅允许一句概括「其余类别未检出」——**概括句中不得点名任何类别名称**（括号列举类别名如「其余类别（不可见页面、预加载、长列表…）」等同罗列，禁止）。注意区分：该禁令针对**检查项/类别维度**的未命中罗列；以下两者属统计/来源维度，不在禁止之列，应正常输出——①「热点分布」章节的全量规则统计视图（含未命中计 0，用于覆盖对照）；②「以下场景未发现已知故障」章节按**来源文件维度**列出零热点的 dump/ets 及内容无效（分析失败）文件（信息性来源清单）。
- **零命中时**（本条为该规则的唯一定义处，其余位置均为指针引用）：
  - **AI 分析输出（对话式）两行白名单**：① 一行结论「未发现已知故障（已分析 N 个 dump、M 个源码文件）。」——括注**严格仅限来源数量**（不得附加文件名、示例描述、「均未检出/未检出 19 类」等任何其他内容）② 一行**通用**持续监控建议（可选，不得列举未命中类别/组件）；两行之后输出立即结束，不得追加「补充说明/附注/非热点说明」等段落
  - **脚本报告（generate-arkui-report.mjs）章节条目式**：标题信息 + 「以下场景未发现已知故障」章节（逐来源一行，超 10 个封顶概括）+ 一行通用监控建议，不渲染其他章节。章节条目三形态：① 零输入（目录无 .dump 文件且无 schema）→ 单行「无有效 dump/ets 输入，未检测出已知故障」；② 内容无效（分析失败）→「dump <路径> 内容无效，未检测出已知故障」；③ 有效输入零命中 →「dump/源码 <路径>，未检测出已知故障」。有命中时同一章节列出零热点来源与内容无效文件（见「有命中时」条款的来源维度例外）
  - 禁止未命中表格/清单/编号集合/逐类或归组核对罗列与冗长诊断
- **schema 的 `hotspot_type` 必须使用本文件定义的规范枚举值**（如 `tabs_cache_not_released`、`list_non_lazy`、`cache_pool_opt_not_set`），不得自造同义名或改写（如写成 `tabs_cache_too_many` 属违规输出）。

## 语义关联分析原则

> AI Agent 在 Step 2 深度分析时，不应仅做单点模式匹配，还要基于以下原则做多信号关联推理。原则是通用的，能覆盖未知的新问题。

### 原则 1：不可见 + 资源持有 = 浪费

**推理**：如果一个节点/子树不可见（`VisibleAndActive:0` 或 `visibility(Hidden)`）但持有重资源（大内存/XComponent/Canvas/nativeWindow/PixelMap/视频播放器），则该资源被浪费——构建了但用户看不到。

**信号**：不可见标记 + 内存估算大 / 含 XComponent/Canvas/Video/Web / 含大量 Image

### 原则 2：已消失但仍存在 = 泄漏

**推理**：如果节点的生命周期标志表示已结束（`IsFrameDisappear:1`、`IsOnMainTree:0`）但仍存在于 dump 树中，说明该节点未被正确回收/释放。

**信号**：IsFrameDisappear:1 + 节点仍在树中 / IsOnMainTree:0 + VisibleAndActive:1（游离但活跃）/ 节点数远超正常范围

### 原则 3：有创建无释放 = 生命周期缺失

**推理**：如果代码中创建了资源（Worker/TaskPool/Web/BuilderNode/PixelMap）但对应的 `aboutToDisappear` 中没有释放调用，则页面离开后资源泄漏。

**信号**：`aboutToAppear`/构造函数中创建 + `aboutToDisappear` 中无对应 `terminate()`/`dispose()`/`release()`/`destroy()`

### 原则 4：数量比率失调 = 系统性问题

**推理**：如果两种对立模式的数量比率严重失调（如 ForEach 远多于 LazyForEach，或 autoResize:false 远多于 true），说明不是个别疏忽而是系统性问题。

**信号**：统计全局 ForEach vs LazyForEach / autoResize:false vs true / 游离根数量 vs 正常根数量

### 原则 5：常量间接控制 = B 版劣化

**推理**：如果反模式行为由 Service 常量控制（如 `if (Service.USE_XXX)` 或三元表达式），说明 A/B 两版共用同一页面文件，B 版通过常量启用劣化路径。需追踪常量定义确认实际值。

**信号**：`Service.CONSTANT ?` 三元 / `if (Service.CONSTANT)` 条件分支 / `Service.CONSTANT === true` 判断

### 原则 6：跨文件引用 = 全局持有

**推理**：如果资源被存入模块级变量（全局 Map/Array/单例），即使页面销毁，资源仍被全局引用持有无法回收。

**信号**：`const cache = new Map()` + `.set(id, resource)` + 无 `.delete()`/`.clear()` 调用

## ArkUIDumpViewer 可视化工具

推荐使用 skill 附带的 npm 包（`assets/arkui-dump-viewer-*.tgz`，由 `scripts/install.sh` 自动全局安装）查看交互式组件树和内存热力，无需进入工具源码仓：

```bash
# 可视化 dump（文件或目录均可；--schema 传入 skill 产出的热点 schema 可在 HTML 中高亮命中节点）
arkui-dump-viewer <dump文件或目录> --output <输出目录> --schema arkui_memory_analysis/arkui-memory-schema.json
# 产物为自包含 HTML，浏览器直接打开 <输出目录>/index.html
```

工具源码与文档：[ArkUIDumpViewer](https://gitcode.com/keerecles/ArkUIDumpViewer)（`npm run all` 等源码仓工作流仅在开发该工具时使用）。

核心能力：树视图（按状态着色）、内存热力（native heap + DMA）、隐藏态视图、游离根开关、搜索过滤。

## 标准化 Schema

```json
{
  "schema_version": "1.0",
  "analysis_type": "dump | source",
  "findings": [
    { "hotspot_type": "...", "severity": "high|medium|low", "file": "<path>", "line": 0, "location": "...", "description": "...", "suggestion": "..." }
  ]
}
```

> `hotspot_type` 取值必须是本文件各检查项定义的规范枚举名（`invisible_page`、`tabs_cache_not_released`、`tabs_preload_invisible`、`tabs_animation_midpage`、`list_non_lazy`、`list_cachedcount_too_large`、`layout_redundant_nesting`、`nav_stack_too_deep`、`cache_pool_not_released`、`xcomponent_not_released`、`large_images_excessive`、`imperative_node_cached`、`canvas_gradient`、`image_animator_excessive`、`video_resident`、`arkweb_excessive`、`builder_node_dispose_flow`、`cache_pool_opt_not_set`、`web_not_set_inactive`），不得自造同义名。

## 参考文档

- [ArkUI 内存热点故障树模式库](references/arkui-anti-patterns.md)
