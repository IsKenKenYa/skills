## 功能性测试用例

> 以下为功能性测试用例，验证 hmos-one-sdk-skill 检索到的 SUB_SKILL.md 内容是否包含正确的 API 标记。
> 共 5 条：FUNC-001 ~ FUNC-005。

---

### 测试用例：FUNC-001

**skill**：hmos-one-sdk-skill
**类型**：functional（功能验证）

#### 输入

在HarmonyOS开发中，如何实现配件设备接入？

#### 预期输出

**验证标准**：

- 应检索到 accessory-kit 下的 SUB_SKILL.md 并阅读全文
- 回答应包含配件设备接入的核心 API 调用流程
- 回答应包含正确的 API 名称和参数说明

**应包含**：accessoryAccessManager, showAccessPicker, PickerItemInfo

---

### 测试用例：FUNC-002

**skill**：hmos-one-sdk-skill
**类型**：functional（功能验证）

#### 输入

怎么用FunctionComponent拉起智能体？

#### 预期输出

**验证标准**：

- 应检索到 agent-framework-kit 下的 SUB_SKILL.md 并阅读全文
- 回答应包含 FunctionComponent 的使用方法
- 回答应包含 @kit.AgentFrameworkKit 的导入方式

**应包含**：FunctionComponent, @kit.AgentFrameworkKit

---

### 测试用例：FUNC-003

**skill**：hmos-one-sdk-skill
**类型**：functional（功能验证）

#### 输入

鸿蒙开发中，如何新增关键资产来安全存储Token？

#### 预期输出

**验证标准**：

- 应检索到 asset-store-kit 下的 SUB_SKILL.md 并阅读全文
- 回答应包含关键资产新增的完整 API 调用流程
- 回答应包含 AssetMap、Tag.SECRET、Tag.ALIAS 等关键参数的使用方法

**应包含**：asset.AssetMap, asset.Tag.SECRET, asset.Tag.ALIAS, asset.add

---

### 测试用例：FUNC-004

**skill**：hmos-one-sdk-skill
**类型**：functional（功能验证）

#### 输入

请问怎么根据别名查询存储的关键资产？

#### 预期输出

**验证标准**：

- 应检索到 asset-store-kit 下的 SUB_SKILL.md 并阅读全文
- 回答应包含根据别名查询关键资产的 API 调用方法
- 回答应包含 AssetMap、Tag.RETURN_TYPE 等关键参数的使用

**应包含**：asset.query, asset.AssetMap, asset.Tag.RETURN_TYPE

---

### 测试用例：FUNC-005

**skill**：hmos-one-sdk-skill
**类型**：functional（功能验证）

#### 输入

鸿蒙开发中，怎么用RDB数据库执行事务操作？

#### 预期输出

**验证标准**：

- 应检索到 arkdata 下的 RDB 相关 SUB_SKILL.md 并阅读全文
- 回答应包含 RDB 事务操作的完整调用流程
- 回答应包含事务提交（commit）和回滚（rollback）的方法

**应包含**：createTransaction, commit, rollback
