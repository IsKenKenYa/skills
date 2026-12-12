---
name: hmos-arkui-develop-skill
description: REQUIRED before writing the first .ets file of a session. API quick-reference for HarmonyOS ArkTS/ArkUI development. Load this skill when writing or modifying .ets files, porting TypeScript to ArkTS, or building any ArkUI page, component, layout, navigation, dialog, state-driven UI, or animation. Covers ArkTS linter rules, forbidden syntax, null safety, struct/@Component constraints, V1/V2 state management, rendering control, API parameter correctness, and UI quality. Triggers — .ets, ArkTS, ArkUI, HarmonyOS, struct, @Component, TS-to-ArkTS migration, ArkUI build error, runtime crash.
license: MIT
metadata:
  version: "6.0.0"
  author: fanglin
---

# ArkTS/ArkUI 编码约束

本技能是 ArkTS/ArkUI 的**框架语义与 API 查表索引**：语言、类型、导入、属性枚举等基础规则可能已由宿主内置规则覆盖；本技能补充 ArkUI 特有约束与签名。

> **版本基线**：文中以 `API x+` 标注最低版本，需与工程 `compileSdkVersion` 对齐。签名冲突时以 SDK `component/*.d.ts` 为准。

## 加载策略（每个会话一次）

1. 写第一个 `.ets` 前，读 [core-traps.md](references/core-traps.md)：A/B 必须逐条核对（宿主规则可能只覆盖一部分），C/D/E 直接对应首编和重复失败。
2. 需要签名时，用下方交叉索引定位，Grep 一张卡片（≤50 行）；用到非 UI SDK（image/fileIo/wantAgent/abilityAccessCtrl/Router/PixelMap/GestureEvent）先读 [sdk-traps.md](references/sdk-traps.md)；不要整读 `quick-apis` 大文件。
3. **代码写完后、build 前**：运行 `bash <本 skill 目录>/scripts/trap_scan.sh .`（自动选 node / DevEco 自带 node / python3；shell 不是 bash 时直接 `node .../trap_scan.mjs .` 或 `python3 .../trap_scan.py .`）。exit 0 再 build；exit 1 先修；exit 2 表示无 node/python3，按 core-traps D 手动检查。
4. 编译报错时：先读 core-traps D/E，读完整日志，改完所有报错再重建；需要规则时读对应 `quick-rules` 文件，每个任务最多 2 个。
5. 同一会话不重复读已读文件；`00-arkts-syntax`、`01-import`、`04-build`、`07-attribute-params` 默认只作深查（关键 import/定义/build/属性项已收进 core-traps A/B；需要完整 kit 表时再读 `01-import`）。
6. 返回前按 core-traps D 段逐条自检；配置类改动先看 C 段。

## 与宿主内置 ArkTS 规则的关系

当前上下文可能已包含宿主内置的 ArkTS 规则（有的 agent 默认加载，有的复制在某个 `SKILL.md` 或系统提示中）。重叠部分不要重复执行；冲突按 [core-traps.md](references/core-traps.md) 的「裁决」节处理：`if/else` 条件渲染合法；API 18+ 全局接口走 `UIContext`、新页面用 `Navigation`；`List.alignListItem` 用 `ListItemAlign`；签名以 `d.ts` 为准。

若上下文没有宿主规则，以 `core-traps.md` A/B 两段 + 本 skill 的规则文件为准。

## API 与规则交叉索引

> `01-layout` 等 API 文件在 `references/quick-apis/`；`12-layout` 等规则文件在 `references/quick-rules/`。

| 写这些组件/功能时 | API 文件（按需） | 规则文件（按需） |
|---|---|---|
| List / Grid / WaterFlow / Tabs / Scroll | 01-layout | 12-layout（子组件约束）+ 06-rendering（ForEach/LazyForEach/Repeat） |
| Navigation / NavDestination | 12-navigation | 08-navigation（单 @Entry、pushPath param、NavDestination 根节点） |
| module.json5 / router_map.json | — | quick-rules/08-navigation（router_map 用法）+ core-traps C（字段/枚举校验） |
| image / fileIo / wantAgent / abilityAccessCtrl / Router / GestureEvent | — | sdk-traps.md（类型/命名空间/属性陷阱） |
| @State/@Link/@Prop/@Local/@Param 等 | 08-state-decorators | 05-state（V1/V2 混用、@Builder 传参、@ObjectLink 限制） |
| Button / Text / Image / TextInput | 02-basic-components | 07-attribute-params（报错时查；基础属性约束见 core-traps A） |
| DatePicker / TimePicker / TextPicker | 04-selectors | 07-attribute-params（构造参数字段名报错时） |
| AlertDialog / ActionSheet / bindSheet | 11-dialog-menu | 09-dialog（堆叠、`$$`、SheetSize） |
| animateTo / transition | 09-animation | 07-attribute-params（curve 报错时） |
| 手势 / 拖拽 | 10-gesture | 11-extension（手势绑定、拖拽冲突） |
| import / router / promptAction | — | 01-import（基础导入若宿主已覆盖则跳过）+ 02-uicontext（全局接口替换） |

- 本表未覆盖的组件/规则：查 [quick-apis/_index.md](references/quick-apis/_index.md) / [quick-rules/_index.md](references/quick-rules/_index.md) 定位，不要整读。
- 代码风格见 [style-guide.md](references/style-guide.md)。
