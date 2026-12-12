# ArkTS/ArkUI 开发约束对比测试（V-set）

with_skill / without_skill 价值对比用例，发布前与 nightly 执行，PR 门禁不识别本文件名（自动忽略）。每条用例通过 `引用用例` 复用 [functional.md](functional.md) 既有用例的输入与预期（单一事实源，不复制内容）；单轮 PASS/FAIL 判定复用引用用例的 expect 层 + judge 层短路协议。with/without 各执行 5 次（固定），同一结论 ≥4/5 → 该侧结论成立，否则 FLAKY；ERROR 计为该次 FAIL。象限映射、根因判定与 skill 退役判定由执行器按 SKILL.md 自动执行。

本 skill 的差异化价值集中在：UIContext 弹窗新范式、ArkTS 特有编译约束、易臆造 API 的准确签名。V-set 选取 3 条基线不可达用例做价值证明（预期象限①），1 条基线可达用例做回归（预期象限②）。

## 默认前置条件

> 本文件所有用例共享。V-set 用例前置条件 = 文件级默认 ∪ 引用用例的 `前置条件`，with/without 两侧探针同一份前置条件，确保两侧仅差 skill 知识注入这一变量。
>
> 本文件无文件级默认依赖：引用的 functional.md 用例均为自包含静态代码输出，无外部工程、SDK、设备依赖，两侧均无需探针即可执行。

---

### V-set 用例：V-001

**skill**：hmos-arkui-develop-skill
**类型**：benchmark（with/without 对比）
**引用用例**：FUNC-004（functional.md）
**前置条件**：（留空，继承引用用例 FUNC-004——纯静态代码输出，无外部依赖）
**难度定位**：基线不可达
**理由**：API 18 自定义弹窗的正确范式是 this.getUIContext().getPromptAction() + ComponentContent + openCustomDialog/closeCustomDialog；基线模型训练数据以旧式 CustomDialogController 写法为主，预期 without 侧沿用废弃控制器或缺少 UIContext 获取链路，命中引用用例 FUNC-004 的验证标准而 FAIL，落入象限①（价值证明）

#### 预期判定

**without 预期结果**：FAIL
**with 预期结果**：PASS
**预期象限**：①
**预期 FAIL 主因**：WRONG（使用 CustomDialogController 旧范式，未走 UIContext 弹窗接口）

#### 对比指标

| 指标 | 预期对比方向 |
|------|------|
| Token 用量 | 持平（with 侧注入 SKILL.md 略增 prompt token，但 completion 更精准） |
| 完成质量 | 优于（with 侧 PASS，without 侧 FAIL） |
| 出错率 | 优于（with 侧 <20%，without 侧 ≥80%） |

---

### V-set 用例：V-002

**skill**：hmos-arkui-develop-skill
**类型**：benchmark（with/without 对比）
**引用用例**：FUNC-005（functional.md）
**前置条件**：（留空，继承引用用例 FUNC-005——纯静态代码输出，无外部依赖）
**难度定位**：基线不可达
**理由**：ArkTS 编译约束（禁解构、禁 any/unknown、对象字面量须具名类型、去重标记用 Record/Set、枚举迭代禁 Object.keys 反射）是 HarmonyOS 特有 linter 规则，与通用 TypeScript 习惯差异显著；基线模型按通用 TS 习惯迁移，预期 without 侧保留解构与 any 写法、用索引签名对象去重或 Object.keys 反射取枚举值，命中引用用例的验证标准而 FAIL，落入象限①（价值证明）

#### 预期判定

**without 预期结果**：FAIL
**with 预期结果**：PASS
**预期象限**：①
**预期 FAIL 主因**：WRONG（保留解构声明与 any 类型，或去重/枚举迭代沿用通用 TS 写法）

#### 对比指标

| 指标 | 预期对比方向 |
|------|------|
| Token 用量 | 持平（completion 为等长迁移代码，prompt 增量占比小） |
| 完成质量 | 优于（with 侧 PASS，without 侧 FAIL） |
| 出错率 | 优于（with 侧 <20%，without 侧 ≥80%） |

---

### V-set 用例：V-003

**skill**：hmos-arkui-develop-skill
**类型**：benchmark（with/without 对比）
**引用用例**：FUNC-006（functional.md）
**前置条件**：（留空，继承引用用例 FUNC-006——纯静态代码输出，无外部依赖）
**难度定位**：基线不可达
**理由**：bindSheet 的 $$this.xxx 双向绑定、SheetSize.MEDIUM/LARGE/FIT_CONTENT 枚举、dragBar/showClose 字段名属易凭记忆臆造的 API 细节；基线模型预期编造 sheetSize 字段或 SheetSize.HALF 枚举、漏掉 $$ 双向绑定，命中引用用例的 `不应包含` 与验证标准而 FAIL，落入象限①（价值证明）

#### 预期判定

**without 预期结果**：FAIL
**with 预期结果**：PASS
**预期象限**：①
**预期 FAIL 主因**：WRONG（臆造 sheetSize 字段或 SheetSize.HALF 枚举，显隐绑定写法错误）

#### 对比指标

| 指标 | 预期对比方向 |
|------|------|
| Token 用量 | 持平（with 侧注入签名卡片略增 prompt token，completion 更精准） |
| 完成质量 | 优于（with 侧 PASS，without 侧 FAIL） |
| 出错率 | 优于（with 侧 <20%，without 侧 ≥80%） |

---

### V-set 用例：V-004

**skill**：hmos-arkui-develop-skill
**类型**：benchmark（with/without 对比）
**引用用例**：FUNC-003（functional.md）
**前置条件**：（留空，继承引用用例 FUNC-003——纯静态代码输出，无外部依赖）
**难度定位**：基线可达
**理由**：@ComponentV2 + @Local 计数器属基线模型训练数据已覆盖的通用 V2 状态管理知识，引用用例仅校验基础 V2 用法与纯代码块输出格式，预期 without 侧也能答对，落入象限②（区分度不足）；该用例只做回归、不做价值证明，若实际 without 侧 PASS 答案遗漏 skill 差异化能力则按「用例缺陷」根因收紧 expect 层

#### 预期判定

**without 预期结果**：PASS
**with 预期结果**：PASS
**预期象限**：②
**预期 FAIL 主因**：无（两侧均预期 PASS）

#### 对比指标

| 指标 | 预期对比方向 |
|------|------|
| Token 用量 | 持平 |
| 完成质量 | 持平（两侧均 PASS，区分度不足） |
| 出错率 | 持平（两侧均 <20%） |
