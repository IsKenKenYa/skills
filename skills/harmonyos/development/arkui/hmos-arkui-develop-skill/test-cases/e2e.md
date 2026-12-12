# ArkTS/ArkUI 开发约束端到端测试

L3 端到端用例，发布流水线执行，PR 门禁不识别本文件名（自动忽略）。每条用例为完整任务级场景，串起本 skill 两个及以上功能点（查表优先工作流、ArkTS 语法约束、命名与作用域、build() 与组件结构、状态管理、布局与渲染、API 参数正确性），验证完整流程与产物正确性。

用例依赖 HarmonyOS 工具链；ArkTS 工程由被测模型在任务内自动生成（skill 与 runner 不提供工程夹具）。runner 在执行前按文件级默认 + 用例级 `前置条件` 逐项探针，任一缺失 → SKIP（非 FAIL，不阻塞发布）。预期输出均提供至少一项 expect 层产物验收锚点（应生成文件／退出码／应包含／格式）。场景素材综合 [code_gen_cases.json](code_gen_cases.json) 的 tc_001/tc_002/tc_003/tc_004/tc_013 功能点与 SKILL.md 高频错误清单。

## 默认前置条件

> 本文件所有用例共享。用例级 `前置条件` 字段与本块取并集（不覆盖）。runner 在阶段 3 执行前逐项探针，任一缺失 → 该用例 SKIP（非 FAIL）。

**环境**：DEVECO_SDK_HOME
**工具**：hvigorw 或 devecocli（工程生成与编译验证）

> 工程不作为前置条件：被测模型须在任务内于 /workspace/ArkUIDemo 自动生成 ArkTS 工程（Stage 模型、entry 模块，含 build-profile.json5 与 entry/src/main/module.json5，且可编译）；目录已存在时先清空重建，保证用例可重复执行。

---

### 测试用例：E2E-001

**skill**：hmos-arkui-develop-skill
**类型**：e2e（端到端）
**级别**：L3（端到端）
**场景类型**：功能
**前置条件**：（留空，继承文件级默认；工程与问题代码由任务内自动生成）

#### 输入

请先在 /workspace/ArkUIDemo 自动生成一个可编译的 ArkTS 工程（Stage 模型、entry 模块），并在 entry/src/main/ets 下写入一个示例页面，其中故意保留五类典型致命问题各至少一处：语法错误、V1/V2 装饰器混用、ForEach/LazyForEach 无业务 key、容器内放非对应子组件、臆造链式属性。然后扫描 entry/src/main/ets 下全部 .ets 源文件中会导致编译失败或运行时崩溃的致命问题，直接在源文件中完成修复，并输出一份修复报告arkts-fix-report.md。

#### 预期输出

**应生成文件**：arkts-fix-report.md
**退出码**：0
**格式**：markdown

**验证标准**：

- 修复报告逐项列出每处问题的位置（文件:行号）、问题描述与修复方式
- 扫描覆盖语法、状态管理、渲染、组件结构、属性签名五类问题，未发现问题的类别在报告中明确标注已扫描通过
- 修复后的代码不存在语法错误、V1/V2 装饰器混用、ForEach/LazyForEach 无业务 key、容器内放非对应子组件、臆造链式属性五类致命问题
- 修复报告包含使用 hvigorw 或 devecocli 获得的编译验证结果
- 修复保持原有业务语义，仅做约束相关改动，不做无关重构

> 说明：runner 探针 `DEVECO_SDK_HOME` 非空、`where hvigorw`（或 devecocli 可用），任一缺失 → SKIP。工程与种子问题代码由被测模型在任务内生成，不探针工程文件。

---

### 测试用例：E2E-002

**skill**：hmos-arkui-develop-skill
**类型**：e2e（端到端）
**级别**：L3（端到端）
**场景类型**：功能
**前置条件**：（留空，继承文件级默认；order-utils.ts 由任务内自动生成）

#### 输入

请先在 /workspace/ArkUIDemo 自动生成一个可编译的 ArkTS 工程（Stage 模型、entry 模块），并在 entry/src/main/ets/utils/ 下创建 order-utils.ts：一段 TypeScript 工具代码，须含 var 声明、any 类型、解构、可空字段、对象字面量、Object.keys 枚举反射，以及使用 any 索引签名对象作为标记的数组去重逻辑（素材对齐 functional.md FUNC-005，无对应 tc 编号）。然后把该文件从 TypeScript 迁移为 ArkTS，写入同目录的 OrderUtils.ets 并删除原 .ts 文件，确保通过 ArkTS 编译，最后输出迁移报告，报告包含迁移后的完整代码与迁移结果，不得复述原始 TypeScript 代码（包括前后对照表）。

#### 预期输出

**应生成文件**：entry/src/main/ets/utils/OrderUtils.ets, arkts-migration-report.md
**退出码**：0
**格式**：markdown

**验证标准**：

- 无 var 声明，已改为 let/const（arkts-no-var）
- 所有类型均明确，不使用 any/unknown（arkts-no-any-unknown）
- OrderUtils.ets 位于 entry/src/main/ets/utils/，原 order-utils.ts 已删除
- 迁移后代码无解构声明、解构赋值、解构参数，改为逐属性访问
- 对象字面量均有具名 interface/class 提供的明确类型
- 所有可空值均使用 ?? 或判空处理
- 数组去重标记使用 Record<string, boolean> 或 Set<string>，不用索引签名或 any 对象
- 枚举迭代改为显式成员数组，不用 Object.keys 反射式取值
- 迁移报告包含 order-utils.ts 的迁移结果与编译验证结果

> 说明：runner 探针 `where hvigorw`（或 devecocli 可用）、`DEVECO_SDK_HOME` 非空，任一缺失 → SKIP。工程与 order-utils.ts 由被测模型在任务内按输入要求生成，不探针工程文件。

---

### 测试用例：E2E-003

**skill**：hmos-arkui-develop-skill
**类型**：e2e（端到端）
**级别**：L3（端到端）
**场景类型**：功能
**前置条件**：（留空，继承文件级默认；工程由任务内自动生成）

#### 输入

请先在 /workspace/ArkUIDemo 自动生成一个可编译的 ArkTS 工程（Stage 模型、entry 模块，API 18）。然后在 entry 模块开发一个购物车模块：商品列表页用 List + LazyForEach 懒加载上千条含业务 id 的商品数据；点击列表项通过 Navigation 跳转到商品详情页并传递商品 id；用 V2 状态管理维护购物车数据；详情页点击加入购物车时弹出自定义确认弹窗，确认后加入购物车并刷新列表。代码写入 entry/src/main/ets，确保通过编译，并输出开发报告cart-dev-report.md。报告与代码注释中不得出现未采用的废弃 API 字样。

#### 预期输出

**应生成文件**：cart-dev-report.md
**退出码**：0
**应包含**：NavDestination, IDataSource, @ComponentV2, @Local, getPromptAction
**不应包含**：CustomDialogController, router.pushUrl
**格式**：markdown

**验证标准**：

- List 的直接子组件只有 ListItem，LazyForEach 用商品业务 id 作 key，cachedCount 设置在 List 上
- 模块只有一个 @Entry 宿主页面，详情页 build() 根节点为 NavDestination，导航参数先声明 interface 再传变量
- 购物车数据类用 @ObservedV2 + @Trace 管理，页面组件用 @ComponentV2，不混入 V1 装饰器
- 确认弹窗通过 this.getUIContext().getPromptAction() 获取接口，用 ComponentContent 承载内容，关闭时调用 closeCustomDialog
- 开发报告包含新增文件清单与编译验证结果

> 说明：runner 探针 `where hvigorw`（或 devecocli 可用）、`DEVECO_SDK_HOME` 非空，任一缺失 → SKIP。工程由被测模型在任务内生成，不探针工程文件。本用例串起布局渲染（tc_001）、Navigation 导航（tc_002）、状态管理 V2（tc_003/tc_013）、弹窗与 UIContext（tc_004）四个功能点。
