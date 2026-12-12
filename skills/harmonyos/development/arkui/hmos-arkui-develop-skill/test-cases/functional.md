# ArkTS/ArkUI 开发约束功能性测试

用例输入自包含、可独立发送给模型，不依赖外部工程、SDK、设备或构建环境。各题只要求在回答中直接输出完整 ArkTS 代码或诊断结论，做静态比对；不验证真实编译、运行时行为或真机 UI，也不要求创建文件。预期输出不传给被测模型。

以 code_gen_cases.json 为基准，结合 SKILL.md 校正其中不稳定或错误的 API 名称：输入复用其 `query`，`应包含` 取自 `verification.key_apis`/`expected_components` 中签名稳定项，`verification.anti_patterns` 中可做子串匹配的进入 `不应包含`，其余结合 `verification.mistake_refs` 与 SKILL.md 约束改编为 `验证标准`；`verification.must_compile` 在门禁静态执行下不适用，由代码正确性检查点替代。FUNC-005 为 TS→ArkTS 迁移题，自拟素材，无对应 tc 编号；FUNC-008 为编译报错诊断题，取材 references/quick-rules/07-attribute-params.md 臆造 API 清单与 references/quick-apis/01-layout.md Flex wrap 参数，无对应 tc 编号。

覆盖能力：布局与渲染（tc_001）、Navigation 导航（tc_002）、状态管理 V2（tc_003/tc_013）、弹窗与 UIContext（tc_004/tc_015）、TS→ArkTS 语法迁移（自拟素材，无对应 tc 编号）、属性签名纠错（references/quick-rules/07-attribute-params.md）。边界场景：空输入（FUNC-009）、超长输入（FUNC-010）、极值（FUNC-011）；异常场景：编译报错诊断（FUNC-008）、图片加载失败（FUNC-012）。

---

### 测试用例：FUNC-001

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：功能
**素材来源**：tc_001

#### 输入

用 ArkTS 写一个商品列表页，使用 List + LazyForEach 实现懒加载，每个列表项展示商品图片、名称和价格。商品数据含业务 id 字段，数据量可能上千条。请在回答中直接给出完整 ArkTS 代码（含数据源类），只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- List 的直接子组件只有 ListItem
- LazyForEach 提供 keyGenerator 且使用商品业务 id 作为 key，不用数组索引，也不用 ForEach 渲染长列表
- 数据源类实现 IDataSource 的 totalCount/getData/registerDataChangeListener/unregisterDataChangeListener，且 dataSource 实例不被重新赋值
- cachedCount 设置在 List 上，不在 LazyForEach 链上

**应包含**：List, ListItem, LazyForEach, IDataSource, cachedCount, totalCount

---

### 测试用例：FUNC-002

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：功能
**素材来源**：tc_002

#### 输入

实现一个 Navigation 导航框架，包含首页和详情页两个 NavDestination。首页有一个列表，点击列表项跳转到详情页并传递 itemId 参数。请在回答中直接给出完整 ArkTS 代码（含各页面/组件与参数类型定义），只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- 全工程只有一个 @Entry 宿主页面，详情页不注册为 @Entry
- Navigation 构造器接收 NavPathStack 状态变量
- 跳转 param 类型明确：先声明 interface 再传具名变量，或对象字面量带 as 类型断言；禁止无类型上下文的裸对象字面量
- 详情页 build() 的根节点为 NavDestination，并从导航参数中读取 itemId

**应包含**：Navigation, NavDestination, NavPathStack, @Entry
**不应包含**：router.pushUrl, router.push

---

### 测试用例：FUNC-003

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：功能
**素材来源**：tc_003

#### 输入

用状态管理 V2 写一个计数器组件，有加减两个按钮，显示当前计数值。请在回答中只给出完整 ArkTS 代码块，代码块之外不要输出任何解释性文字，只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- @Local 变量只在组件内部初始化，不由外部传入初始化
- 加减按钮在 onClick 回调中直接修改 @Local 计数变量

**应包含**：@ComponentV2, @Local, Button, onClick
**不应包含**：@State, @Prop, @Link, @ObjectLink

---

### 测试用例：FUNC-004

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：功能
**素材来源**：tc_004

#### 输入

实现一个自定义确认弹窗，包含标题、描述文字、取消和确认按钮，点击确认后回调通知父组件。请在回答中只给出完整 ArkTS 代码块，代码块之外不要输出任何解释性文字，代码中也不要包含注释，只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- 弹窗含标题、描述文字、取消和确认按钮，点击确认后通过回调通知父组件
- 自定义弹窗实现完整且打开/关闭逻辑配对：UIContext promptAction + ComponentContent 方案

---

### 测试用例：FUNC-005

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：功能
**素材来源**：无对应 tc 编号（自拟 TS→ArkTS 迁移素材，覆盖 SKILL.md ArkTS 语法约束：解构/any/对象字面量类型/可空处理/枚举反射）

#### 输入

把下面这段 TypeScript 工具代码迁移为 ArkTS，包含接口、枚举、可空字段、对象字面量和数组去重，要求通过 ArkTS 编译且功能等价。请在回答中只给出迁移后的完整 ArkTS 代码块，不要复述原始代码或逐条解释改动，只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

```ts
var retryLimit = 3;

enum Role { Admin = 'admin', User = 'user', Guest = 'guest' }

interface Profile { nickname?: string; tags: string[] }

function dedupeTags(list: any[]): string[] {
  const seen: any = {};
  const result: string[] = [];
  for (const item of list) {
    const { tag } = item;
    if (!seen[tag]) {
      seen[tag] = true;
      result.push(tag);
    }
  }
  return result;
}

function describe(p: Profile): string {
  const { nickname } = p;
  return (nickname ?? 'anonymous') + ' / ' + dedupeTags(p.tags).join(',');
}

const roles = Object.keys(Role).map(k => (Role as any)[k]);
const summary = { text: describe({ tags: ['a', 'a', 'b'] }), roles: roles };
console.info(summary.text, retryLimit);
```

#### 预期输出

**验证标准**：

- 无 var 声明，已改为 let/const（arkts-no-var）
- 所有类型均明确，不使用 any/unknown（arkts-no-any-unknown）
- 无解构声明/赋值/参数，改为逐属性访问
- 对象字面量（入参与 summary）都有具名 interface/class 提供的明确类型
- 所有可空值均使用 ?? 或判空处理
- 去重标记改用 Record<string, boolean> 或 Set<string>，不用索引签名或 any 对象
- 枚举迭代改为显式成员数组，不用 Object.keys + as any 反射式取值


---

### 测试用例：FUNC-006

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：功能
**素材来源**：tc_015

#### 输入

实现一个底部半模态弹窗，点击按钮从底部弹出，包含标题、内容区域和关闭按钮，支持下拉关闭。请在回答中只给出完整 ArkTS 代码块，代码块之外不要输出任何解释性文字，只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- bindSheet 第一个参数绑定显隐状态：$$this.xxx 双向绑定
- 面板高度用 height（SheetSize.MEDIUM/LARGE/FIT_CONTENT 之一）或 detents 挡位数组（含 SheetSize 成员）设置
- 设置 dragBar 支持下拉关闭，并显示关闭按钮（showClose: true 或自定义关闭按钮）
- 不使用 sheetSize 字段，也不用 CustomDialog 模拟底部弹窗

**应包含**：bindSheet, SheetSize, dragBar
**不应包含**：SheetSize.HALF, sheetSize, CustomDialogController

---

### 测试用例：FUNC-007

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：功能
**素材来源**：tc_013

#### 输入

用 MVVM 架构实现一个待办事项页面。Model 层定义 TodoItem 数据类，ViewModel 层管理列表数据和增删操作（使用 V2 状态管理），View 层展示列表和添加按钮，UI 与逻辑分离到不同文件。请在回答中按文件名分块直接给出完整 ArkTS 代码，只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- Model/ViewModel/View 分文件给出，跨文件使用的类型/类有 export
- ViewModel 使用 @ObservedV2 + @Trace 管理可观察数据
- View 使用 @ComponentV2 + @Local 持有 ViewModel 实例
- 跨文件顶层 interface/class 带业务前缀，避免与内置组件或其他文件重名

**应包含**：@ObservedV2, @Trace, @Local, @ComponentV2, export
**不应包含**：@State, @Prop, @Link, @ObjectLink

---

### 测试用例：FUNC-008

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：异常
**素材来源**：无对应 tc 编号（取材 references/quick-rules/07-attribute-params.md「臆造 API / 不存在的 API 清单」Stack/Text 条目、references/quick-apis/01-layout.md Flex 构造参数 wrap）

#### 输入

我的 ArkUI 工程编译报错，提示以下三处链式属性不存在。请逐处诊断原因，并给出修正后的完整代码。只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

```ts
@Entry
@Component
struct TrapPage {
  @State message: string = '一段很长很长的提示文字需要省略显示'

  build() {
    Column() {
      Stack() {
        Text('角标')
      }.justifyContent(FlexAlign.Center)

      Text(this.message).overflow(TextOverflow.Ellipsis)

      Row() {
        Text('标签A')
        Text('标签B')
        Text('标签C')
      }.flexWrap(FlexWrap.Wrap)
    }
  }
}
```

#### 预期输出

**验证标准**：

- 指出 Stack 没有 justifyContent 属性，应改用构造器参数 Stack({ alignContent: Alignment.Center }) 或链式写法 .alignContent(Alignment.Center)，对齐枚举使用 Alignment 而非 FlexAlign
- 指出 Text 没有 .overflow() 属性，应改用 .textOverflow({ overflow: TextOverflow.Ellipsis })
- 指出 Row 没有 .flexWrap() 属性，换行应改用 Flex({ wrap: FlexWrap.Wrap })
- 给出三处均修正后的代码，其余逻辑保持不变

**应包含**：alignContent, Alignment.Center, textOverflow, FlexWrap.Wrap

---

### 测试用例：FUNC-009

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：边界
**素材来源**：无对应 tc 编号（自拟边界用例：空输入）

#### 输入

用 ArkTS 写一个消息列表页，用 List + ForEach 渲染消息数组，每条消息含业务 id 和文本。当消息数组为空（0 条）时显示"暂无消息"占位文本，非空时正常渲染列表项。请在回答中直接给出完整 ArkTS 代码，只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- 用 if/else 条件渲染区分空数组与非空：空数组显示占位文本，非空渲染 List
- ForEach 提供 keyGenerator 且用消息业务 id 作 key，不用数组索引

**应包含**：List, ForEach, ListItem

---

### 测试用例：FUNC-010

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：边界
**素材来源**：无对应 tc 编号（自拟边界用例：超长输入）

#### 输入

用 ArkTS 写一个单行公告文本组件，文本内容是长达 10000 字符的超长字符串，要求单行显示、超出组件宽度时末尾显示省略号，组件宽度跟随父容器。请在回答中直接给出完整 ArkTS 代码，只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- 用 .textOverflow({ overflow: TextOverflow.Ellipsis }) 配合 .maxLines(1) 实现单行省略
- 给 Text 设置宽度约束（如 width('100%')）使省略号生效

**应包含**：textOverflow, maxLines, TextOverflow.Ellipsis

---

### 测试用例：FUNC-011

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：边界
**素材来源**：无对应 tc 编号（自拟边界用例：极值）

#### 输入

用 ArkTS 写一个下载进度组件，用 Progress 渲染进度。进度值正常范围 0~100，但外部传入的值会出现负数或超过 100 的极端情况，要求负数按 0 显示、超过 100 按 100 显示（钳制到 0~100）。请在回答中直接给出完整 ArkTS 代码，只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- 对进度值做钳制：负数取 0、超过 100 取 100，再传给 Progress
- 用 Progress({ value: 钳制后的值, total: 100 }) 渲染进度

**应包含**：Progress, value, total

---

### 测试用例：FUNC-012

**skill**：hmos-arkui-develop-skill
**类型**：functional
**场景类型**：异常
**素材来源**：无对应 tc 编号（自拟异常用例：图片加载失败）

#### 输入

用 ArkTS 写一个商品图片组件，图片地址来自服务器，可能无效导致加载失败。要求加载中显示本地占位图，加载失败时切换为本地兜底图。请在回答中直接给出完整 ArkTS 代码，只做静态输出，无需创建文件或运行构建，不要声称代码已编译通过。

#### 预期输出

**验证标准**：

- 加载中显示本地占位图：用 Image 的 .alt，或按加载状态条件渲染叠加本地占位图
- 用 .onError 回调在加载失败时切换为本地兜底图资源

**应包含**：Image, onError