---
name: hmos-background-tasks-kit-continuous-task
description: 申请和管理HarmonyOS长时任务，支持11种后台任务类型，单UIAbility最多申请10个长时任务，需要在module.json5声明backgroundModes并申请ohos.permission.KEEP_BACKGROUND_RUNNING权限，适用于音乐播放、导航定位、数据传输、蓝牙业务等后台持续运行场景
---

# 长时任务技能

## 功能描述

本技能提供HarmonyOS长时任务的申请、管理和取消功能，使应用在退至后台后能够长时间运行用户可感知的任务，防止应用进程被挂起或终止。支持11种后台任务类型，包括数据传输、音视频播放、录制、定位导航、蓝牙相关业务、多设备互联、音视频通话、计算任务等。申请长时任务后，系统会在通知栏显示相关消息，用户删除通知栏消息时，系统会自动停止长时任务。

### 支持的长时任务类型

| 参数名 | 描述 | 配置项 | API版本支持 |
|-------|------|--------|-----------|
| DATA_TRANSFER | 数据传输 | dataTransfer | API 9+ |
| AUDIO_PLAYBACK | 音视频播放，支持元服务（API 12+） | audioPlayback | API 9+ |
| AUDIO_RECORDING | 录制 | audioRecording | API 9+ |
| LOCATION | 定位导航，支持元服务（API 26+） | location | API 9+ |
| BLUETOOTH_INTERACTION | 蓝牙相关业务 | bluetoothInteraction | API 9+ |
| MULTI_DEVICE_CONNECTION | 多设备互联，支持元服务（API 12+） | multiDeviceConnection | API 9+ |
| VOIP | 音视频通话 | voip | API 13+ |
| TASK_KEEPING | 计算任务，对PC/2in1设备开放 | taskKeeping | API 21+ |
| MODE_AV_PLAYBACK_AND_RECORD | 多媒体相关业务，支持元服务（API 26+） | avPlaybackAndRecord | API 22+ |
| MODE_SPECIAL_SCENARIO_PROCESSING | 特殊场景类型（仅Phone/Tablet/PC/2in1） | specialScenarioProcessing | API 22+ |
| MODE_NEARLINK | 星闪业务 | nearlink | API 26+ |

## 使用场景

### 触发词
- "申请长时任务" - 申请后台持续运行任务
- "后台播放音乐" - 音视频播放场景
- "后台导航" - 定位导航场景
- "后台数据传输" - 数据上传下载场景
- "蓝牙后台传输" - 蓝牙相关业务
- "取消长时任务" - 停止后台任务
- "监听长时任务取消" - 监听任务取消事件
- "长时任务" - 泛指所有后台持续任务场景

### 能做
- 申请单一或多种类型的长时任务（API 21+支持最多10个）
- 取消当前UIAbility的所有长时任务或指定ID的长时任务
- 监听长时任务取消和暂停事件
- 更新长时任务类型（从单一类型更新为多类型）
- 处理蓝牙/星闪断连后的重新保活机制

### 绝不做
- 不在前台执行时申请长时任务（建议在onBackground生命周期申请）
- 申请长时任务后不执行相应的业务（会被系统管控）
- 执行的业务类型与申请的不一致（会被系统管控）
- 业务已执行完但不取消长时任务（会被系统挂起）
- 未申请长时任务但在后台执行音视频播放或录音（会被系统查杀）

### 补充
- 从API version 21开始，支持一个UIAbility同一时刻申请多个长时任务，最多10个
- API version 20及之前版本，一个UIAbility同一时刻仅支持申请一个长时任务
- 申请AUDIO_PLAYBACK类型必须接入AVSession（媒体会话服务）
- 申请DATA_TRANSFER类型需要更新进度，否则会被取消（首次更新超过10分钟）
- 仅申请蓝牙/星闪长时任务时，断连后系统会取消任务，需主动注册暂停监听并实现重新保活机制
- 长时任务申请成功后会在通知栏显示通知，建议推迟到onBackground生命周期执行

## 调用规范和规则

### 输入约束
- 长时任务类型：必须从11种支持的类型中选择，符合业务场景
- 权限声明：必须申请ohos.permission.KEEP_BACKGROUND_RUNNING权限
- 配置文件：必须在module.json5中声明backgroundModes配置项
- Context：必须使用UIAbility的Context（Stage模型）
- WantAgent：必须创建有效的WantAgent对象用于通知栏点击跳转

### 执行约束
- 最大长时任务数量：API 21+最多10个，API 20及之前仅1个
- 申请时机：建议在onBackground生命周期申请，避免在前台时显示通知
- 业务执行：申请后必须立即执行相应业务，否则会被系统管控
- 进度更新：DATA_TRANSFER类型需定期更新进度（不超过10分钟）
- 取消时机：业务结束或用户主动停止时必须立即取消

### 内容约束
- 禁止申请与实际业务不一致的长时任务类型
- 禁止申请长时任务后不执行任何业务
- 禁止业务执行完后不取消长时任务
- 禁止未申请长时任务但后台执行音视频播放/录音等行为
- 禁止使用高危权限申请长时任务（系统应用专用）

### 降级约束
- 权限不足：提示用户申请权限或使用其他方案
- 申请失败：检查错误码，根据错误类型提供解决方案
- 系统管控：调整业务逻辑，确保业务类型与申请一致
- 蓝牙/星闪断连：注册暂停监听，实现重新保活机制

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查是否已申请ohos.permission.KEEP_BACKGROUND_RUNNING权限
2. 检查module.json5是否已声明backgroundModes配置项
3. 检查当前是否处于UIAbility的onBackground生命周期（建议）
4. 确定需要申请的长时任务类型（单一或多种类型）

**配置文件准备**：

在module.json5中声明backgroundModes：
```json
{
  "module": {
    "abilities": [
      {
        "name": "EntryAbility",
        "backgroundModes": [
          "audioPlayback",
          "location",
          "bluetoothInteraction"
        ]
      }
    ]
  }
}
```

### 步骤2：申请长时任务（单一类型）

**导入必要模块**：
```typescript
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { wantAgent, WantAgent } from '@kit.AbilityKit';
// 在元服务中，请删除WantAgent导入
```

**创建WantAgent对象**：
```typescript
let wantAgentInfo: wantAgent.WantAgentInfo = {
  // 点击通知后，将要执行的动作列表
  wants: [
    {
      bundleName: 'com.example.myapplication',
      abilityName: 'EntryAbility'
    }
  ],
  // 指定点击通知栏消息后的动作是拉起ability
  actionType: wantAgent.OperationType.START_ABILITY,
  // 使用者自定义的一个私有值
  requestCode: 0,
  // 点击通知后，动作执行属性
  actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG],
  // 车钥匙长时任务子类型（API 16+，仅bluetoothInteraction类型）
  // extraInfo: {
    // [backgroundTaskManager.BackgroundModeType.SUB_MODE]: backgroundTaskManager.BackgroundSubMode.CAR_KEY
  // }
};
```

**申请长时任务**：
```typescript
async function startContinuousTask(context: Context): Promise<void> {
  try {
    // 通过wantAgent模块获取WantAgent对象
    // 在元服务中：const wantAgentObj: object = await wantAgent.getWantAgent(wantAgentInfo);
    const wantAgentObj: WantAgent = await wantAgent.getWantAgent(wantAgentInfo);
    
    try {
      // 申请单一类型长时任务
      await backgroundTaskManager.startBackgroundRunning(
        context,
        backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK,
        wantAgentObj
      );
      console.info('Operation startBackgroundRunning succeeded');
      
      // 此处执行具体的长时任务逻辑，如播音等
      // 系统会对业务场景的真实性进行检测，如果没有实际执行对应的业务，系统可能会取消对应的长时任务并挂起应用
      // ...
    } catch (error) {
      console.error(`Failed to startBackgroundRunning. Code: ${(error as BusinessError).code}, Message: ${(error as BusinessError).message}`);
    }
  } catch (error) {
    console.error(`Failed to getWantAgent. Code: ${(error as BusinessError).code}, Message: ${(error as BusinessError).message}`);
  }
}
```

### 步骤3：申请多个长时任务（API 21+）

**申请多类型长时任务**：
```typescript
async function startMultipleContinuousTasks(context: Context): Promise<void> {
  try {
    const wantAgentObj: WantAgent = await wantAgent.getWantAgent(wantAgentInfo);
    
    try {
      // 申请多个类型的长时任务
      let bgModes: Array<backgroundTaskManager.BackgroundMode> = [
        backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK,
        backgroundTaskManager.BackgroundMode.LOCATION,
        backgroundTaskManager.BackgroundMode.BLUETOOTH_INTERACTION
      ];
      
      const res: backgroundTaskManager.ContinuousTaskNotification =
        await backgroundTaskManager.startBackgroundRunning(context, {
          bgModes: bgModes,
          wantAgent: wantAgentObj
        });
      
      console.info(`StartBackgroundRunning succeeded, notificationId: ${res.notificationId}`);
      
      // 执行具体的长时任务逻辑
      // ...
    } catch (error) {
      console.error(`Failed to startBackgroundRunning. Code: ${(error as BusinessError).code}, Message: ${(error as BusinessError).message}`);
    }
  } catch (error) {
    console.error(`Failed to getWantAgent. Code: ${(error as BusinessError).code}, Message: ${(error as BusinessError).message}`);
  }
}
```

### 步骤4：监听长时任务事件

**监听长时任务取消事件（API 15+）**：
```typescript
function onContinuousTaskCancel(): void {
  try {
    backgroundTaskManager.on('continuousTaskCancel', (info: backgroundTaskManager.ContinuousTaskCancelInfo) => {
      console.info(`ContinuousTaskCancel id: ${info.id}`);
      console.info(`ContinuousTaskCancel reason: ${info.reason}`);
      
      // 处理长时任务取消事件
      // 根据取消原因执行相应的清理工作
    });
    console.info('Succeeded in registering continuousTaskCancel callback');
  } catch (error) {
    console.error(`Failed to register callback. Code: ${(error as BusinessError).code}, Message: ${(error as BusinessError).message}`);
  }
}
```

**监听长时任务暂停事件（蓝牙/星闪断连）**：
```typescript
function onContinuousTaskSuspend(): void {
  try {
    backgroundTaskManager.on('continuousTaskSuspend', (info: backgroundTaskManager.ContinuousTaskSuspendInfo) => {
      console.info(`ContinuousTaskSuspend id: ${info.id}`);
      console.info(`ContinuousTaskSuspend reason: ${info.reason}`);
      
      // 处理长时任务暂停事件（蓝牙/星闪断连）
      // 主动发起扫描以实现重新保活
    });
    console.info('Succeeded in registering continuousTaskSuspend callback');
  } catch (error) {
    console.error(`Failed to register callback. Code: ${(error as BusinessError).code}, Message: ${(error as BusinessError).message}`);
  }
}
```

### 步骤5：取消长时任务

**取消所有长时任务**：
```typescript
async function stopAllContinuousTasks(context: Context): Promise<void> {
  try {
    await backgroundTaskManager.stopBackgroundRunning(context);
    console.info('Succeeded in stopping all continuous tasks');
    
    // 此处结束具体的长时任务的执行
    // 后台播放音频的应用，在停止长时任务的同时，需要暂停或停止音频流，否则应用会被系统强制终止
    // ...
  } catch (error) {
    console.error(`Failed to stopBackgroundRunning. Code: ${(error as BusinessError).code}, Message: ${(error as BusinessError).message}`);
  }
}
```

**取消指定ID的长时任务（API 21+）**：
```typescript
async function stopSpecificContinuousTask(context: Context, taskId: number): Promise<void> {
  try {
    await backgroundTaskManager.stopBackgroundRunning(context, taskId);
    console.info(`Succeeded in stopping continuous task ${taskId}`);
  } catch (error) {
    console.error(`Failed to stopBackgroundRunning. Code: ${(error as BusinessError).code}, Message: ${(error as BusinessError).message}`);
  }
}
```

### 步骤6：错误处理

**错误处理代码**：
```typescript
try {
  await startContinuousTask(this.context);
} catch (error) {
  const businessError = error as BusinessError;
  switch (businessError.code) {
    case 201:
      console.error('Permission denied. Please apply for ohos.permission.KEEP_BACKGROUND_RUNNING');
      break;
    case 202:
      console.error('Not System App. This feature is only available for system applications');
      break;
    case 401:
      console.error('Parameter error. Check parameter types and values');
      break;
    case 9800001:
      console.error('Memory operation failed');
      break;
    case 9800005:
      console.error('Continuous task verification failed. Check backgroundModes declaration');
      break;
    case 9800006:
      console.error('Notification verification failed. Check WantAgent configuration');
      break;
    default:
      console.error(`Unknown error: ${businessError.code}, ${businessError.message}`);
  }
}
```

### 步骤7：蓝牙重新保活机制（特殊场景）

**蓝牙断连后的重新保活**：
```typescript
// 1. 注册暂停监听
function setupBluetoothReconnection(): void {
  backgroundTaskManager.on('continuousTaskSuspend', async (info) => {
    if (info.reason === backgroundTaskManager.ContinuousTaskSuspendReason.BLUETOOTH_DISCONNECTED) {
      // 2. 主动发起BLE扫描
      await startBLEScan();
    }
  });
  
  // 3. 订阅BLE扫描结果
  ble.on('BLEDeviceFind', (data) => {
    // 4. 检测设备是否重回连接范围
    if (isTargetDevice(data)) {
      // 5. 主动恢复蓝牙连接
      connectToDevice(data.deviceId);
    }
  });
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限被拒绝 | 申请ohos.permission.KEEP_BACKGROUND_RUNNING权限，参考声明权限文档 |
| 202 | 不是系统应用 | 检查是否为系统应用，某些功能仅对系统应用开放 |
| 401 | 参数错误 | 检查参数类型和值是否正确，确保Context、BackgroundMode、WantAgent有效 |
| 9800001 | 内存操作失败 | 检查系统内存状态，释放不必要的资源 |
| 9800002 | 数据写入失败 | 检查参数有效性，确保参数序列化正确 |
| 9800003 | 内部事务失败 | 重试操作，检查系统服务状态 |
| 9800004 | 系统服务操作失败 | 检查系统服务是否正常运行，重启应用 |
| 9800005 | 长时任务验证失败 | 检查backgroundModes配置项是否正确声明 |
| 9800006 | 通知验证失败 | 检查WantAgent配置是否正确，确保通知栏功能可用 |
| 9800007 | 长时任务存储失败 | 检查系统存储状态，清理缓存 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.BackgroundTasksKit": "latest",
    "@kit.AbilityKit": "latest",
    "@kit.BasicServicesKit": "latest"
  }
}
```

### 环境要求
- HarmonyOS SDK：API version 9及以上
- DevEco Studio：3.1及以上
- Target SDK：根据使用的API版本选择（API 21+支持多任务）

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.BackgroundTasksKit'
```
**解决方法**：检查HarmonyOS SDK版本是否支持，确保DevEco Studio已正确配置SDK路径

**问题2：权限配置错误**
```
Error: Permission ohos.permission.KEEP_BACKGROUND_RUNNING not granted
```
**解决方法**：在module.json5中声明权限，参考声明权限文档

**问题3：backgroundModes未声明**
```
Error: Continuous task verification failed (9800005)
```
**解决方法**：在module.json5的abilities中添加backgroundModes配置项

**问题4：WantAgent创建失败**
```
Error: Notification verification failed (9800006)
```
**解决方法**：检查WantAgentInfo配置，确保bundleName和abilityName正确

## 常见问题与解决方法

### Q1：申请长时任务后应用被挂起
**原因**：申请长时任务后未执行相应的业务，或业务类型与申请的不一致
**解决方法**：
- 确保申请后立即执行相应的业务（如播音、导航等）
- 确保业务类型与申请的BackgroundMode一致
- 系统会检测业务真实性，避免虚假申请

### Q2：音视频播放被系统静音冻结
**原因**：申请AUDIO_PLAYBACK但未接入AVSession，或未实际播放音频
**解决方法**：
- 必须接入AVSession（媒体会话服务）
- 确保实际有音频播放行为
- 监听音频暂停事件，暂停时取消长时任务

### Q3：蓝牙长时任务因断连被取消
**原因**：仅申请蓝牙长时任务，设备远离导致蓝牙断连
**解决方法**：
- 注册continuousTaskSuspend监听事件
- 断连后主动发起BLE扫描
- 成功扫描到设备后主动恢复连接
- 系统检测到恢复连接后重新激活长时任务

### Q4：数据传输长时任务被取消
**原因**：数据传输进度长时间未更新（超过10分钟）
**解决方法**：
- 定期更新数据传输进度
- 使用实况窗通知类型更新进度
- 确保进度更新频率不超过10分钟间隔

### Q5：通知栏消息无法点击跳转
**原因**：WantAgent配置错误或bundleName/abilityName不匹配
**解决方法**：
- 检查WantAgentInfo配置
- 确保bundleName和abilityName与实际应用一致
- 确保actionType设置为START_ABILITY

### Q6：元服务中无法使用长时任务
**原因**：元服务对长时任务类型有特殊限制
**解决方法**：
- 仅使用支持元服务的类型（AUDIO_PLAYBACK API 12+、LOCATION API 26+、MULTI_DEVICE_CONNECTION API 12+、MODE_AV_PLAYBACK_AND_RECORD API 26+）
- 删除WantAgent类型导入，使用object类型
- 检查元服务权限配置

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "taskType": "continuousTask",
  "backgroundModes": ["audioPlayback", "location"],
  "notificationId": 12345,
  "taskId": 1,
  "apiUsed": [
    "backgroundTaskManager.startBackgroundRunning",
    "wantAgent.getWantAgent",
    "backgroundTaskManager.on('continuousTaskCancel')"
  ],
  "permission": "ohos.permission.KEEP_BACKGROUND_RUNNING",
  "apiVersion": {
    "min": 9,
    "multiTask": 21,
    "voip": 13,
    "carKey": 16,
    "nearlink": 26
  }
}
```

## 参考文档

- [长时任务开发指南](references/continuous-task.md)
- [后台任务管理API参考](references/js-apis-resourceschedule-backgroundtaskmanager.md)

## 完整示例代码

- [ArkTS示例（申请单一长时任务）](assets/example_single_task.ets)
- [ArkTS示例（申请多个长时任务）](assets/example_multi_task.ets)
- [ArkTS示例（蓝牙重新保活）](assets/example_bluetooth_reconnect.ets)
- [配置文件示例](assets/module.json5_example.json)
