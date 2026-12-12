---
name: hmos-scenario-fusion-kit-smart-fill
description: 开发HarmonyOS智能填充表单能力，通过TextInput/TextArea配置ContentType属性实现复杂表单一键填充，并重点支持车牌号推荐填充。当用户提到车牌号填充、车牌号自动填充、智能填充、表单自动填充场景时使用。提供车牌号推荐、表单字段智能推荐（姓名/手机号/邮箱/身份证/地址/护照/发票抬头）、历史表单输入保存等能力
license: MIT
metadata:
  author: Huawei Scenario Fusion Kit Developer Team
  version: "1.0.0"
compatibility: 支持Phone、Tablet；从5.1.0(18)版本开始新增支持PC/2in1设备 及车牌号推荐场景、护照信息推荐场景、发票抬头推荐场景。从API版本26.0.0开始支持华为账号数据源（车牌号）。服务仅提供给已完成认证的企业开发者使用，需在AppGallery Connect申请接入并审批通过
---

# HarmonyOS智能填充服务技能

## 功能描述

智能填充服务（Scenario Fusion Kit - Smart Fill）提供场景化的输入建议，完善应用/元服务的系统开发能力，实现用户对复杂表单的一键填充，助力打造HarmonyOS极致输入效率。开发ArkUI输入组件（`TextInput`、`TextArea`）后，一行代码配置`contentType`属性即可快速启用功能。

智能填充从华为账号、剪贴板、最近日程、联系人和历史表单输入获取数据，以提供填充建议。支持主动推荐（点击输入组件时主动提供，最多2条）与匹配推荐（根据已输入字符匹配，最多3条）两种方式。

**严格约束：智能填充核心ContentType,必须先查询[contenttype-reference.md](references/contenttype-reference.md)获取有效枚举字段值；严禁私自编造传入未定义枚举字段值**

### 核心能力

- **车牌号推荐（核心场景）**：自定义8位车牌输入框（含第8位新能源占位符）接入智能填充，配置`ContentType.LICENSE_PLATE`，从历史表单输入和华为账号数据源推荐车牌信息；通过`isUserInput`标志位区分用户输入与智能填充回填——回填替换全部输入框、用户输入仅替换选中框
- **表单智能填充**：配置contentType属性触发推荐弹窗，支持多输入框场景（姓名类联动推荐）与单输入框场景
- **地址自动补全**：结合FunctionalInput场景化输入组件与地图服务，根据详细地址自动补全所在地区
- **动态ContentType**：多种证件号共用输入框时，根据证件类型动态切换ContentType
- **历史表单输入保存**：通过`autoFillManager.requestAutoSave`主动触发或页面切换自动触发保存
- **云空间多设备同步**：同一华为账号下通过云空间实现历史表单输入数据多设备同步

### 设备与版本约束

- 支持设备：Phone、Tablet；从5.1.0(18)版本开始新增支持PC/2in1设备
- 车牌号推荐场景、护照信息推荐场景、发票抬头推荐场景：从5.1.0(18)开始支持
- 华为账号数据源（车牌号）：从API版本26.0.0开始支持
- 服务仅提供给已完成认证的企业开发者使用，需在AppGallery Connect申请接入并审批通过

## 重要通用约束
> 以下约束适用于本技能覆盖的全部智能填充场景（车牌号、姓名、地址、证件等），代码生成与适配过程中必须严格遵守。

### 严格遵循HarmonyOS官方API
- 只能使用HarmonyOS官方文档中已定义的API，不要根据类比或常识创造API方法
- 严禁创造不存在的API方法（如虚构的`marginBottom()`方法）；严禁推测性的扩展API用法
- 如遇到不确定的API，请查询HarmonyOS官方API文档确认后在使用
- 遇到非标准的示例代码，不能作为API使用的依据；示例代码中使用的API如果不是HarmonyOS官方API，绝对不可以作为模板或仿造使用

### 代码生成与适配规则
- 初版的代码/样式应当尽量与skill/项目原本的保持一致，不要自由发挥太多；如果需要新增自定义组件，一定要添加`export`关键词
- 实现前应当先检查项目结构，确保代码使用原有项目架构；所有导入语句需确保项目中实际存在对应的模块
- 智能填充权限不需要再module.json5中声明，AGC申请通过后可以直接使用（地址自动补全场景的`ohos.permission.APPROXIMATELY_LOCATION`除外）
- 建议搭配鸿蒙基础skill一起使用，检查Agent是否安装ArkTS/ArkUI相关的skill；如果有，在代码生成过程中/代码生成完成后，检查/编译项目查看是否存在报错
- 如果不存在可提示用户前往Matrix开源鸿蒙格物平台（https://matrix.openharmony.cn/#/skillSquare）安装相关基础skill，但是不要直接不生成代码阻塞用户
- 每次代码生成后，要回检每个API是否真实存在于HarmonyOS中；如果安装了代码检查相关技能，需要进行语法检查和编译验证


## 使用场景

### 触发词
- "车牌号" / "车牌号推荐" / "车牌号填充" / "车牌录入" / "LICENSE_PLATE" / "新能源车牌" / "自定义车牌输入框" / "8位车牌" / "车牌号输入" / "自动填充车牌"
- "智能填充" / "一键填充" / "表单填充" / "ContentType" / "配置ContentType"
- "自动补全地址" / "地址表单所在地区" / "动态修改ContentType" / "身份证号推荐"
- "历史表单输入保存" / "requestAutoSave" / "智能填充服务" / "Scenario Fusion Kit" / "Smart Fill"
- "FunctionalInput" / "场景化输入组件" / "enableAutoFill"

### 能做
- 开发自定义8位车牌输入框（含新能源位）并接入智能填充推荐，配置`ContentType.LICENSE_PLATE`，区分用户输入与智能填充回填逻辑（核心场景）
- 实现车牌号从历史表单输入与华为账号数据源推荐（华为账号数据源需API 26.0.0+，车牌号单输入框场景仅支持主动推荐）
- 为TextInput/TextArea配置contentType属性启用智能填充推荐；实现实名购票、收货地址填写等典型表单场景的一键填充
- 结合FunctionalInput省市区选择器与地图服务实现地址自动补全
- 根据证件类型动态切换输入框ContentType（身份证/港澳通行证等）
- 主动调用`autoFillManager.requestAutoSave`触发历史表单输入保存；通过`enableAutoFill(false)`关闭指定输入组件的智能填充功能
- 实现护照信息、发票抬头、联系人、日程、昵称等推荐场景

### 绝不做
- 不创造不存在的 HarmonyOS API或推测性扩展API用法
- 不处理三方框架（Weex/Flutter/Taro/mPaaS/React Native）与H5接入智能填充（见独立技能范围外）
- 不绕过企业开发者认证与AGC申请审批直接使用智能填充服务
- 不在设备未开启智能填充开关或未联网时强制触发推荐
- 不为非Phone/Tablet/PC/2in1设备提供智能填充能力
- 不使用`ID_CARD_NUMBER`推荐非身份证类证件（需动态切换ContentType）
- 不在收集使用用户敏感个人信息的表单界面省略目的与必要性告知
- 不在`PERSON_FULL_NAME`与(`PERSON_LAST_NAME`+`PERSON_FIRST_NAME`)同时在同一表单使用（护照场景除外）

### 补充
- 剪贴板数据源推荐场景目前仅支持中文姓名和中文地址；日程数据源推荐场景目前仅支持中文地址
- 护照信息推荐当前仅支持中文姓名及拼音姓加名；主动推荐限于机主本人信息（需账号实名且打开华为账号数据源开关），匹配推荐支持拼音姓加名
- 身份证号推荐逻辑：若设备未设置锁屏密码，不会推荐来自华为账号和历史表单输入的身份证信息；用户主动复制时仍可推荐剪贴板身份证信息
- 设备登录国内成人账号时支持全部数据源；其他情况只支持剪贴板、日程和联系人数据源
- 智能填充在页面发生跳转或手动触发保存逻辑时方可触发保存表单逻辑

## 调用规范和规则

### 输入约束
- 输入组件：仅`TextInput`、`TextArea`支持智能填充；`FunctionalInput`是地址场景的省市区选择器，仅在"地址自动补全"场景使用，非通用智能填充输入组件
- ContentType取值：必须使用合法枚举值（见[contenttype-reference.md](references/contenttype-reference.md)），禁止传入未定义值
- 地址自动补全：需配置`ohos.permission.APPROXIMATELY_LOCATION`模糊位置权限并已授权；地图服务：所在地区地址选择器需开通地图服务并配置签名指纹
- 车牌输入框数量：固定8位（第8位为新能源占位符），每个框宽度按屏幕宽度动态计算，需用透明TextInput叠加显示组件
- 历史表单保存：调用`requestAutoSave`后需设置超时（建议1000-2000ms）防重复点击

### 执行约束
- `requestAutoSave`需节流/防抖，单次保存流程内仅触发一次
- 地址搜索：用户输入场景需做debounce防抖（建议100ms），智能填充回填场景直接查询
- 主动推荐最多展示2条，匹配推荐最多展示3条；审批通过后预计30分钟生效，首次接入需等待生效
- 剪贴板文本识别准确率超90%，关键环节应引入格式校验与确认提示

### 内容约束
- 禁止生成未在ContentType枚举中定义的填充类型
- 禁止使用`eval`、`exec`、`os.system`等高危函数
- 禁止在非身份证场景硬编码使用`ContentType.ID_CARD_NUMBER`
- 禁止收集使用敏感个人信息时不告知目的与必要性
- 多输入框场景下`PERSON_FULL_NAME`不可与`PERSON_LAST_NAME`/`PERSON_FIRST_NAME`同时使用（护照场景除外）

### 降级约束
- 服务未接入/未审批：引导用户前往AGC申请，表单回退为普通输入
- 设备智能填充开关未开启：引导用户前往"设置 > 隐私和安全 > 智能填充"开启开关
- 网络未连接：智能填充不触发，表单正常输入不阻塞业务
- 位置权限未授权：地址自动补全使用默认经纬度（如北京天安门39.5,116.2），不阻塞表单
- 地图服务未开通：所在地区选择器降级为手动输入，详细地址搜索不可用
- 弹窗冲突：将对应输入组件`enableAutoFill`属性设置为`false`关闭智能填充

## 调用流程和步骤

### 步骤1：接入准备与前提校验

**前置校验**：
1. 确认已完成企业开发者认证，并已在AGC"开放能力管理"申请智能填充服务且审批通过（审批后约30分钟生效）。智能填充权限不需要再module.json5中声明，申请后可直接使用。
2. 确认设备已开启"设置 > 隐私和安全 > 智能填充"开关；确认设备已连接互联网
3. 确认目标设备为Phone/Tablet，或PC/2in1（需5.1.0(18)+）

**通用导入依赖**（智能填充推荐与历史表单保存所需）：
```typescript
import { autoFillManager } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
```
> `FunctionalInput`/`functionalInputComponentManager`（@kit.ScenarioFusionKit）仅在地址自动补全场景作为省市区选择器使用，并非通用依赖；该场景还需 `sceneMap`/`site`（@kit.MapKit）、`geoLocationManager`（@kit.LocationKit）及位置权限相关模块，详见下方"典型场景实现-场景三"。
> 车牌号场景需额外导入 `display`（@kit.ArkUI）,详见下方"典型场景实现-场景一"。

### 步骤2：配置ContentType启用智能填充

为表单输入组件配置对应场景的`ContentType`属性，即可触发智能填充功能。完整字段清单见[contenttype-reference.md](references/contenttype-reference.md)。

> 完整可运行示例见 [典型场景表单示例](assets/typical-scenario-form.ets)

### 步骤3：触发历史表单输入保存

页面跳转或手动触发保存逻辑时，调用`autoFillManager.requestAutoSave`触发保存 (含try-catch捕获BusinessError + `isClicked`标志位 + setTimeout 防重复点击):

**示例代码**：
```typescript
Button('保存')
  .onClick(() => {
    if (!this.isClicked) {
      try {
        autoFillManager.requestAutoSave(this.getUIContext())
      } catch (err) {
        let e: BusinessError = err as BusinessError;
        hilog.error(0x0000, 'DemoTest', 'error: %{public}d %{public}s', e.code, e.message);
      }
      this.isClicked = true;
      setTimeout(() => { this.isClicked = false; }, 1000);
    }
  })
```

> 含回调的保存示例见 [地址自动补全示例](assets/address-autocomplete.ets)

### 步骤4：错误处理与降级

通用收尾步骤，确保智能填充异常时不阻塞业务流程：

- **弹窗冲突**：应用自身提供弹窗且与智能填充弹窗冲突时，将对应输入组件`enableAutoFill`属性设置为`false`关闭智能填充
- **requestAutoSave异常**：用try-catch捕获BusinessError，避免崩溃；通过onSuccess/onFailure回调处理保存结果
- **防重复触发**：保存按钮设置`isClicked`标志位 + setTimeout超时（1000-2000ms）；条件渲染切换表单显隐时主动调用requestAutoSave

```typescript
// 弹窗冲突时关闭智能填充
TextInput().enableAutoFill(false)

// requestAutoSave 异常捕获 + 回调
try {
  autoFillManager.requestAutoSave(this.getUIContext(), {
    onSuccess: () => hilog.info(0x0000, 'testTag', 'Succeeded in saving request'),
    onFailure: () => hilog.info(0x0000, 'testTag', 'Failed to save request')
  });
} catch (err) {
  let e: BusinessError = err as BusinessError;
  hilog.error(0x0000, 'testTag', 'error: %{public}d %{public}s', e.code, e.message);
}
```

> 以上步骤1-4为通用开发流程，具体业务场景的差异实现见下方"典型场景实现"。


## 决策树
收到用户请求后，先判断业务场景，再选择对应实现方案：
```
用户请求涉及什么？
├── 车牌号输入 / 车牌号推荐 / 自定义车牌框 -> 场景一（核心场景）
├── 多种证件号共用一个输入框 / 动态切换ContentType -> 场景二
├── 地址自动补全 / 所在地区联动 / 省市区选择器 -> 场景三
├── 仅配置ContentType / 表单一键填充 / 历史表单保存 -> 通用流程步骤1-4
└── 无法判断场景 -> 先询问用户具体业务场景
```

场景内部判断
```
场景一（车牌号）：输入来源是？
├── 智能填充回填（isUserInput=false） -> handleAutoFill 替换全部8位
└── 用户输入（isUserInput=true） -> handleUserInput 仅替换选中框

场景二（动态ContentType）：证件类型是？
├── 身份证 -> ContentType.ID_CARD_NUMBER
├── 护照 -> ContentType.PASSPORT_NUMBER
└── 其他证件 -> contentType = undefined

场景三（地址补全）：输入来源是？
├── 智能填充回填 -> 直接查询不防抖
└── 用户输入 -> debounce后 searchByText 搜索行政区划
```

## 典型场景实现

以下为智能填充的典型业务场景，均为步骤1-4通用流程在具体业务下的差异化应用。按业务需求选择对应方案：

### 场景一（核心场景）：自定义车牌号输入框接入智能填充

**适用业务**：填写车牌号表单场景（如停车缴费、加油、ETC、车辆登记等），从历史表单输入和华为账号推荐车牌信息，实现车牌号一键填充。本场景为智能填充服务的核心场景，重点推荐。

**版本要求**：5.1.0(18)+，华为账号数据源需API 26.0.0+

**数据源**：历史表单输入（主动推荐+匹配推荐）、华为账号数据源（API 26.0.0+），车牌号单输入框场景仅支持主动推荐


**核心设计思路**：
1. **自定义8格输入框**：使用Stack叠放显示层（8格独立Text方块）和隐藏的TextInput
2. **TextInput设置透明度0**：作为实际输入接收者，配置`contentType(ContentType.LICENSE_PLATE)`触发智能填充
3. **区分智能填充与用户输入**：通过`isUserInput`标志位区分，智能填充替换所有格，用户输入仅替换当前选中格
4. **主动点击定位**：通过`onClick`事件获取点击位置，计算用户点击了哪个格子

**核心逻辑判定与分支**：
- `isUserInput = false`（智能填充回填）→ 调用`handleAutoFill`替换全部8位值，`activeIndex = min(value.length+1, length-1)`
- `isUserInput = true`（用户输入）→ 调用`handleUserInput`仅替换当前选中框，`activeIndex`递增
- 删除操作：`handleDelete`处理`activeIndex`回退，`activeIndex = max(0, activeIndex-1)`
- 第8位（index=7）为空时显示"新能源"占位符，有值时显示实际字符
- `onChange`、`onDidInsert`、`onDidDelete` 三事件配合区分输入来源，`onChange`末尾重置`isUserInput = false`，`onDidInsert`/`onDidDelete`置`isUserInput = true`

**必须保持的核心逻辑（严禁修改）**：
- Stack叠放架构（显示层 + 透明TextInput）、`ContentType.LICENSE_PLATE`配置、`isUserInput`标志位区分智能填充与用户输入
- `onClick`事件 + `getRectangleById`定位、`onChange`/`onDidInsert`/`onDidDelete` 事件处理、`handleAutoFill`和`handleUserInput`分离逻辑

**可以灵活调整的部分（根据项目情况决定）**：
- 文件创建位置、导入语句、组件命名与导出方式（如需跨模块使用添加`export`）、页面集成方式、样式和布局调整

> **完整代码与实现细节** 详见以下文档：
> - [车牌号输入样例](assets/license-plate-input.ets)：可直接运行的完整组件（[references/full-example.md](references/full-example.md)包含关键代码解析）
> - [智能适配参考](references/adaptation-guide.md)：不同项目结构在的适配样例与验证清单 、核心要求和禁止修改项

### 场景二：动态修改ContentType（多证件共用输入框）

**适用业务**：实名信息表单中身份证、港澳通行证等多种证件号共用一个输入框。

**实现要点**：`ID_CARD_NUMBER`仅支持身份证号推荐填充，不支持其他证件类型。根据证件类型选择回调动态切换输入框的`contentType`，仅在身份证场景使用`ID_CARD_NUMBER`，其他证件类型设为`undefined`。

**判定与分支**：
- 证件类型 = 身份证 → `contentType = ContentType.ID_CARD_NUMBER`
- 证件类型 = 其他证件 → `contentType = undefined`

> 完整示例见 [动态修改ContentType示例](assets/dynamic-contenttype.ets)，详细说明见 [动态修改ContentType值](references/scenario-fusion-intelligentfilling-amend.md)

### 场景三：地址自动补全（结合地图服务与FunctionalInput）

**适用业务**：填写收货地址表单时，所在地区根据详细地址内容自动补全。

**实现要点**：使用`FunctionalInput`省市区选择器（`InputType.SELECT_DISTRICT` + `onSelectDistrict`回调），详细地址输入时debounce后调用`site.searchByText`搜索行政区划，所在地区点击时调用`sceneMap.selectDistrict`拉起选择器。

**关键流程**：
1. 申请`ohos.permission.APPROXIMATELY_LOCATION`权限并获取当前位置
2. 用户输入详细地址时debounce（100ms）后调用`site.searchByText`搜索行政区划
3. 所在地区使用`FunctionalInput` + `InputType.SELECT_DISTRICT` + `onSelectDistrict`回调
4. 用户点击所在地区时调用`sceneMap.selectDistrict`拉起选择器
5. 用`currentRequestTag`机制防止重复搜索导致结果不一致

**前提依赖**：声明`ohos.permission.APPROXIMATELY_LOCATION`权限（见 [module.json5权限配置示例](assets/module-json-config.json5)）、开通地图服务、配置签名指纹；需额外导入`FunctionalInput`/`functionalInputComponentManager`（@kit.ScenarioFusionKit）、`sceneMap`/`site`（@kit.MapKit）、`geoLocationManager`（@kit.LocationKit）及位置权限模块，完整导入见 [地址自动补全示例](assets/address-autocomplete.ets)。

> 完整示例见 [地址自动补全示例](assets/address-autocomplete.ets)，依赖说明见 [自动补全地址表单所在地区](references/scenario-fusion-intelligentfilling-autocomplete.md)

## 检查清单

代码生成与适配完成后，按以下清单逐项自查：

### Critical（必须满足）：
- [ ] ContentType 取值已对照[references/contenttype-reference.md](references/contenttype-reference.md)，无编造未定义枚举值
- [ ] 生成代码中的 API 均已回检为 HarmonyOS 官方API，无虚构/推测性方法
- [ ] 智能填充权限未声明在 module.json5（地址自动补全场景除外，需`ohos.permission.APPROXIMATELY_LOCATION`）
- [ ] 多输入框姓名场景未混用 `PERSON_FULL_NAME` 和`PERSON_LAST_NAME`/ `PERSON_FIRST_NAME`（护照场景除外）

### Warning（建议满足）：
- [ ] 导入语句对应的模块在项目中真实存在
- [ ] requestAutoSave 已设置节流（isClicked + setTimeout 1000ms-2000ms）

### Info（可选改进）：
- [ ] 车牌号逻辑（ Stack叠放架构、`ContentType.LICENSE_PLATE`）未被改动

## 错误码说明

智能填充相关错误通过`BusinessError`抛出，常见错误码及处理：

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限校验失败 | 检查module.json5是否声明`ohos.permission.APPROXIMATELY_LOCATION`并动态申请授权 |
| 401 | 参数校验失败 | 检查`contentType`传入值是否为合法ContentType枚举，`requestAutoSave`的UIContext是否有效 |
| 1600001 | 通用能力未接入 | 确认已在AGC申请智能填充服务且审批通过，等待30分钟生效 |
| 16000050 | 内部错误 | 重试调用，检查网络连接与设备智能填充开关状态 |
| 地图服务错误 | 地图服务未开通/签名未配置 | 参考开通地图服务与配置签名指纹文档完成配置 |
| 位置获取失败 | 定位权限未授权或定位失败 | 降级使用默认经纬度，不阻塞表单填写 |

## 编译和修复问题

### 依赖声明（地址自动补全场景必需）


**module.json5权限配置（地址自动补全场景必需）**：完整配置示例见 [module.json5权限配置示例](assets/module-json-config.json5)

> 注意：智能填充服务本身的权限不需要在module.json5声明，AGC申请通过后可直接使用

### 环境要求
- HarmonyOS SDK：5.1.0(18)及以上（PC/2in1、车牌号、护照、发票抬头场景）
- compatibSdkVersion：10+（对应API 26.0.0+以支持华为账号车牌号数据源）
- 设备：Phone / Tablet / PC / 2in1
- 开发者类型：已完成认证的企业开发者

### 常见编译问题

|问题|报错信息|解决方法|
|---|---|---|
|`autoFillManager`未导出|`Module '"@kit.AbilityKit"' has no exported member 'autoFillManager'.`|确认AbilityKit版本支持autoFillManager，检查SDK版本与import路径|
|地图服务接口报错|`Cannot find name 'site' / 'sceneMap'.`|`import { sceneMap, site } from '@kit.MapKit'`，并确保已开通地图服务、配置签名指纹|
|车牌号 `display`导入失败|`Cannot find name 'display'.`|`import { display } from '@kit.ArkUI'`，用于获取屏幕宽度计算车牌输入框尺寸|

## 常见问题与解决方法

### Q1：配置ContentType后点击输入框无推荐弹窗
**原因**：服务未接入/未审批、设备智能填充开关未开启、设备未联网
**解决方法**：
- 确认AGC"开放能力管理"中智能填充服务状态为"已开通"（审批后约30分钟生效）
- 前往"设置 > 隐私和安全 > 智能填充"开启开关
- 确认设备已连接互联网
- 确认应用/元服务输入组件的ContentType属性配置对应场景

### Q2：身份证号输入框无推荐数据
**原因**：设备未设置锁屏密码时，不推荐华为账号与历史表单输入的身份证信息
**解决方法**：
- 引导用户设置设备锁屏密码后可推荐华为账号/历史表单身份证信息
- 用户主动复制身份证号时仍可推荐剪贴板数据
- 多证件共用输入框时动态切换ContentType（见[动态修改ContentType值](references/scenario-fusion-intelligentfilling-amend.md)）

### Q3：姓名联动推荐不生效
**原因**：`PERSON_FULL_NAME`与`PERSON_LAST_NAME`+`PERSON_FIRST_NAME`在同一表单混用（护照场景除外）
**解决方法**：
- 同一表单中姓名类ContentType只能选其一：`PERSON_FULL_NAME` 或 (`PERSON_LAST_NAME`+`PERSON_FIRST_NAME`)
- 护照信息场景可同时使用

### Q4：地址自动补全所在地区不更新
**原因**：位置权限未授权、地图服务未开通、搜索请求竞态导致结果不一致
**解决方法**：
- 申请并授权`ohos.permission.APPROXIMATELY_LOCATION`
- 开通地图服务并配置签名指纹
- 使用`currentRequestTag`机制防止重复搜索导致结果不一致（见地址自动补全示例）
- 用户输入场景加debounce防抖（100ms）

### Q5：`requestAutoSave`重复触发保存弹窗
**原因**：多次点击保存按钮或条件渲染切换时未节流
**解决方法**：
- 设置`isClicked`标志位 + setTimeout超时（1000-2000ms）防重复点击
- 条件渲染控制表单显隐时主动调用`requestAutoSave`触发保存

### Q6：车牌号智能填充回填与用户输入冲突
**原因**：未区分用户输入与智能填充回填逻辑
**解决方法**：
- 通过`isUserInput`标志位（`onDidInsert`/`onDidDelete`触发）区分输入来源
- 智能填充回填替换所有输入框值，用户输入仅替换选中框

### Q7：应用弹窗与智能填充弹窗冲突
**原因**：应用自身提供弹窗提醒填充建议，与系统智能填充弹窗重叠
**解决方法**：
- 将对应输入组件的`enableAutoFill`属性设置为`false`以关闭智能填充功能

### Q8：车牌号推荐无数据
**原因**：历史表单输入中无机主本人车牌信息，或华为账号数据源未开始/未实名
**解决方法**：
- 车牌号仅推荐机主本人信息（与登录设备账号的实名姓名+手机号或邮箱信息相同）
- 华为账号数据源需API 26.0.0+，且账号已实名并打开华为账号数据源开关；
- 车牌号单输入框场景仅支持主动推荐

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "scenario": "smart-fill-form",
  "contentTypesUsed": ["PERSON_FULL_NAME", "PHONE_NUMBER", "EMAIL_ADDRESS", "FORMAT_ADDRESS"],
  "apiUsed": [
    "TextInput.contentType",
    "autoFillManager.requestAutoSave",
    "FunctionalInput",
    "functionalInputComponentManager.FunctionalInputController.onSelectDistrict"
  ],
  "permissionsRequired": ["ohos.permission.APPROXIMATELY_LOCATION"],
  "servicesRequired": ["ScenarioFusionKit", "MapKit(地址补全场景)", "LocationKit(地址补全场景)"],
  "deviceSupport": "Phone/Tablet/PC/2in1(5.1.0(18)+)",
  "saveTriggered": true,
  "fillRecommendationActive": true
}
```

## 参考文档

### 智能填充服务官方文档

- [典型场景展示](references/scenario-fusion-introduction-typical-scenario.md)
- [自动补全地址表单所在地区](references/scenario-fusion-intelligentfilling-autocomplete.md)
- [动态修改ContentType值](references/scenario-fusion-intelligentfilling-amend.md)
- [ContentType使用场景说明](references/contenttype-reference.md)
- [推荐数据源及推荐逻辑说明](references/scenario-fusion-intelligentfilling-explain.md)
- [推荐车牌号场景](references/scenario-fusion-licenseplateno.md)

### 车牌号场景专项参考
- [完整示例代码与解析](references/full-example.md)：可直接运行的8位车牌号输入框完整实现，含关键代码解析
- [智能适配参考](references/adaptation-guide.md)：不同项目结构的适配样例与验证清单 、核心要求和禁止修改项

### ContentType参考
- [contenttype-reference.md](references/contenttype-reference.md)：ContentType枚举速查与数据源优先级

> 外部API参考文档（未随技能打包，属HarmonyOS SDK参考）：`TextInput`、`TextArea`、`enableAutoFill`属性、`autoFillManager.requestAutoSave`接口、`display`模块。

## 完整示例代码

- [典型场景表单示例](assets/typical-scenario-form.ets)：含昵称/姓名/手机号/邮箱/身份证/地址的完整表单与保存逻辑
- [地址自动补全示例](assets/address-autocomplete.ets)：结合FunctionalInput省市区选择器、地图搜索、位置权限的完整地址表单
- [车牌号输入示例](assets/license-plate-input.ets)：8位自定义车牌输入框接入智能填充推荐
- [动态修改ContentType示例](assets/dynamic-contenttype.ets)：身份证/港澳通行证动态切换ContentType
- [module.json5权限配置示例](assets/module-json-config.json5)：地址自动补全场景的模糊位置权限声明

