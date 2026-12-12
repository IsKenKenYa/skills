## 功能性测试用例

> 以下为 hmos-scenario-fusion-kit-smart-fill 技能的功能性测试用例，覆盖车牌号核心场景、表单智能填充、动态ContentType切换、护照信息表单等关键能力。

---

### 测试用例：FUNC-001

**skill**：hmos-scenario-fusion-kit-smart-fill  
**类型**：functional（功能验证）

#### 输入

我要在HarmonyOS停车缴费应用里开发一个8位车牌号输入框，要求接入智能填充服务推荐历史车牌。需要包含新能源占位符，区分智能填充回填和用户输入。请给出完整实现。

#### 预期输出

**验证标准**：

- 应使用 Stack 叠放架构（显示层 Text 方块 + 透明 TextInput）
- 应配置 `ContentType.LICENSE_PLATE` 触发智能填充推荐

**应包含**：ContentType.LICENSE_PLATE, Stack  
**不应包含**：ID_CARD_NUMBER, PERSON_FULL_NAME

---

### 测试用例：FUNC-002

**skill**：hmos-scenario-fusion-kit-smart-fill  
**类型**：functional（功能验证）

#### 输入

帮我开发一个实名购票表单页面，包含姓名、手机号、邮箱、身份证号、收货地址字段，要求配置智能填充实现一键填充，并在保存按钮点击时触发历史表单输入保存。

#### 预期输出

**验证标准**：

- 应为每个输入字段配置对应的 ContentType 枚举值（姓名用 PERSON_FULL_NAME，手机号用 PHONE_NUMBER，邮箱用 EMAIL_ADDRESS，身份证号用 ID_CARD_NUMBER，地址用 FORMAT_ADDRESS 或 FULL_STREET_ADDRESS）
- 应导入 autoFillManager 并在保存按钮 onClick 中调用 `autoFillManager.requestAutoSave`
- 不应在 module.json5 中声明智能填充权限

**应包含**：PERSON_FULL_NAME, PHONE_NUMBER, EMAIL_ADDRESS, ID_CARD_NUMBER, requestAutoSave, isClicked  
**不应包含**：PASSPORT_NUMBER, LICENSE_PLATE

---

### 测试用例：FUNC-003

**skill**：hmos-scenario-fusion-kit-smart-fill  
**类型**：functional（功能验证）

#### 输入

我的表单里有一个证件号输入框，用户可以选择证件类型（身份证、护照、港澳通行证）。需要根据用户选择的证件类型动态修改 ContentType，只有身份证和护照才推荐填充。

#### 预期输出

**验证标准**：

- 证件类型为身份证时，应设置 `contentType = ContentType.ID_CARD_NUMBER`
- 证件类型为护照时，应设置 `contentType = ContentType.PASSPORT_NUMBER`
- 证件类型为港澳通行证时，应设置 `contentType = undefined`
- 不应在非身份证场景硬编码使用 `ContentType.ID_CARD_NUMBER`

**应包含**：ID_CARD_NUMBER, PASSPORT_NUMBER, undefined  
**不应包含**：LICENSE_PLATE

---

### 测试用例：FUNC-004

**skill**：hmos-scenario-fusion-kit-smart-fill  
**类型**：functional（功能验证）

#### 输入

我要做一个护照信息填写表单，需要同时填写姓、名、护照号、国籍、有效期、签发地。这些字段需要能配置智能填充。

#### 预期输出

**验证标准**：

- 应为护照号配置 `ContentType.PASSPORT_NUMBER`
- 应为国籍配置 `ContentType.COUNTRY_ADDRESS`
- 应为有效期配置 `ContentType.VALIDITY`
- 应为签发地配置 `ContentType.ISSUE_AT`

**应包含**：PASSPORT_NUMBER, COUNTRY_ADDRESS, VALIDITY, ISSUE_AT, PERSON_LAST_NAME, PERSON_FIRST_NAME  
**不应包含**：ID_CARD_NUMBER
