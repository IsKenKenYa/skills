## 触发验证测试用例

> 验证 skill 是否在正确场景被触发。由 `hmos-skill-test-runner` 读取执行。
> 详细场景叙述见同目录 `test-prompts.md`；本文件与 `functional.md` 为门禁可执行用例。

---

### 测试用例：TRIGGER-001

**skill**：hmos-wave-wheel-skill  
**类型**：trigger（触发验证）

#### 输入

帮我在鸿蒙工程里实现一个波轮菜单，手写笔轻捏唤出，4 个选项。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-002

**skill**：hmos-wave-wheel-skill  
**类型**：trigger（触发验证）

#### 输入

这个环形菜单（WaveWheel）怎么配置选项？我想加一个手写笔轻捏菜单。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-003

**skill**：hmos-wave-wheel-skill  
**类型**：trigger（触发验证）

#### 输入

波轮菜单最多支持几个选项？需要什么 API 版本？

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-004

**skill**：hmos-wave-wheel-skill  
**类型**：trigger（触发验证）

#### 输入

帮我评估一下这个工程里的波轮菜单接入有没有问题，轻捏不弹出。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-005

**skill**：hmos-wave-wheel-skill  
**类型**：trigger（触发验证）

#### 输入

把之前接入的波轮菜单删掉重来，清理重装一遍。

#### 预期输出

**应触发**：是

---

### 测试用例：TRIGGER-006

**skill**：hmos-wave-wheel-skill  
**类型**：trigger（触发验证）

#### 输入

帮我的鸿蒙应用做一下深色模式适配，颜色资源太多了要精简。

#### 预期输出

**应触发**：否

---

### 测试用例：TRIGGER-007

**skill**：hmos-wave-wheel-skill  
**类型**：trigger（触发验证）

#### 输入

分析一下这个应用的内存泄漏日志，看看哪里在泄漏。

#### 预期输出

**应触发**：否

---

### 测试用例：TRIGGER-008

**skill**：hmos-wave-wheel-skill  
**类型**：trigger（触发验证）

#### 输入

写一个 ArkTS 页面，用 LazyForEach 实现长列表懒加载。

#### 预期输出

**应触发**：否
