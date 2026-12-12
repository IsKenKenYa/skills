---
name: hmos-connectivity-kit-nfc-tag-access-guide
description: 读写NFC标签数据，支持前台和后台两种读卡模式，覆盖NfcA/NfcB/NfcF/NfcV/IsoDep/NDEF/MifareClassic/MifareUltralight技术类型，最大通信距离10厘米，适用于门禁卡读写、标签数据交换场景
---

# NFC标签读写开发技能

## 功能描述

本技能提供NFC标签的读写能力，支持前台和后台两种读卡模式。前台读卡模式需要用户先打开应用再触碰标签，后台读卡模式无需打开应用直接触碰标签即可触发。支持多种NFC技术类型，包括NfcA、NfcB、NfcF、NfcV、IsoDep、NDEF、MifareClassic、MifareUltralight，适用于门禁卡读写、智能标签交互、支付卡片操作等场景。

## 使用场景

### 触发词
- "NFC标签读写"
- "前台读卡"
- "后台读卡"
- "NfcA读写"
- "IsoDep读写"
- "NDEF读写"
- "门禁卡读写"
- "触碰标签"

### 能做
- 前台模式读写NFC标签（应用在前台时优先处理标签）
- 后台模式读写NFC标签（无需打开应用直接触碰标签）
- 连接并读取NfcA/NfcB/NfcF/NfcV技术类型的标签
- 连接并读取IsoDep技术类型的标签
- 读写NDEF格式的标签数据
- 读写MifareClassic和MifareUltralight技术类型的标签
- 发送指令到已连接的标签并获取响应数据
- 构建NDEF Record数据对象

### 绝不做
- 不处理非NFC标签类型的卡片（如纯RFID卡）
- 不在设备不支持NFC能力时强制执行读写操作
- 不在设备未亮屏或未解锁状态下执行后台读卡
- 不支持Wearable设备的后台读卡功能
- 不处理超出10厘米通信距离的标签
- 不使用高危函数执行标签操作

### 补充
- 设备必须支持SystemCapability.Communication.NFC.Core能力
- 前台读卡时，使用tag.on会关闭卡模拟功能，使用tag.registerForegroundDispatch可同时进行卡模拟
- 后台读卡需要在module.json5中声明技术类型过滤规则，且必须包含"ohos.nfc.tag.action.TAG_FOUND"
- Wearable设备不支持后台读卡，只能使用前台读卡模式
- 标签可能支持多种技术类型，需要根据TagInfo.technology判断并选择合适的API

## 调用规范和规则

### 输入约束
- 标签通信距离：最大10厘米
- 标签技术类型：必须为NfcA/NfcB/NfcF/NfcV/IsoDep/NDEF/MifareClassic/MifareUltralight之一
- 指令数据长度：transmit命令数据数组元素范围0x00~0xFF
- 权限声明：必须在module.json5中声明ohos.permission.NFC_TAG权限
- 设备状态：必须亮屏且解锁

### 执行约束
- 最大连接等待时间：5秒
- 最大指令执行时间：3秒
- API调用频次：遵循NFC硬件通信协议限制
- 前台读卡注册：必须在应用onForeground时注册，onBackground或onWindowStageDestroy时取消注册
- 后台读卡声明：必须在module.json5中静态声明技术类型过滤规则

### 内容约束
- 禁止生成：非NFC技术类型的读写代码
- 禁止使用高危函数：eval、exec、os.system等高危函数
- 禁止操作：在未连接标签状态下直接读写数据
- 禁止场景：Wearable设备后台读卡

### 降级约束
- 设备不支持NFC：提示用户设备不支持NFC功能，建议使用其他通信方式
- 标签技术类型不匹配：提示用户标签不支持当前技术类型，列出标签支持的所有技术类型
- 连接失败：重试连接最多3次，失败后提示用户重新触碰标签
- 指令执行失败：检查指令格式是否正确，提示用户标签可能不支持该指令
- 权限不足：提示用户授予NFC_TAG权限

## 调用流程和步骤

### 前台读取标签流程

#### 步骤1：准备阶段

**前置校验**：
1. 判断设备是否支持NFC能力：使用canIUse("SystemCapability.Communication.NFC.Core")
2. 检查module.json5是否声明ohos.permission.NFC_TAG权限
3. 检查module.json5是否包含"ohos.nfc.tag.action.TAG_FOUND" action
4. 确认应用在前台运行

**参数准备**：
```typescript
import { tag, nfcController } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AbilityConstant, UIAbility, Want, bundleManager } from '@kit.AbilityKit';

let nfcTagElementName: bundleManager.ElementName;
let foregroundRegister: boolean;
let techList: number[] = [tag.NFC_A, tag.NFC_B, tag.NFC_F, tag.NFC_V];
```

#### 步骤2：注册前台优先分发

**示例代码**：
```typescript
export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam) {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onCreate');
    if (!canIUse("SystemCapability.Communication.NFC.Core")) {
      hilog.error(0x0000, 'testTag', 'NFC System Capability not supported.');
      return;
    }
    nfcTagElementName = {
      bundleName: want.bundleName ?? '',
      abilityName: want.abilityName ?? '',
      moduleName: want.moduleName,
    }
  }

  onForeground() {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onForeground');
    if (nfcTagElementName != undefined) {
      try {
        tag.on('readerMode', nfcTagElementName, techList, readerModeCb);
        foregroundRegister = true;
      } catch (error) {
        hilog.error(0x0000, 'testTag', 'on readerMode error = %{public}s', JSON.stringify(error));
      }
    }
  }

  onBackground() {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onBackground');
    if (foregroundRegister) {
      foregroundRegister = false;
      try {
        tag.off('readerMode', nfcTagElementName);
      } catch (error) {
        hilog.error(0x0000, 'testTag', 'off readerMode error = %{public}s', JSON.stringify(error));
      }
    }
  }
}
```

#### 步骤3：获取标签对象并读写数据

**回调函数示例**：
```typescript
async function readerModeCb(error: BusinessError, tagInfo: tag.TagInfo) {
  if (!error) {
    if (tagInfo == null || tagInfo.uid == null || tagInfo.technology == null || tagInfo.technology.length == 0) {
      hilog.error(0x0000, 'testTag', 'readerModeCb tagInfo is invalid');
      return;
    }
    let isoDep: tag.IsoDepTag | null = null;
    for (let i = 0; i < tagInfo.technology.length; i++) {
      if (tagInfo.technology[i] == tag.ISO_DEP) {
        try {
          isoDep = tag.getIsoDep(tagInfo);
        } catch (error) {
          hilog.error(0x0000, 'testTag', 'readerModeCb getIsoDep error = %{public}s', JSON.stringify(error));
          return;
        }
      }
    }
    if (isoDep == null) {
      hilog.error(0x0000, 'testTag', 'readerModeCb getIsoDep is invalid');
      return;
    }
    try {
      isoDep.connect();
    } catch (error) {
      hilog.error(0x0000, 'testTag', 'readerModeCb isoDep.connect() error = %{public}s', JSON.stringify(error));
      return;
    }
    if (!isoDep.isConnected()) {
      hilog.error(0x0000, 'testTag', 'readerModeCb isoDep.isConnected() false.');
      return;
    }
    let cmdData = [0x01, 0x02, 0x03, 0x04];
    try {
      isoDep.transmit(cmdData).then((response: number[]) => {
        hilog.info(0x0000, 'testTag', 'readerModeCb isoDep.transmit() response = %{public}s.', JSON.stringify(response));
      }).catch((err: BusinessError) => {
        hilog.error(0x0000, 'testTag', 'readerModeCb isoDep.transmit() err = %{public}s.', JSON.stringify(err));
        return;
      });
    } catch (businessError) {
      hilog.error(0x0000, 'testTag', 'readerModeCb isoDep.transmit() businessError = %{public}s', JSON.stringify(businessError));
      return;
    }
  } else {
    hilog.info(0x0000, 'testTag', 'readerModeCb error %{public}s', JSON.stringify(error));
  }
}
```

### 后台读取标签流程

#### 步骤1：准备阶段

**module.json5配置**：
```json
{
  "abilities": [
    {
      "name": "EntryAbility",
      "srcEntry": "./ets/entryability/EntryAbility.ts",
      "description": "$string:EntryAbility_desc",
      "icon": "$media:icon",
      "label": "$string:EntryAbility_label",
      "startWindowIcon": "$media:icon",
      "startWindowBackground": "$color:start_window_background",
      "exported": true,
      "skills": [
        {
          "entities": ["entity.system.home"],
          "actions": [
            "ohos.want.action.home",
            "ohos.nfc.tag.action.TAG_FOUND"
          ],
          "uris": [
            {"type":"tag-tech/NfcA"},
            {"type":"tag-tech/IsoDep"}
          ]
        }
      ]
    }
  ],
  "requestPermissions": [
    {
      "name": "ohos.permission.NFC_TAG",
      "reason": "$string:app_name"
    }
  ]
}
```

#### 步骤2：获取标签对象并读写数据

**示例代码**：
```typescript
import { tag } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam) {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onCreate');
    let tagInfo: tag.TagInfo;
    try {
      tagInfo = tag.getTagInfo(want);
    } catch (error) {
      hilog.error(0x0000, 'testTag', 'getTagInfo error = %{public}s', JSON.stringify(error));
      return;
    }
    if (tagInfo == null || tagInfo.uid == null || tagInfo.technology == null || tagInfo.technology.length == 0) {
      hilog.error(0x0000, 'testTag', 'tagInfo is invalid');
      return;
    }
    let isoDep: tag.IsoDepTag | null = null;
    for (let i = 0; i < tagInfo.technology.length; i++) {
      if (tagInfo.technology[i] == tag.ISO_DEP) {
        try {
          isoDep = tag.getIsoDep(tagInfo);
        } catch (error) {
          hilog.error(0x0000, 'testTag', 'getIsoDep error = %{public}s', JSON.stringify(error));
          return;
        }
      }
    }
    if (isoDep == null) {
      hilog.error(0x0000, 'testTag', 'getIsoDep is invalid');
      return;
    }
    try {
      isoDep.connect();
    } catch (error) {
      hilog.error(0x0000, 'testTag', 'isoDep.connect() error = %{public}s', JSON.stringify(error));
      return;
    }
    if (!isoDep.isConnected()) {
      hilog.error(0x0000, 'testTag', 'isoDep.isConnected() false.');
      return;
    }
    let cmdData = [0x01, 0x02, 0x03, 0x04];
    try {
      isoDep.transmit(cmdData).then((response: number[]) => {
        hilog.info(0x0000, 'testTag', 'isoDep.transmit() response = %{public}s.', JSON.stringify(response));
      }).catch((err: BusinessError) => {
        hilog.error(0x0000, 'testTag', 'isoDep.transmit() err = %{public}s.', JSON.stringify(err));
        return;
      });
    } catch (businessError) {
      hilog.error(0x0000, 'testTag', 'isoDep.transmit() businessError = %{public}s', JSON.stringify(businessError));
      return;
    }
  }
}
```

#### 步骤3：错误处理

```typescript
try {
  isoDep.connect();
  if (isoDep.isConnected()) {
    isoDep.transmit(cmdData).then((response: number[]) => {
      hilog.info(0x0000, 'testTag', 'transmit response = %{public}s.', JSON.stringify(response));
    }).catch((err: BusinessError) => {
      switch (err.code) {
        case 401:
          hilog.error(0x0000, 'testTag', 'Parameter check failed: %{public}s', err.message);
          break;
        case 801:
          hilog.error(0x0000, 'testTag', 'Capability not supported: %{public}s', err.message);
          break;
        case 3100201:
          hilog.error(0x0000, 'testTag', 'Tag running state abnormal: %{public}s', err.message);
          break;
        default:
          hilog.error(0x0000, 'testTag', 'Unknown error: %{public}s', err.message);
      }
    });
  }
} catch (error) {
  hilog.error(0x0000, 'testTag', 'connect error: %{public}s', JSON.stringify(error));
}
```

#### 步骤4：降级处理

```typescript
async function fallbackReadTag(tagInfo: tag.TagInfo): Promise<void> {
  let techList = tagInfo.technology;
  if (techList.includes(tag.NFC_A)) {
    try {
      let nfcA = tag.getNfcA(tagInfo);
      nfcA.connect();
      return;
    } catch (error) {
      hilog.warn(0x0000, 'testTag', 'NfcA fallback failed, trying next technology');
    }
  }
  if (techList.includes(tag.NDEF)) {
    try {
      let ndef = tag.getNdef(tagInfo);
      let ndefMessage = ndef.getNdefMessage();
      hilog.info(0x0000, 'testTag', 'NDEF fallback succeeded');
      return;
    } catch (error) {
      hilog.warn(0x0000, 'testTag', 'NDEF fallback failed');
    }
  }
  hilog.error(0x0000, 'testTag', 'All fallback attempts failed, please re-touch the tag');
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数检查失败，可能原因：必填参数未指定、参数类型错误、参数验证失败 | 检查参数类型和取值范围，确保TagInfo对象有效 |
| 801 | 能力不支持，设备不具备NFC功能 | 使用canIUse检查设备是否支持NFC能力 |
| 201 | 权限被拒绝 | 在module.json5中声明ohos.permission.NFC_TAG权限 |
| 3100201 | 标签运行状态异常 | 重试连接标签或提示用户重新触碰标签 |
| 3100202 | 元素状态无效 | 检查ElementName是否包含bundleName和abilityName |
| 3100203 | 仅在已调用on()时可调用off() | 确保先调用tag.on注册监听后再调用tag.off取消 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.ConnectivityKit": "^1.0.0",
    "@kit.BasicServicesKit": "^1.0.0",
    "@kit.PerformanceAnalysisKit": "^1.0.0",
    "@kit.AbilityKit": "^1.0.0"
  }
}
```

### 环境要求
- HarmonyOS API version：9+（部分接口需要10+、11+、12+、18+）
- 设备必须支持SystemCapability.Communication.NFC.Core
- 开发环境：DevEco Studio 3.1+

### 常见编译问题

**问题1：导入tag模块编辑器报错**
```
Cannot find module '@kit.ConnectivityKit' or its corresponding type declarations
```
**解决方法**：工程默认设备定义的能力集可能超出范围，需要额外配置自定义syscap，参考syscap开发指南

**问题2：canIUse函数未定义**
```
Cannot find name 'canIUse'
```
**解决方法**：确保使用正确的API版本检查语法，canIUse是全局函数，无需导入

**问题3：权限声明无效**
```
Permission verification failed
```
**解决方法**：检查module.json5中requestPermissions是否正确声明ohos.permission.NFC_TAG权限，并确保reason字段引用正确的字符串资源

## 常见问题与解决方法

### Q1：触碰标签后应用无响应
**原因**：
- 设备不支持NFC能力
- 应用未正确注册前台优先分发或后台读卡配置错误
- 设备未亮屏或未解锁

**解决方法**：
- 使用canIUse("SystemCapability.Communication.NFC.Core")检查设备NFC能力
- 前台读卡：确保在onForeground中调用tag.on或tag.registerForegroundDispatch
- 后台读卡：检查module.json5中是否声明正确的技术类型过滤规则
- 确保设备处于亮屏解锁状态

### Q2：标签连接失败
**原因**：
- 标签不支持当前选择的技术类型
- 标签通信距离过远（超过10厘米）
- 标签硬件故障

**解决方法**：
- 根据TagInfo.technology数组判断标签支持的技术类型，选择合适的API
- 确保设备触碰标签天线位置，通信距离在10厘米内
- 实现降级处理，尝试标签支持的多种技术类型
- 提示用户重新触碰标签或更换标签

### Q3：transmit指令执行失败
**原因**：
- 指令格式不符合标签规范
- 标签不支持该指令
- 标签未正确连接

**解决方法**：
- 检查指令数据格式是否符合NFC技术规范（ISO 14443、JIS 6319等）
- 使用isConnected()确认标签连接状态
- 根据标签技术类型使用正确的指令集
- 查阅标签厂商提供的指令文档

### Q4：后台读卡无法触发应用
**原因**：
- module.json5配置错误
- Wearable设备不支持后台读卡
- 多个应用匹配导致未选中当前应用

**解决方法**：
- 检查module.json5中skills是否包含"ohos.nfc.tag.action.TAG_FOUND"
- 检查uris中type字段格式是否为"tag-tech/"前缀加技术类型
- Wearable设备只能使用前台读卡模式
- 如果多个应用匹配，系统会弹出应用选择器，用户需手动选择

### Q5：前台读卡时卡模拟功能异常
**原因**：
- 使用tag.on注册前台读卡会关闭卡模拟功能

**解决方法**：
- 如果需要同时支持卡模拟，使用tag.registerForegroundDispatch代替tag.on
- tag.registerForegroundDispatch允许NFC卡模拟功能保持开启状态

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "tagUid": "标签UID（十六进制字符串）",
  "technology": ["NfcA", "IsoDep"],
  "connected": true,
  "responseData": [0x01, 0x02, 0x03, 0x04],
  "apiUsed": [
    "tag.getTagInfo",
    "tag.getIsoDep",
    "isoDep.connect",
    "isoDep.isConnected",
    "isoDep.transmit"
  ]
}
```

## 参考文档

- [API开发指南](references/nfc-tag-access-guide.md)
- [API参考说明](references/js-apis-nfctag.md)

## 完整示例代码

- [前台读卡示例](assets/nfc_foreground_read_example.ets)
- [后台读卡示例](assets/nfc_background_read_example.ets)
- [module.json5配置示例](assets/module.json5.example.json)
