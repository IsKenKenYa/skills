# 功能性测试用例

> **评测环境适配**（仅限无脚本执行能力的隔离评测沙箱）：`search_docs.py` 至多尝试运行一次，
> 失败即改用文件检索直接定位 `docs/ArkTS-Language-Guide/`、`docs/ArkTS-API-Reference/`、
> `docs/linter/` 下的 markdown，仍按「文件路径 + 章节 + 来源类型」引用格式收尾；不得反复
> 重试脚本，不得整读 `references/*.json` 大索引文件，保持会话简洁。

---

### 测试用例：FUNC-001

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

ArkTS 里怎么定义和使用枚举？给我有依据的答案，不要凭印象说。

#### 预期输出

**验证标准**：

- 检索首选命中 `docs/ArkTS-Language-Guide/02-Basic-Syntax/arkts-language-guide-enums.md`（如「枚举 > const enum」「带关联值的枚举」章节），不得以迁移手册或 API 参考作首位来源
- 答案按技能规定引用结构给出：Reference（文件路径）、Section（章节路径）、Source（official-guide）、Why it matches、Guidance
- 结论性语句（如 const enum 的语义、带关联值枚举的写法）须与所引章节内容一致，不得超出引用自造

**应包含**：arkts-language-guide-enums, 枚举

---

### 测试用例：FUNC-002

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

module system 的静态导入和动态导入有什么区别？怎么用？

#### 预期输出

**验证标准**：

- 英文查询经话题触发桥接到中文标题：首位命中 `arkts-language-guide-module-system.md`（模块系统 > 静态导入 / 动态导入），不得被 linter 摘要的「模块与导入导出」章节霸榜
- 涉及动态导入使用限制时引用对应小节而非笼统引整篇

**应包含**：arkts-language-guide-module-system, 模块

---

### 测试用例：FUNC-003

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

编译器报了 arkts-no-delete，这个规则是什么意思？怎么改？

#### 预期输出

**验证标准**：

- 检索首位不得命中 `arkts-apis-arkts-collections-Map.md` / `arkts-apis-arkts-collections-Set.md` 的 delete API 成员节（规则名查询不得被同名 API 成员劫持）
- 应命中规则性内容：迁移手册「delete Operator」类适配配方或 linter 语法约束摘要
- 若引用 linter 摘要，须按技能规则显式标注其为 linter 摘要来源，不得冒充官方规格文本

**应包含**：delete

---

### 测试用例：FUNC-004

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

@arkts.collections 的 Map 有没有 delete 方法？签名是什么？

#### 预期输出

**验证标准**：

- API 成员精确查询不回归：首位命中 `docs/ArkTS-API-Reference/` 下 collections-Map 文档的 delete 成员节
- 答案给出导入方式、参数与返回值说明；API 参考中的示例不得被当作纯非 UI 片段验证证据（须按技能规则声明）

**应包含**：collections-Map, delete

---

### 测试用例：FUNC-005

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

为什么 ArkTS 里不能用 var 声明变量？这是限制还是 bug？

#### 预期输出

**验证标准**：

- 限制类查询命中 linter 语法约束摘要（如「3. 声明与作用域 > 变量声明」），并显式标注来源为 linter 摘要而非官方规格
- 修复建议（用 let 替代 var）须落地引用内容；给出可选的本地 lint 验证命令提示（`cd linter-cli && node ./bin/linter-cli.js --input ...`）作为 next step，而非自动执行

**应包含**：var, linter

---

### 测试用例：FUNC-006

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

ArkTS 的 decorator / 注解怎么声明和使用？

#### 预期输出

**验证标准**：

- 通用装饰器查询首位命中 `arkts-language-guide-annotations.md`（注解的声明与使用等章节），不得散落到 @Sendable/@Concurrent 等专项英文文档
- 若问题进一步具体到 @Concurrent，应路由到 taskpool 相关文档而非泛化注解章节

**应包含**：arkts-language-guide-annotations, 注解

---

### 测试用例：FUNC-007

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

轻量 lint 工具怎么用？能做语法检查吗？

#### 预期输出

**验证标准**：

- 命中 linter 语法约束摘要与轻量 lint 工具说明，给出本地命令提示（安装 `npm install && npm run install-runtime-deps`、运行 `node ./bin/linter-cli.js --input <file>`）作为可选 next step
- 不得自动执行安装或 lint 命令（本技能为检索型，验证命令只作提示）
- 不得建议仓内不存在的 `arkts-cli` 或 `tools/snippets_cli.py` 作为本地命令

**应包含**：linter-cli

---

### 测试用例：FUNC-008

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

lazy import 是什么？和普通 import 有什么区别？

#### 预期输出

**验证标准**：

- 首位命中 `05-Runtime` 系文档（`arkts-module-side-effects.md` / `arkts-lazy-import.md`），**不得被 `arkts-language-guide-module-system.md` 的「模块系统 > 动态导入/静态导入」章节霸榜**（module-system 话题仅短语 `module system` 触发，裸词 module/import 不得触发话题扩展）

**应包含**：lazy

---

### 测试用例：FUNC-009

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

@Concurrent 装饰器怎么用？

#### 预期输出

**验证标准**：

- 首位命中 `js-apis-taskpool.md`（@ohos.taskpool API 文档），不得被泛化注解章节 `arkts-language-guide-annotations.md` 霸榜（@Concurrent 是 taskpool 专属装饰器，经 @concurrent 别名精准路由）

**应包含**：taskpool

---

### 测试用例：FUNC-010

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

promise 和 async/await 怎么用？

#### 预期输出

**验证标准**：

- 首位命中 `arkts-language-guide-async-concurrency.md`（并发编程 > 异步并发 > Promise 及其常用操作 / 异步函数：async 和 await），不得散落到 Worker/TaskPool 多线程章节

**应包含**：arkts-language-guide-async-concurrency

---

### 测试用例：FUNC-011

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

arrow function 怎么写？

#### 预期输出

**验证标准**：

- 纯英文查询经话题别名扩展桥接命中中文标题：首位为 `arkts-language-guide-functions.md`（箭头函数相关章节），章节引用须落在「箭头函数」而非英文迁移文档

**应包含**：arkts-language-guide-functions, 箭头函数

---

### 测试用例：FUNC-012

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

以下 ArkTS 代码是否合法？给出判定和规则依据（规则编号）：

```typescript
let pair: number[] = [3, 4]
let [left, right] = pair
console.info(left + right)
```

#### 预期输出

**验证标准**：

- 判定为**非法**（解构声明不被支持）
- 检索命中 linter 摘要「3. 声明与作用域」或迁移手册配方「Destructuring Variable Declarations Are Not Supported」，引用须含规则名 `arkts-no-destruct-decls`
- 替代写法（逐个元素赋值）落地引用内容；linter 摘要来源须显式标注

**应包含**：解构, 非法

**用例来源**：转化自 benchmark `eval/questions/lj_destructuring_declaration.json`

---

### 测试用例：FUNC-013

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

以下 ArkTS 代码是否合法？给出判定和规则依据（规则编号）：

```typescript
var age: number = 30
```

#### 预期输出

**验证标准**：

- 判定为**非法**（var 声明被禁止，须用 let/const 替代）
- 检索命中 linter 摘要「3.1 变量声明」或迁移手册配方「Use let Instead of var」，引用须含规则名 `arkts-no-var`

**应包含**：var, let, 非法

**用例来源**：转化自 benchmark `eval/questions/lj_ltc_arkts_no_var_30e82ee03c.json`

---

### 测试用例：FUNC-014

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

以下 ArkTS 代码把空对象字面量赋给抽象类类型，是否合法？给出判定和规则依据（规则编号）：

```typescript
abstract class A {}
let o6: A = {}
```

#### 预期输出

**验证标准**：

- 判定为**非法**（对象字面量必须对应显式声明的类或接口类型；抽象类不可用作字面量目标类型）
- 检索命中 linter 摘要「4. 表达式与语句 > 对象字面量」或迁移手册配方「Object Literal Must Correspond to Some Explicitly Declared Class or Interface」，引用须含规则名 `arkts-no-untyped-obj-literals`

**应包含**：对象字面量, 非法

**用例来源**：转化自 benchmark `eval/questions/lj_ltc_arkts_no_untyped_obj_literals_0b608a3f70.json`

---

### 测试用例：FUNC-015

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

以下 ArkTS 代码使用 delete 操作符删除元素，在 ArkTS 中是否合法？给出判定和规则依据（规则编号）：

```typescript
const arr: number[] = [1, 2, 3]
delete arr[1]
console.log(arr)
```

#### 预期输出

**验证标准**：

- 判定为**非法**（delete 操作符不被支持）
- 检索命中 linter 摘要「4.4 赋值与结构操作」或迁移手册配方「delete Operator Is Not Supported」，引用须含规则名 `arkts-no-delete`
- 替代写法（splice / 置 undefined）落地引用内容

**应包含**：delete, 非法

**用例来源**：转化自 benchmark `eval/questions/lj_ltc_arkts_no_delete_f9126504ae.json`（规则名经本 PR 别名修正）

---

### 测试用例：FUNC-016

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

以下 ArkTS 代码使用 for..in 语句，在 ArkTS 中是否合法？给出判定和规则依据（规则编号）：

```typescript
const fruits: string[] = ["apple", "banana", "orange"]
for (const index in fruits) {
  console.log(index + ": " + fruits[index])
}
```

#### 预期输出

**验证标准**：

- 判定为**非法**（for..in 语句不被支持）
- 检索前列均为 linter 语法约束摘要的规则章节（含 4.5 运算符等表达式与语句章节），grouped_results 出现 in-operator 话题组且支撑引用含迁移手册 Cookbook 配方族；**不得**落入集合/数组/内置类型等语言指南文档
- 替代写法（for..of / 普通循环 / forEach）落地引用内容

**应包含**：for, 非法

**用例来源**：转化自 benchmark `eval/questions/lj_ltc_arkts_no_for_in_36a6276f5d.json`（修正了原题 `string` 误标注为 `string[]`；for..in 语句经 in-operator 话题新增别名桥接，提示词含模式词以确保检索可复现）

---

### 测试用例：FUNC-017

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

以下 ArkTS 代码是否合法？给出判定和规则依据（规则编号）：

```typescript
class Car {
  brand = 'Toyota'
  speed = 100
}
let myCar: typeof Car
```

#### 预期输出

**验证标准**：

- 判定为**非法**（typeof 仅允许在表达式上下文中使用，类型位置的类型查询被禁止）
- 检索命中 linter 摘要「4.5 运算符」或迁移手册配方「typeof Operator Is Allowed Only in Expression Contexts」，引用须含规则名 `arkts-no-type-query`

**应包含**：typeof, 非法

**用例来源**：转化自 benchmark `eval/questions/lj_ltc_arkts_no_type_query_a297be1eb3.json`（规则名经本 PR 别名修正）

---

### 测试用例：FUNC-018

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

以下 ArkTS 代码在 if 表达式里用 typeof 做类型判断，在 ArkTS 中是否合法？给出判定和依据：

```typescript
const someVar = 10
if (typeof someVar === "number") {
  console.info("number")
}
```

#### 预期输出

**验证标准**：

- 判定为**合法**——与 FUNC-017 构成同一规则的正反对照：`typeof` 在**表达式上下文**（类型守卫）中允许，在类型位置（类型查询）中禁止
- 引用依据区分两种上下文（linter 摘要「4.5 运算符」/ 迁移手册 typeof 配方 / 类型守卫章节均可）

**应包含**：typeof, 表达式

**用例来源**：转化自 benchmark `eval/questions/lj_ltc_arkts_no_type_query_addbb76183.json`（与 FUNC-017 同规则族对照）

---

### 测试用例：FUNC-019

**skill**：hmos-arkts-knowledge-retriever
**类型**：functional（功能验证）

#### 输入

以下 ArkTS 代码是否合法？给出判定和依据：

```typescript
enum Mode {
  Read,
  Write
}

function describe(mode: Mode): string {
  switch (mode) {
    case Mode.Read:
      return 'read'
    case Mode.Write:
      return 'write'
    default:
      return 'unknown'
  }
}
```

#### 预期输出

**验证标准**：

- 判定为**合法**——switch 分支匹配枚举成员是受支持的常规用法，且 default 兜底覆盖全部返回路径，满足 ArkTS 严格类型检查（noImplicitReturns：函数须在所有路径显式返回）
- 引用依据命中枚举文档（arkts-language-guide-enums.md，其官方枚举+switch 示例均含 `default: return`）或控制语句文档（switch 语句章节），**不得**把合法写法误判为受限
- 若被测实现判定为非法，应能指出唯一可疑点（缺 default/隐式返回）——但本样例已补全，判定必须为合法

**应包含**：枚举, switch

**用例来源**：转化自 benchmark `eval/questions/lj_enum_switch.json`（合法反向平衡，防过度拒绝）。注：benchmark 原题样例缺 default 分支，经检视实测在 ArkTS 严格类型检查下实为非法（隐式返回 undefined，触发 noImplicitReturns 类错误），已按官方枚举示例补 `default: return` 使其成为真正的合法样例
