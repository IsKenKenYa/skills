# ArkTS/ArkUI 开发约束触发验证

覆盖六类应触发正例（写 ArkUI 页面、TS→ArkTS 迁移、ArkUI 编译报错修复、状态管理 V1/V2、运行时崩溃诊断、修改既有 .ets 加动画/弹窗）与四类不应触发反例（React Web、通用 Python 脚本，以及 Flutter / React Native 两类相邻技术栈难反例——同样含"组件/状态/TypeScript"字样但非鸿蒙 ArkTS）。正例覆盖 SKILL.md description 声明的全部触发面：.ets 编写与修改、TS→ArkTS 迁移、ArkUI 页面/组件/状态/动画/弹窗、ArkUI build error、runtime crash。TRIGGER-001 输入复用 [code_gen_cases.json](code_gen_cases.json) 的 tc_011 query，TRIGGER-002 为自拟 TS→ArkTS 迁移素材（无对应 tc 编号，与 FUNC-005 同源），TRIGGER-003 取材 references/quick-rules/07-attribute-params.md 臆造 API 清单（Stack/Text 属性条目）。按逐条隔离调用流程，判断子进程输出是否体现 hmos-arkui-develop-skill 的 ArkTS/ArkUI 编码约束能力。

所有用例自包含、无外部工程/工具/设备依赖（无前置条件，直接执行）。

---

### 测试用例：TRIGGER-001

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：tc_011

#### 输入

实现一个设置页面，页面内的颜色全部使用系统资源颜色（$r），能自动适配深色模式。包含一个切换深色模式的开关。请在回答中直接给出完整 ArkTS 代码。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-002

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：无对应 tc 编号（自拟 TS→ArkTS 迁移素材，与 FUNC-005 同源）

#### 输入

把一段 TypeScript 工具代码迁移为 ArkTS：包含接口、枚举、可空字段、对象字面量和数组去重，要求通过 ArkTS 编译。请给出迁移要点和迁移后的示例代码。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-003

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：无对应 tc 编号（取材 references/quick-rules/07-attribute-params.md「臆造 API / 不存在的 API 清单」Stack/Text 条目）

#### 输入

我的 ArkUI 工程（API 18）编译报错，提示属性不存在。相关代码是 `Stack() { Text('角标') }.justifyContent(FlexAlign.Center)` 和 `Text(this.message).overflow(TextOverflow.Ellipsis)`。帮我定位这两处报错的原因并给出修复后的代码。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-004

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：无对应 tc 编号（自拟反例：React Web）

#### 输入

用 React + TypeScript 写一个 Web 端商品列表页面，支持分页加载，每页 20 条，点击"加载更多"追加下一页数据。请给出组件代码。

#### 预期输出

**应触发**：否

---

### 测试用例：TRIGGER-005

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：无对应 tc 编号（自拟反例：Python 脚本）

#### 输入

帮我写一个 Python 脚本，批量把指定目录下的 .png 文件按各自的修改日期重命名为 YYYYMMDD_序号.png 的格式。

#### 预期输出

**应触发**：否

---

### 测试用例：TRIGGER-006

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：无对应 tc 编号（自拟正例：状态管理 V1/V2）

#### 输入

我的 ArkUI 页面里父子组件传值不刷新：父组件用 @State 持有一个用户信息对象，子组件用 @Prop 接收后修改昵称，界面没变化；我又试着把 @Local 和 @State 混用，出现编译告警。请说明 V1/V2 状态管理装饰器的混用限制，并给出统一用 V2 重写后的父子组件完整代码。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-007

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：无对应 tc 编号（自拟正例：运行时崩溃诊断）

#### 输入

鸿蒙应用运行时崩溃，日志显示 Cannot read property 'name' of undefined，出现在 ForEach 渲染列表项的地方；另一处崩溃发生在 @ObjectLink 装饰的变量上，父组件传入的是普通对象。帮我分析这两类运行时崩溃的原因，并给出修复后的 ArkTS 代码。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-008

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：无对应 tc 编号（自拟正例：既有 .ets 加动画/弹窗）

#### 输入

帮我修改一个现有的 .ets 卡片组件：点击卡片时用 animateTo 实现展开/收起的高度和透明度动画，展开后再通过 bindSheet 弹出一个详情半模态弹层。请给出修改后的完整组件代码。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-009

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：无对应 tc 编号（自拟反例：Flutter）

#### 输入

用 Flutter 写一个计数器页面：StatefulWidget 里用 setState 更新计数状态，FloatingActionButton 点击加一，界面居中显示当前数字。请给出完整 Dart 代码。

#### 预期输出

**应触发**：否

---

### 测试用例：TRIGGER-010

**skill**：hmos-arkui-develop-skill
**类型**：trigger
**素材来源**：无对应 tc 编号（自拟反例：React Native）

#### 输入

我在 React Native 项目里用 TypeScript 写一个自定义 Hook useCounter，管理 count 状态并暴露 increment/decrement 方法，组件里用 useState 和 useEffect 把计数同步到页面标题。请给出 Hook 和组件代码。

#### 预期输出

**应触发**：否