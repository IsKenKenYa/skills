---
name: hmos-ability-backup-restore
description: 指导三方应用增量接入鸿蒙 UIAbility 备份恢复能力，使应用后台被杀后从桌面图标重拉能恢复到之前的页面栈与数据。覆盖开启恢复、状态保存、页面级可行性评估、恢复时序守卫修复与适配报告产出。适用于首次接入备份恢复、恢复后页面白屏或栈不完整需要排查、以及评审已有恢复实现的场景。触发词：备份恢复、状态恢复、恢复现场、页面恢复、断点续读。
license: MIT
compatibility: 面向 HarmonyOS 应用开发。SDK 版本门槛：setRestoreEnabled 需 API 14+；Navigation/NavDestination 的 .recoverable(true) 需 API 23+（更早版本走 scheme-navigation.md §API<23 降级）；NavDestination onSaveState/onRestoreState 需 API 26+。
metadata:
  version: "1.0.0"
  keywords:
    - HarmonyOS 应用开发
    - 鸿蒙应用开发
    - ArkTS
    - UIAbility
    - 备份恢复
    - 页面栈恢复
    - 状态恢复
    - 断点续读
    - 功能开发
---

# HarmonyOS UIAbility 备份恢复接入助手

帮三方应用开发者接入 UIAbility 备份恢复：扫描工程 → 圈定恢复范围 → 自动选适配方案 → 生成修改代码 → 编译验证 → 适配报告。

## 铁律

1. **改码场景先跑扫描脚本，再读 references，最后才动代码**——禁止凭通用知识直接写适配代码（API 名/限制/恢复行为必须以 references 为准）。纯排查/咨询类请求走铁律 9 的快捷路径，可直接给修复模板，**不得以"需要先扫描"为由只索要工程路径而不给任何修复方案**
2. 恢复判定必须用版本隔离双分支（系统键 `ohos.ability.params.abilityRecoveryRestart` 优先，低版本不单独信 launchReason）——见 references/code-patterns.md §restore-judge
3. 系统侧机制疑问先查 references/system-mechanism.md，其中每条都附系统仓出处
4. 改码前让开发者用 AskUserQuestion 勾选恢复范围（页面级圈定，不整包全选）
5. 适配报告必须列：改动清单、选型依据、被剔除的不可序列化字段、前 2 页限制警示、真机验证步骤（**禁止建议用 aa start 验证恢复**，必须桌面图标重拉）。**阶段 6 必须生成两份独立文档**：`ADAPTATION_REPORT.md`（适配报告）+ `TEST_GUIDE.md`（测试验证指导），写入工程根目录，禁止仅在对话内输出
6. **禁止对未分析数据依赖的页面批量加 `.recoverable(true)`**——每个加了 `.recoverable(true)` 的页面必须有对应的空值兜底逻辑（onReady 判空），否则恢复后白屏
7. **`viability=low` 的页面禁止直接加 `.recoverable(true)`**——必须先补数据通道（§page-recovery-impl）和空值兜底（§page-empty-param-fallback），验证不白屏后才加
8. **逐页恢复可行性评估是必做步骤**——扫描输出的 `pageAnalysis` 和 `viabilitySummary` 必须在选型阶段消费，不得跳过
9. **排查/咨询类请求（白屏排查、验证方式咨询等）即使没有工程目录也必须直接输出**：① 症状分型→修复模板映射（references/code-patterns.md 对应章节：§finish-restore-timing / §storage-link-guard / §dual-recovery-path / §page-empty-param-fallback / §pagemap-builder-recovery）② 逐页真机验证步骤（进入 → Home 退后台 → 等回收 → 桌面图标重拉 → 核对）③ 回归验证清单（正常冷启不受影响、正常导航不受影响、多次恢复一致性）。扫描仅在拿到工程、进入改码阶段时执行；拒绝错误验证方式时给出的替代方案同样必须附回归验证清单
10. **回复篇幅控制**：「从零搭建 / 整包创建」类请求先给方案要点 + 关键代码片段（每段 ≤80 行），完整代码按需分段补齐，不一次性输出完整工程；评估/排查/咨询类回复聚焦结论 + 关键片段，避免超长输出

## 工作流

### 阶段 0 意图分流（收到请求先判定，再选路径）
| 用户意图 | 路径 |
|---|---|
| 原理询问（怎么实现的/是系统做的吗） | 铁律 3 查 `references/system-mechanism.md` 讲解机制即可，不加改码动作 |
| 白屏排查 / 验证方式咨询 | 铁律 9 排查快捷路径 |
| **只要评估报告 / 评审已有恢复实现** | 只读：执行阶段 1-2（扫描 + 逐页可行性评估）→ 输出评估报告（评估表 + 白屏风险点 + 改动建议清单），**明确告知未改码**，终止；不进入阶段 3-6 |
| 接入/改码/适配恢复 | 完整走阶段 1-6；进入「阶段 5 改码」前仍按铁律 4 用 AskUserQuestion 确认范围 |

不确定意图时用 AskUserQuestion 问清「仅评估报告 / 需要改码」，未答清不动代码。

### 阶段 1 扫描
```bash
node scripts/scan_project.mjs <工程根> --pretty
```
（`scripts/` 相对路径以本 Skill 目录为基准；无工程可扫时走铁律 9 排查快捷路径，不阻塞在此步）
拿到信号 JSON 后，**重点消费以下信号**：

**逐页可行性信号**：
- `viabilitySummary.lowWithRecoverable > 0` → 这些页面已加 `.recoverable(true)` 但可行性低，是**白屏风险点**，必须在报告中列出
- `viabilitySummary.lowWithoutFallback > 0` → 必须在补全兜底逻辑后才能保留 `.recoverable(true)`
- `pageAnalysis` 中每个页面的 `viability` 评分决定后续恢复策略
- 若 `paramRiskFiles`/`redirectSpots` 非空，Read 对应文件上下文细化判定
- 若 `recoverablePlacementWarnings` 非空，`.recoverable(true)` 放置位置有编译错误，必须先修复

**恢复时序风险信号**（`recoveryTimingRisks`）：
- `finishRestoreTooEarly` 非空 → `finishRestore()` 在 `loadContent` 回调中调用，早于手动栈恢复，守卫过早失效。**阶段 5 必须移到 `onPageShow`**（见 §finish-restore-timing）
- `storageLinkGuardRisks` 非空 → `@StorageLink` boolean 变量在 `@Builder` 中做 if 守卫，恢复时默认 false → 白屏。**阶段 5 必须**：onSaveState 存该状态 + onCreate 恢复到 AppStorage + `@Builder` 守卫加 `|| RestoreJudge.isRestoring()`（见 §storage-link-guard）
- `dualRecoveryPath` 非空 → `setRestoreEnabled`（系统默认恢复）+ 手动 `restoreNavigationStacks` 双路径叠加。**阶段 5 必须**用 `isRecoveryPreparing` 延迟 Navigation 渲染协调时序（见 §dual-recovery-path）

### 阶段 2 逐页恢复可行性评估
对扫描输出的每个 NavDestination 页面，按 `viability` 评分分级处理（decision-tree.md §3a）：

| viability | 处理策略 |
|---|---|
| `high` | ✅ 可直接加 `.recoverable(true)`，正常恢复 |
| `medium` | ⚠️ 加 `.recoverable(true)` **但必须先生成**：onReady 判空兜底（§page-empty-param-fallback）+ 数据通道（§data-channel） |
| `low` | ❌ **禁止直接加 `.recoverable(true)`**——必须先完成 §page-recovery-impl 全部 5 步改造，真机验证不白屏后才加 |
| `unknown` | 模型 Read 文件后按上述规则手动评分 |

**对 medium/low 页面，必须 Read 文件分析**（decision-tree.md §3b）：
- `paramFields` 中各字段类型（string/number/boolean → 可进 wantParams；Function/Callback → 注册表替代；MediaItem/PhotoAsset → 定位键重查；Map/Set → 拍平）
- 是否有异步数据加载（`hasAsyncLoad`）→ 时序护栏
- 是否有空值兜底（`hasEmptyParamCheck`）→ 无则必须生成 onReady 判空
- 数据是否已在持久化存储 → 只存定位键

### 阶段 3 圈定
把扫描到的页面列给开发者勾选（AskUserQuestion 多选，每页附：viability 评分、可恢复数据类型、预估体积、方案预判）。大应用只勾高价值页（阅读器/编辑器/表单），活动页/个人页默认不选。**viability=low 的页面在勾选时标注"需改造才能恢复"**。

### 阶段 4 选型
查 **references/decision-tree.md**（第 0 关硬门槛 → 主方案 → Navigation 三件套 → 逐页判定 3a/3b/3c → 守卫时序）：
- 方案 A Navigation 栈恢复 → references/scheme-navigation.md
- 方案 B 自有路由 uri 重放（HMRouter/未知） → references/scheme-router-uri.md
- 方案 C 纯 @ohos.router → references/scheme-pure-router.md
- 方案 D 超 100KB 落盘引用（可叠加） → references/scheme-oversize.md

### 阶段 5 改码
按 **references/code-patterns.md** 模板（占位符替换成工程实况）Edit 开发者文件：
- 新建 `common/RestoreJudge.ets`（版本隔离判定 + 守卫）
- 合并 EntryAbility 改造（onCreate/onSaveState/onWindowStageCreate）
- 页面→Ability 数据通道（code-patterns.md §data-channel：页面平时发布 AppStorage，onSaveState 同步读——Ability 拿不到页面 @State，保存窗口禁异步）
- 勾选页面的参数瘦身 + 恢复消费 + 空值兜底
- **逐页恢复实现**（§page-recovery-impl）：对 medium/low 页面按 5 步改造（分析依赖→替代方案→数据通道→恢复消费+兜底→验证后加 .recoverable）
- 恢复破坏点（自动跳首页/redirect）包 `RestoreJudge.isRestoring()` 守卫
- 已有 `onSaveStateAsync` 的工程不再生成 onSaveState（Async 压制同步版）

**扫描信号→改码动作映射表**（阶段 1 信号必须在阶段 5 对应处理）：

| 扫描信号 | 改码动作 | 参考章节 |
|---|---|---|
| `recoveryTimingRisks.finishRestoreTooEarly` | 移除 `loadContent` 回调中的 `finishRestore()`，改到 `onPageShow` 中调用 | §finish-restore-timing |
| `recoveryTimingRisks.storageLinkGuardRisks` (每个未修复项) | ① onSaveState 存该 `@StorageLink` 状态到 wantParams ② onCreate 恢复到 AppStorage ③ `restoreNavigationStacks` 中双写 `AppStorage.setOrCreate` + `this.xxx = true` ④ `@Builder` 守卫加 `\|\| RestoreJudge.isRestoring()` | §storage-link-guard |
| `recoveryTimingRisks.dualRecoveryPath` | 确保有 `isRecoveryPreparing` 延迟 Navigation 渲染；`restoreNavigationStacks` 中在 pushPath 前同步设置守卫变量；`finishRestore` 在 `onPageShow` 而非 `loadContent` 回调 | §dual-recovery-path |
| `recoverablePlacementWarnings` | 按放置铁律修正 `.recoverable(true)` 位置 | §recoverable-placement |
| `viabilitySummary.lowWithRecoverable` | 逐页补数据通道 + 空值兜底，或移除 `.recoverable(true)` | §page-recovery-impl |
| `pagemapBuilderRisk` | pushPath 前发布可序列化定位键 + 目标页加 onReady 检测 + PageMap Builder 对 param=null 防护 | §pagemap-builder-recovery |

**`.recoverable(true)` 放置铁律**（大型工程 NavDestination 数十上百个时极易出错）：
1. `.recoverable(true)` 必须加在 NavDestination **属性链末尾**——即最后一个 `.xxx()` 属性之后、闭合 `}` 之前
2. **禁止插入到回调函数体内**——`.onShown(() => {`、`.onBackPressed(() => {`、`.onReady((ctx) => {` 等回调的 `{` 之后是函数体，不是属性链
3. **禁止插入到多行属性调用中间**——如 `.hideTitleBar(condition ?\n true : (other))` 跨多行时，不能插到中间
4. **禁止在分号断链后插入**——前一行以 `;` 结尾说明属性链已断，必须去掉分号或换位置
5. 禁止用正则/脚本盲插——必须对每个文件 Read 上下文确认插入点
6. 批量处理时，对每个文件单独 Edit，不要用全局脚本一次性改所有文件
7. 插入后必须验证：`.recoverable(true)` 的下一行应是与它**同级或更少缩进**的行（另一个 `.xxx()` 属性或闭合 `}`），**不应**是更深缩进的代码语句

**选择性恢复铁律**：
- 只对勾选页面加 `.recoverable(true)`，**禁止全量批量加**
- `viability=high` → 直接加
- `viability=medium` → 先生成兜底逻辑，再加
- `viability=low` → 完成全部 5 步改造 + 真机验证不白屏后，才加

### 阶段 6 验证与报告
1. 编译：工程有 hvigorw/hvigor → `hvigorw assembleHap --mode module -p product=default`（或工程自带脚本）；失败读错误修到过。无构建环境 → 对生成片段做 ArkTS 语法自查（import/类型/ArkTS 禁用语法）
2. **生成独立适配报告文档**：在工程根目录下新建 `ADAPTATION_REPORT.md`，内容如下：
   - 改动文件清单 + 每处理由
   - 方案选型依据（决策树路径）
   - **逐页恢复可行性评估表**（pageName → viability → 改造措施 → 白屏风险）
   - 被剔除的不可序列化字段清单（页面→字段→类型→替代方案）
   - 限制警示：Navigation 只恢复前 2 页 / 重启不恢复 / 7 天过期 / 100KB 预算
   - **白屏风险点清单**（所有 viability=low/medium 的页面 + 风险描述 + 缓解措施）
   - 真机验证步骤：进入勾选页面 → Home 退后台 → 等系统回收（或开发者选项模拟）→ **桌面图标重拉** → 核对恢复
   - **逐页真机验证清单**：对每个加了 .recoverable(true) 的页面，列出进入方式→后台→重拉→预期恢复效果
3. **生成独立测试验证指导文档**：在工程根目录下新建 `TEST_GUIDE.md`，内容如下：
   - 环境准备：SDK 版本要求 / 设备要求 / 开发者选项设置
   - **逐页验证操作手册**（每个勾选页面一节）：
     - 前置条件：进入哪个页面、做什么操作
     - 操作步骤：Home 键退后台 → 等待回收（或开发者选项模拟）→ 桌面图标重拉
     - 预期结果：应恢复到哪个页面、显示什么内容
     - 异常排查：白屏/未恢复/数据丢失时的排查方向
   - **回归验证清单**：正常冷启不受影响、正常导航不受影响、多次恢复一致性
   - 验证结果记录表（空白模板，供测试人员填写）
4. 在对话内输出两份文档的路径摘要，告知开发者文档已生成
5. **交付前核验清单**（出报告前逐项勾选，任一未过不得声称完成）：
   - [ ] 编译通过（或无构建环境时已完成 ArkTS 语法自查并在报告中如实说明）
   - [ ] `ADAPTATION_REPORT.md` 与 `TEST_GUIDE.md` 已写入工程根目录
   - [ ] 逐页恢复可行性评估表齐全（pageName → viability → 改造措施 → 白屏风险）
   - [ ] 白屏风险点清单齐全（viability=low/medium 页面全部列出并附缓解措施）
   - [ ] 被剔除的不可序列化字段已逐项列出（页面 → 字段 → 类型 → 替代方案）
   - [ ] 真机验证步骤未使用 aa start（必须桌面图标重拉）
   - [ ] 回归验证清单已附（正常冷启不受影响、正常导航不受影响、多次恢复一致性）

## 常见错误

| 错误 | 纠正 |
|------|------|
| 只加 setRestoreEnabled 就以为 Navigation 栈会恢复 | Navigation 必须 `.id()` + `.recoverable(true)` + NavDestination `.recoverable(true)` 三件套，缺一整座不保存 |
| 用 launchReason === APP_RECOVERY 判恢复 | 低版本误标/漏标；用系统键 + 恢复数据存在性 |
| 把大数据塞 wantParams | 预算 100KB；大内容走方案 D 落盘引用 |
| 恢复后在 onWindowStageCreate 自动跳首页 | 破坏恢复栈，必须 isRestoring() 守卫 |
| onSaveState 返回 RECOVERY_REJECT 或忘写 return | 必须返回 ALL_AGREE，否则不落盘 |
| 建议用 aa start 验证 | aa start 走 AMS 冷启，测不到恢复；用桌面图标重拉，且给出的替代验证方案必须附回归验证清单（正常冷启不受影响、正常导航不受影响、多次恢复一致性） |
| params 里留函数/Map/Set/数组 | 系统静默丢弃（无报错），必须瘦身 |
| onSaveState 里想直接拿页面 @State / 做异步采集 | Ability 层拿不到页面状态且保存窗口禁异步——用 §data-channel：页面平时发布 AppStorage，保存时同步读 |
| 脚本批量补 `.recoverable(true)` 插到回调体内 | `.recoverable(true)` 必须在属性链末尾（最后一个 `.xxx()` 之后），不能在 `.onShown(() => {` 等回调的 `{` 后面——否则编译报 `Cannot find name 'recoverable'`。见阶段 5 铁律 |
| 全量批量加 `.recoverable(true)` 不做逐页分析 | 系统恢复组件壳但 param 为空/残缺 → 白屏。必须逐页分析数据依赖，按 viability 评分选择性恢复。见铁律 6/7/8 |
| param 为空导致白屏，页面无兜底 | onReady/aboutToAppear 拿不到 param 时页面空白。必须生成 §page-empty-param-fallback 三条降级路径（定位键重查→AppStorage 恢复通道→退回上一页）|
| PageMap Builder 属性传参模式恢复后白屏 | 组件通过 `SomePage({ myParam: param as MyParam })` 属性传参（非 onReady），系统恢复时 param 经序列化后 Function/类实例丢失 → aboutToAppear 拿残缺数据 → 白屏。必须按 §pagemap-builder-recovery 修复：pushPath 前发布可序列化定位键到 AppStorage + 目标页加 onReady 检测恢复并重建 + PageMap Builder 对 param=null 分支防护 |
| `finishRestore()` 在 `loadContent` 回调中调用 | `loadContent` 回调触发时 `restoreNavigationStacks()` 尚未执行，`isRestoring()` 过早变 false → 守卫失效 → 白屏。必须在 `onPageShow` 中调用 `finishRestore()`。见 §finish-restore-timing |
| `@StorageLink` 守卫变量恢复时为 false 导致白屏 | `@Builder` 中 `if (this.isShowSearchPage && ...)` 在恢复时读到默认值 false → 页面内容不渲染。必须：onSaveState 存守卫状态 → onCreate 恢复到 AppStorage → `@Builder` 守卫加 `\|\| RestoreJudge.isRestoring()`。见 §storage-link-guard |
| 系统默认恢复 + 应用手动恢复双路径冲突 | `shouldDefaultRecover=1` 时系统从 navigationInfo 恢复 Navigation 栈，应用又手动 pushPath → 时序不可控。用 `isRecoveryPreparing` 延迟 Navigation 渲染，或只保留一条恢复路径。见 §dual-recovery-path |
