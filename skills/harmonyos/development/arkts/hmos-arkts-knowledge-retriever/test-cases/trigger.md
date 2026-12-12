# 触发验证测试用例

---

### 测试用例：TRIGGER-001

**skill**：hmos-arkts-knowledge-retriever
**类型**：trigger（触发验证）

#### 输入

ArkTS 里怎么定义和使用枚举？给我有依据的答案，不要凭印象说。

#### 预期输出

**应触发**：是（纯非 UI ArkTS 语法检索，答案需落地语言指南来源）

---

### 测试用例：TRIGGER-002

**skill**：hmos-arkts-knowledge-retriever
**类型**：trigger（触发验证）

#### 输入

为什么 ArkTS 里不能用 var 声明变量？这是限制还是 bug？

#### 预期输出

**应触发**：是（语法限制类查询，应命中 linter 约束证据并标注来源）

---

### 测试用例：TRIGGER-003

**skill**：hmos-arkts-knowledge-retriever
**类型**：trigger（触发验证）

#### 输入

@ohos.taskpool 怎么调度后台任务？参数和返回值是什么？

#### 预期输出

**应触发**：是（ArkTS API 用法查询，应命中 API 参考文档）

---

### 测试用例：TRIGGER-004

**skill**：hmos-arkts-knowledge-retriever
**类型**：trigger（触发验证）

#### 输入

taskpool 调度和 worker 线程有什么区别，各自的适用场景是什么？

#### 预期输出

**应触发**：是（中英混合术语的并发能力对比查询）

---

### 测试用例：TRIGGER-005

**skill**：hmos-arkts-knowledge-retriever
**类型**：trigger（触发验证）

#### 输入

编译器报了 arkts-no-delete，这个规则是什么意思？怎么改？

#### 预期输出

**应触发**：是（规则名查询，应命中 linter 语法约束或迁移手册的规则性内容，而非 Map/Set 等 API 成员文档）

---

### 测试用例：TRIGGER-006

**skill**：hmos-arkts-knowledge-retriever
**类型**：trigger（触发验证）

#### 输入

帮我分析这个崩溃日志：Reason:Signal SIGSEGV(SEGV_MAPERR)@0x000000000000000c

#### 预期输出

**应触发**：否（故障日志分析，属 hmos-dfx-analyzer 领域）

---

### 测试用例：TRIGGER-007

**skill**：hmos-arkts-knowledge-retriever
**类型**：trigger（触发验证）

#### 输入

Python 的列表推导式怎么写？

#### 预期输出

**应触发**：否（非 ArkTS/HarmonyOS 领域，本技能语料不覆盖）
