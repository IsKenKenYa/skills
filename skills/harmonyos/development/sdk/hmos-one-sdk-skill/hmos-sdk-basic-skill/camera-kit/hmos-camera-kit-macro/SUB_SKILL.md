---
name: hmos-camera-kit-macro
description: 查询并设置相机微距拍摄能力+支持开启/关闭/状态监听+需设备支持且Session已配置+适用于近距离拍摄微小物体场景
---

# 相机微距能力设置技能

## 功能描述

本技能提供相机微距拍摄能力的完整实现方案,包括查询设备是否支持微距、开启/关闭微距功能以及监听微距状态变化。微距能力通过光学设计与算法优化,实现近距离对焦并清晰捕捉微小物体细节,适用于拍摄昆虫、花卉、珠宝等微小物体的场景。

**核心功能**:
- 查询设备微距能力支持情况(`isMacroSupported`)
- 开启或关闭微距模式(`enableMacro`)
- 监听微距状态变化(`on('macroStatusChanged')`)

**技术特点**:
- API version 19开始支持微距查询和设置
- API version 20开始支持微距状态监听
- 需要在PhotoSession.commitConfig之后调用
- 系统能力:SystemCapability.Multimedia.Camera.Core

## 使用场景

### 触发词
- "微距拍摄" - 查询并开启微距能力
- "近距离拍摄" - 查询设备是否支持近距离对焦
- "微距能力" - 设置微距拍摄模式
- "开启微距" - 启用微距功能
- "关闭微距" - 禁用微距功能
- "监听微距状态" - 注册微距状态变化监听
- "拍摄微小物体" - 使用微距模式拍摄细节
- "Camera Kit微距" - Camera Kit微距功能相关

### 能做
- 查询当前设备是否支持微距拍摄能力
- 开启相机微距拍摄模式,实现近距离对焦
- 关闭微距模式,恢复正常拍摄模式
- 监听微距状态变化,获取实时状态通知
- 提供完整的错误处理和降级方案
- 支持在元服务中使用(API version 19+)

### 绝不做
- 不在设备不支持微距时强制开启微距模式
- 不在Session未配置(commitConfig未调用)时调用微距API
- 不使用高危函数(eval、exec等)
- 不跳过isMacroSupported查询直接调用enableMacro
- 不在on监听回调中调用off注销监听
- 不处理超出Camera Kit范围的请求

### 补充
- **API版本要求**:查询和设置需API version 19+,状态监听需API version 20+
- **前置条件**:需要已创建PhotoSession并调用commitConfig完成配置
- **设备限制**:仅在支持微距能力的设备上可用
- **兼容性**:支持在元服务中使用
- **系统能力**:SystemCapability.Multimedia.Camera.Core

## 调用规范和规则

### 输入约束
- PhotoSession对象:必须已创建且完成配置(commitConfig已调用)
- enabled参数:boolean类型,仅接受true或false
- callback函数:必须是AsyncCallback<boolean>类型的函数
- 设备要求:设备必须支持微距能力(通过isMacroSupported查询)

### 执行约束
- 最大耗时:API调用应在100ms内完成
- 最大迭代次数:单次执行中API调用不超过5次
- API调用频次:状态监听注册后可持续监听,无需重复注册
- 查询顺序:必须先调用isMacroSupported,再调用enableMacro
- Session状态:必须在commitConfig之后调用微距API

### 内容约束
- 禁止生成:不生成虚假的API调用代码、不生成未验证的参数值
- 禁止使用高危函数:eval、exec、os.system、Function构造器等
- 禁止操作:不修改Session配置、不绕过查询直接开启微距
- 代码规范:遵循ArkTS语法规范,增加参数校验和异常捕获

### 降级约束
- 设备不支持:提示用户当前设备不支持微距功能,建议使用其他拍摄模式
- Session未配置:提示需要先完成Session配置,提供配置示例代码
- API调用失败:捕获错误码,提供详细错误信息和解决建议
- 监听注册失败:提示检查callback函数格式和Session状态
- 网络异常:不涉及网络请求,无网络降级需求

## 调用流程和步骤

### 步骤1:准备阶段

**前置校验**:
1. 检查PhotoSession对象是否已创建
2. 检查Session是否已调用commitConfig完成配置
3. 检查设备API version是否满足要求(≥19)
4. 检查系统能力是否支持(SystemCapability.Multimedia.Camera.Core)

**参数准备**:
```typescript
import { camera } from '@kit.CameraKit';
import { BusinessError } from '@kit.BasicServicesKit';

let photoSession: camera.PhotoSession = createPhotoSession();
```

### 步骤2:查询微距能力支持

**API调用**:isMacroSupported

**示例代码**:
```typescript
function queryMacroSupport(photoSession: camera.PhotoSession): boolean {
  try {
    let isSupported: boolean = photoSession.isMacroSupported();
    console.info(`Macro supported: ${isSupported}`);
    return isSupported;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Query macro support failed, error code: ${err.code}`);
    return false;
  }
}
```

**判定条件**:
- 返回true:设备支持微距,可继续开启微距模式
- 返回false:设备不支持微距,应提示用户并终止流程

### 步骤3:开启/关闭微距能力

**API调用**:enableMacro

**示例代码**:
```typescript
function enableMacro(photoSession: camera.PhotoSession, enabled: boolean): void {
  let isSupported: boolean = photoSession.isMacroSupported();
  if (!isSupported) {
    console.warn('Device does not support macro mode');
    return;
  }
  
  try {
    photoSession.enableMacro(enabled);
    console.info(`Macro mode enabled: ${enabled}`);
  } catch (error) {
    let err = error as BusinessError;
    switch (err.code) {
      case 7400102:
        console.error('Operation not allowed. Session may not be configured.');
        break;
      case 7400103:
        console.error('Session not config. Call commitConfig first.');
        break;
      default:
        console.error(`Enable macro failed, error code: ${err.code}`);
    }
  }
}
```

**参数说明**:
- enabled=true:开启微距模式
- enabled=false:关闭微距模式

### 步骤4:监听微距状态变化(API version 20+)

**API调用**:on('macroStatusChanged')/off('macroStatusChanged')

**注册监听**:
```typescript
function registerMacroStatusChanged(photoSession: camera.PhotoSession): void {
  function callback(err: BusinessError, macroStatus: boolean): void {
    if (err !== undefined && err.code !== 0) {
      console.error(`Callback Error, errorCode: ${err.code}`);
      return;
    }
    console.info(`Macro state changed: ${macroStatus}`);
  }
  
  photoSession.on('macroStatusChanged', callback);
  console.info('Macro status listener registered');
}
```

**注销监听**:
```typescript
function unregisterMacroStatusChanged(photoSession: camera.PhotoSession): void {
  photoSession.off('macroStatusChanged');
  console.info('Macro status listener unregistered');
}
```

**注意事项**:
- 不要在on监听回调中调用off注销监听
- API version 20开始支持状态监听
- callback参数:err(BusinessError),macroStatus(boolean)

### 步骤5:错误处理和降级

**错误处理代码**:
```typescript
async function handleMacroOperation(photoSession: camera.PhotoSession): Promise<void> {
  try {
    let isSupported = queryMacroSupport(photoSession);
    
    if (!isSupported) {
      console.warn('Fallback: Device does not support macro mode');
      return;
    }
    
    enableMacro(photoSession, true);
    console.info('Macro mode enabled successfully');
    
  } catch (error) {
    let err = error as BusinessError;
    
    switch (err.code) {
      case 7400102:
        console.error('Operation not allowed. Fallback: Check Session configuration.');
        break;
      case 7400103:
        console.error('Session not config. Fallback: Call commitConfig before enabling macro.');
        break;
      default:
        console.error(`Unknown error: ${err.code}. Fallback: Use normal shooting mode.`);
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 7400102 | Operation not allowed | 检查Session状态,确保已调用commitConfig完成配置 |
| 7400103 | Session not config | 在调用微距API前,必须先调用Session.commitConfig配置会话 |
| 其他错误码 | Camera服务异常 | 查看Camera错误码文档,根据具体错误码进行排查 |

**错误处理策略**:
1. 捕获所有错误并记录错误码
2. 根据错误码提供明确的解决建议
3. 提供降级方案(使用普通拍摄模式)
4. 避免程序崩溃,确保用户体验

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.CameraKit": "^1.0.0",
    "@kit.BasicServicesKit": "^1.0.0"
  }
}
```

### 环境要求
- HarmonyOS API version: ≥19(查询和设置),≥20(状态监听)
- DevEco Studio: ≥4.0
- Node.js: ≥14.0
- 系统能力:SystemCapability.Multimedia.Camera.Core

### 常见编译问题

**问题1:找不到camera模块**
```
Error: Cannot find module '@kit.CameraKit'
```
**解决方法**:
- 确保已安装HarmonyOS SDK
- 在DevEco Studio中配置正确的SDK路径
- 检查package.json依赖配置

**问题2:PhotoSession类型未定义**
```
Error: 'PhotoSession' is not defined
```
**解决方法**:
- 正确导入camera模块:`import { camera } from '@kit.CameraKit'`
- 使用完整类型名称:`camera.PhotoSession`

**问题3:API version不满足要求**
```
Error: Property 'enableMacro' does not exist on type 'PhotoSession'
```
**解决方法**:
- 检查设备API version是否≥19
- 在module.json5中配置minAPIVersion
- 使用条件编译处理不同版本兼容性

**问题4:系统能力不支持**
```
Error: SystemCapability not supported
```
**解决方法**:
- 检查设备是否支持SystemCapability.Multimedia.Camera.Core
- 使用canIUse接口查询系统能力
- 提供降级方案给不支持设备

## 常见问题与解决方法

### Q1:设备不支持微距功能怎么办?
**原因**:设备硬件或系统不支持微距拍摄能力
**解决方法**:
- 使用isMacroSupported接口查询支持情况
- 提示用户当前设备不支持微距功能
- 建议使用普通拍摄模式或其他拍摄功能
- 提供设备兼容性列表供用户参考

### Q2:调用enableMacro时报错7400103?
**原因**:Session未完成配置,未调用commitConfig
**解决方法**:
- 确保已创建PhotoSession对象
- 添加输入设备(camera.Input)
- 添加输出设备(camera.Output)
- 调用session.commitConfig()完成配置
- 在commitConfig之后调用微距API

### Q3:监听微距状态变化失败?
**原因**:API version不足或callback格式错误
**解决方法**:
- 检查设备API version是否≥20
- 确保callback函数格式正确:`(err: BusinessError, macroStatus: boolean) => void`
- 检查PhotoSession是否已创建并配置
- 不要在on监听回调中调用off注销

### Q4:如何判断微距功能是否已开启?
**原因**:需要获取当前微距状态
**解决方法**:
- 注册macroStatusChanged监听获取状态变化通知
- 监听callback中macroStatus参数表示当前状态(true=开启,false=关闭)
- 建议在应用启动时注册监听,持续跟踪状态变化

### Q5:微距模式下拍摄效果不理想?
**原因**:拍摄距离、光线、对焦等参数不合适
**解决方法**:
- 调整拍摄距离到合适的近距离范围(通常2-10cm)
- 确保充足的光线条件
- 等待对焦完成后再拍摄
- 结合其他拍摄功能(闪光灯、曝光调节)优化效果
- 提供拍摄技巧指导给用户

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "macroSupported": true,
  "macroEnabled": true,
  "apiVersion": 19,
  "systemCapability": "SystemCapability.Multimedia.Camera.Core",
  "apiUsed": [
    "isMacroSupported",
    "enableMacro",
    "on('macroStatusChanged')"
  ],
  "operationTime": "50ms",
  "deviceInfo": {
    "kit": "CameraKit",
    "module": "@ohos.multimedia.camera",
    "sessionType": "PhotoSession"
  }
}
```

**输出字段说明**:
- status:操作状态(success/failure)
- macroSupported:设备是否支持微距
- macroEnabled:微距是否已开启
- apiVersion:使用的API版本
- apiUsed:调用的API列表
- operationTime:操作耗时
- deviceInfo:设备和模块信息

## 参考文档

- [微距能力设置开发指南](references/camera-macro.md)
- [Camera API参考](references/arkts-apis-camera.md)
- [MacroQuery接口参考](references/arkts-apis-camera-macroquery.md)
- [Macro接口参考](references/arkts-apis-camera-macro.md)
- [PhotoSession接口参考](references/arkts-apis-camera-photosession.md)
- [Camera错误码](references/errorcode-camera.md)

## 完整示例代码

- [ArkTS完整示例](assets/macro_example.ets) - 包含完整的微距查询、设置和监听流程
- [Session配置示例](assets/session_config.ets) - PhotoSession创建和配置示例
- [错误处理示例](assets/error_handling.ets) - 完整的错误捕获和降级处理
