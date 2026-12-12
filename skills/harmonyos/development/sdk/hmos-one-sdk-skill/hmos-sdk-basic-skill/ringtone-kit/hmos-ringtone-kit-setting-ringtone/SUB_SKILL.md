---
name: hmos-ringtone-kit-setting-ringtone
description: 设置铃声，支持来电/短信/通知/闹钟铃声类型，支持MP3/OGG/FLAC/AAC/MP2/M4A格式，最大时长300秒，适用于个性化铃声设置场景
---

# 设置铃声技能

## 功能描述

本技能提供 HarmonyOS 铃声设置功能，支持将本地音频文件设置为系统铃声。支持来电、短信、通知、闹钟四种铃声类型，支持 MP3、OGG、FLAC、AAC、MP2、M4A 六种音频格式，不同铃声类型有不同的时长限制（闹钟300秒，来电60秒，短信和通知7秒）。

## 使用场景

### 触发词
- "设置铃声"
- "设置来电铃声"
- "设置短信铃声"
- "设置通知铃声"
- "设置闹钟铃声"
- "自定义铃声"
- "Ringtone Kit"

### 能做
- 查询系统支持的铃声类型
- 查询指定铃声类型支持的文件格式
- 查询指定铃声类型和文件格式的最大时长
- 拉起系统铃声设置弹窗，让用户选择铃声类型并设置铃声
- 支持同步和异步两种调用方式

### 绝不做
- 不支持设置网络音频文件为铃声（必须是本地文件）
- 不支持超过时长限制的音频文件
- 不支持不支持的文件格式（仅支持MP3/OGG/FLAC/AAC/MP2/M4A）
- 不支持在后台静默设置铃声（必须拉起弹窗让用户确认）

### 补充
- 文件路径必须具有访问权限
- 文件名长度限制为1000字符
- 需要 UIAbilityContext 上下文
- 起始版本：5.0.0(12)

## 调用规范和规则

### 输入约束
- 文件格式：仅支持 MP3、OGG、FLAC、AAC、MP2、M4A
- 文件路径：必须是有访问权限的本地文件路径
- 文件名长度：最大1000字符
- 时长限制：
  - 闹钟铃声：最大300秒
  - 来电铃声：最大60秒
  - 短信铃声：最大7秒
  - 通知铃声：最大7秒

### 执行约束
- 必须在 UIAbility 上下文中调用
- 必须拉起系统弹窗让用户确认
- 文件必须存在且可访问
- 用户可取消操作

### 内容约束
- 禁止设置网络音频文件
- 禁止设置超过时长限制的文件
- 禁止使用不支持的文件格式
- 禁止在后台静默设置铃声

### 降级约束
- 文件不存在：提示用户文件路径错误，检查文件是否存在
- 用户取消：正常情况，不做额外处理
- 弹窗失败：提示用户稍后重试或通过系统设置手动设置
- 调用系统接口失败：提示用户检查系统版本或联系技术支持

## 调用流程和步骤

### 步骤1：准备阶段

**导入模块**：
```typescript
import { common } from '@kit.AbilityKit';
import { ringtone } from '@kit.RingtoneKit';
import { uniformTypeDescriptor } from '@kit.ArkData';
import { JSON } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';

const APP_TAG = "Ringtone_Demo";
const DOMAIN = 0x0001;
```

**前置校验**：
1. 检查系统是否支持自定义铃声类型：调用 `ringtone.getSupportedRingtoneTypes()`
2. 检查文件格式是否支持：调用 `ringtone.getSupportedDataTypes(ringtoneType)`
3. 检查文件时长是否符合要求：调用 `ringtone.getSupportedMaxDuration(ringtoneType, dataType)`
4. 确认文件存在：检查文件路径是否有效

### 步骤2：查询支持信息（可选）

**查询支持的铃声类型**：
```typescript
let ringtoneTypeList: Array<ringtone.RingtoneType> = ringtone.getSupportedRingtoneTypes();
hilog.info(DOMAIN, APP_TAG, '支持的铃声类型: ' + JSON.stringify(ringtoneTypeList));
```

**查询支持的文件格式**：
```typescript
let dataTypeList: Array<uniformTypeDescriptor.UniformDataType> = 
  ringtone.getSupportedDataTypes(ringtone.RingtoneType.NOTIFICATION);
hilog.info(DOMAIN, APP_TAG, '通知铃声支持的文件格式: ' + JSON.stringify(dataTypeList));
```

**查询最大时长**：
```typescript
let maxDuration: number = ringtone.getSupportedMaxDuration(
  ringtone.RingtoneType.MESSAGE, 
  uniformTypeDescriptor.UniformDataType.MP3
);
hilog.info(DOMAIN, APP_TAG, '短信铃声MP3格式最大时长: ' + maxDuration + '秒');
```

### 步骤3：设置铃声（Promise方式）

**示例代码**：
```typescript
async function setRingtone(context: common.UIAbilityContext, audioPath: string): Promise<void> {
  try {
    // 提取文件名
    let splitList = audioPath.split('/');
    let fileName = splitList[splitList.length - 1];
    
    hilog.info(DOMAIN, APP_TAG, '音频路径: ' + audioPath);
    hilog.info(DOMAIN, APP_TAG, '文件名: ' + fileName);
    
    // 拉起铃声设置弹窗
    await ringtone.startRingtoneSetting(context, audioPath, fileName).then(res => {
      hilog.info(DOMAIN, APP_TAG, '设置的铃声类型: ' + JSON.stringify(res));
    });
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, APP_TAG, '设置铃声失败: ' + err.message + ', 错误码: ' + err.code);
    throw error;
  }
}
```

### 步骤4：设置铃声（Callback方式）

**示例代码**：
```typescript
function setRingtoneCallback(
  context: common.UIAbilityContext, 
  audioPath: string,
  callback: (err: BusinessError | null, ringtoneType?: ringtone.RingtoneType) => void
): void {
  try {
    // 提取文件名
    let splitList = audioPath.split('/');
    let fileName = splitList[splitList.length - 1];
    
    hilog.info(DOMAIN, APP_TAG, '音频路径: ' + audioPath);
    hilog.info(DOMAIN, APP_TAG, '文件名: ' + fileName);
    
    // 拉起铃声设置弹窗
    ringtone.startRingtoneSetting(context, audioPath, fileName, (err, res) => {
      if (err) {
        hilog.error(DOMAIN, APP_TAG, '设置铃声失败: ' + err.message + ', 错误码: ' + err.code);
        callback(err);
      } else {
        hilog.info(DOMAIN, APP_TAG, '设置的铃声类型: ' + JSON.stringify(res));
        callback(null, res);
      }
    });
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, APP_TAG, '设置铃声异常: ' + err.message + ', 错误码: ' + err.code);
    callback(err);
  }
}
```

### 步骤5：错误处理

**错误处理代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

try {
  await setRingtone(this.context, audioPath);
} catch (error) {
  let err: BusinessError = error as BusinessError;
  
  switch (err.code) {
    case 401:
      console.error('参数错误，请检查参数是否正确');
      break;
    case 1011600001:
      console.warn('用户取消设置铃声');
      break;
    case 1011600002:
      console.error('文件不存在，请检查文件路径: ' + audioPath);
      break;
    case 1011600003:
      console.error('弹出框错误，请稍后重试');
      break;
    case 1011600004:
      console.error('调用系统接口失败，请检查系统版本');
      break;
    case 1011699999:
      console.error('系统内部错误，请联系技术支持');
      break;
    default:
      console.error('未知错误: ' + err.message);
  }
}
```

### 步骤6：降级处理

**降级处理代码**：
```typescript
async function setRingtoneWithFallback(
  context: common.UIAbilityContext, 
  audioPath: string
): Promise<void> {
  try {
    // 尝试使用 Promise 方式
    await setRingtone(context, audioPath);
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    
    // 如果是用户取消，不做额外处理
    if (err.code === 1011600001) {
      console.log('用户取消设置铃声');
      return;
    }
    
    // 如果是文件不存在，提示用户
    if (err.code === 1011600002) {
      console.warn('文件不存在，请检查文件路径是否正确');
      return;
    }
    
    // 其他错误，提示用户通过系统设置手动设置
    console.warn('设置铃声失败，请通过"设置 > 声音和振动"手动设置铃声');
  }
}
```

## 错误码说明

| 错误码 | 说明 | 可能原因 | 解决方法 |
|-------|------|---------|---------|
| 401 | 参数非法 | 参数填写不正确 | 检查参数必填项、取值范围是否正确 |
| 1011600001 | 用户取消 | 用户拉起弹框后取消操作 | 正常情况，无需处理或提示用户可重新设置 |
| 1011600002 | 文件不存在 | 文件未创建成功就调用了接口 | 确保文件路径下存在对应文件后再调用 |
| 1011600003 | 弹出框错误 | 系统内部错误 | 稍后重试或联系技术支持 |
| 1011600004 | 调用系统接口失败 | 系统内部错误 | 稍后重试或联系技术支持 |
| 1011699999 | 系统内部错误 | 未知错误 | 稍后重试或联系技术支持 |

## 编译和修复问题

### 依赖声明

铃声服务相关模块均为 HarmonyOS 系统 Kit，通过 `import { ... } from '@kit.*'` 直接导入即可，**无需**在 `oh-package.json5` 的 `dependencies` 中声明。`@kit.*` 不是 ohpm 包，若误将其写入 dependencies 会导致 `ohpm install` 报错（找不到包）。

仅需在代码顶部导入：
```typescript
import { common } from '@kit.AbilityKit';
import { ringtone } from '@kit.RingtoneKit';
import { uniformTypeDescriptor } from '@kit.ArkData';
import { JSON } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';  // 若需准备测试音频文件
```

`oh-package.json5`（entry 模块）依赖保持为空即可：
```json5
{
  "name": "entry",
  "version": "1.0.0",
  "dependencies": {}
}
```

### 环境要求
- HarmonyOS API：最低版本 5.0.0(12)，推荐 6.1.1(24) 及以上
- 系统能力：SystemCapability.Ringtone.Core
- DevEco Studio / Command Line Tools：推荐最新版本
- `build-profile.json5` 中 `compatibleSdkVersion` 与 `targetSdkVersion` 需 ≥ 5.0.0(12)

### 常见编译问题

**问题1：找不到模块 '@kit.RingtoneKit'**
```
Error: Cannot find module '@kit.RingtoneKit'
```
**解决方法**：确认 `build-profile.json5` 中 `compatibleSdkVersion` ≥ `5.0.0(12)`（API 12）。系统 Kit 无需在 `oh-package.json5` 声明，仅靠 `import` 引入；API 版本过低会导致该 Kit 未包含在 SDK 中。

**问题2：ArkTS 警告 "The system capacity of this api 'ringtone' is not supported on all devices"**
```
WARN: ArkTS: The system capacity of this api 'ringtone' is not supported on all devices
```
**解决方法**：这是**警告**而非错误，不影响编译通过。铃声服务系统能力为 `SystemCapability.Ringtone.Core`，并非所有设备都支持，编译期会输出告警，构建仍可成功。若需消除告警，可在调用前做设备能力判断或忽略。

**问题3：获取 UIAbilityContext 的方式**
- 在 `@Entry` 组件属性中：`private context = this.getUIContext().getHostContext() as common.UIAbilityContext;`
- 在 `aboutToAppear` 等生命周期中：`let ctx = getContext(this) as common.UIAbilityContext;`（会触发 `getContext` 已废弃的告警，可正常编译；如需避免告警优先使用前一种方式）。

**问题4：uniformTypeDescriptor 导入失败**
```
Error: Cannot find module '@kit.ArkData'
```
**解决方法**：`uniformTypeDescriptor` 从 `@kit.ArkData` 导入，确认 API 版本 ≥ 12。系统 Kit 无需声明依赖。

**问题5：签名相关告警 "No signingConfigs profile is configured"**
```
WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured in current project.
```
**解决方法**：未配置签名时仍可生成 `entry-default-unsigned.hap`，编译不受影响。如需安装到设备，在 DevEco Studio 中配置签名。

## 常见问题与解决方法

### Q1：设置铃声时提示文件不存在
**原因**：传入的文件路径不正确或文件未创建成功
**解决方法**：
- 检查文件路径是否正确
- 确保文件已经创建并保存到指定路径
- 使用 `fs.access()` 检查文件是否存在

### Q2：用户取消设置铃声后如何处理
**原因**：用户在弹窗中点击取消按钮
**解决方法**：
- 这是正常情况，不需要特殊处理
- 可以提示用户"设置已取消，可随时重新设置"
- 错误码为 1011600001

### Q3：如何获取支持的文件格式
**原因**：不同铃声类型支持的文件格式不同
**解决方法**：
- 调用 `ringtone.getSupportedDataTypes(ringtoneType)` 查询
- 当前支持格式：MP3、OGG、FLAC、AAC、MP2、M4A

### Q4：文件时长超过限制怎么办
**原因**：不同铃声类型有不同的时长限制
**解决方法**：
- 调用 `ringtone.getSupportedMaxDuration(ringtoneType, dataType)` 查询最大时长
- 使用音频处理工具裁剪音频文件
- 闹钟：300秒，来电：60秒，短信/通知：7秒

### Q5：设置铃声时没有弹出弹窗
**原因**：可能是权限问题或系统接口调用失败
**解决方法**：
- 检查是否有 UIAbilityContext 上下文
- 检查系统版本是否支持（5.0.0(12) 及以上）
- 查看错误码是否为 1011600003 或 1011600004
- 尝试通过系统设置手动设置铃声

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "ringtoneType": "CALL | MESSAGE | NOTIFICATION | ALARM",
  "audioPath": "设置的音频文件路径",
  "fileName": "文件名",
  "apiUsed": [
    "ringtone.getSupportedRingtoneTypes",
    "ringtone.getSupportedDataTypes",
    "ringtone.getSupportedMaxDuration",
    "ringtone.startRingtoneSetting"
  ]
}
```

## 参考文档

- [API开发指南](references/ringtone-preparations.md)
- [API参考说明](references/ringtone-ringtone.md)
- [错误码说明](references/ringtone-error-code.md)

## 完整示例代码

- [ArkTS完整示例](assets/ringtone_demo.ets)
- [配置文件示例](assets/module.json5)
