---
name: hmos-intents-kit-habit-recommendation
description: 注册并共享预置垂域意图数据实现习惯推荐接入，支持UIAbility和Form两种执行模式处理推荐卡片跳转，受限于每天20次/50KB共享配额且仅允许使用预置意图名称，适用于音乐播放续听、视频内容推荐、歌曲列表展示等系统级习惯推荐场景
---

# Intents Kit 习惯推荐接入方案技能

## 功能描述

本技能提供 Intents Kit 习惯推荐功能的端侧接入能力，覆盖意图注册、意图共享、意图调用三个核心环节。开发者按照标准 Schema 向系统共享用户行为数据，意图框架学习规律后在系统入口推荐内容，用户点击推荐卡片后回调应用声明的落地页。

核心能力包括：
1. 意图注册：编辑 `insight_intent.json` 声明应用支持的预置垂域意图
2. 意图共享：构建 `InsightIntent` 对象并调用 `shareIntent()` 上报行为数据
3. 意图调用：实现 `InsightIntentExecutor` 或 `FormExtensionAbility` 处理卡片点击跳转
4. 数据管理：删除已共享意图或实体，获取 Service Open ID

支持两种执行模式：
- UIAbility 执行模式：适用于需要打开应用页面的场景，支持前台（foreground）/后台（background）两种执行时机
- Form 执行模式：适用于卡片展示场景，在 `FormExtensionAbility` 中解析意图参数

## 使用场景

### 触发词
- "习惯推荐接入"、"意图框架接入"
- "共享意图数据"、"意图注册"
- "shareIntent"、"InsightIntentExecutor"
- "PlayMusic 意图"、"推荐卡片跳转"
- "deleteIntent"、"getSid"

### 能做
- 注册应用支持的预置垂域意图（如 PlayMusic、PlayMusicList）
- 向系统共享用户行为数据（播放歌曲、观看视频等）
- 实现意图执行逻辑，支持 UIAbility 前台/后台与 Form 卡片两种模式
- 处理用户点击推荐卡片后的落地页跳转
- 删除已共享的意图数据或实体记录
- 获取 Service Open ID（SID）

### 绝不做
- 不支持自定义意图名称（必须使用预置垂域意图）
- 不支持超出共享次数限制（每个应用每天最多 20 次，所有应用总次数 3000 次/天）
- 不支持超出单次数据量限制（每次最多 50KB）
- 不支持调用未注册的意图
- 不处理超出 Intents Kit 范围的请求

### 补充
- 意图配置文件 `insight_intent.json` 必须放在 `src/main/resources/base/profile/` 目录
- 整个工程中只能存在一个 `insight_intent.json` 文件
- 意图名称必须遵循意图框架规范，应用内意图名称唯一
- 建议积攒一定量的数据后一次全部共享，控制共享次数

## 调用规范和规则

### 输入约束
- 意图配置文件：必须为 JSON 格式，遵循 `insight_intent.json` 结构规范
- 意图名称：必须使用预置垂域意图（如 PlayMusic、PlayMusicList 等）
- 意图版本号：必须与插件定义的版本号一致，否则无法正常调用
- 意图数据：每次共享最多 50KB 数据量
- 共享次数：每个应用每天最多 20 次，所有应用总次数 3000 次/天
- identifier：必须唯一，建议使用 UUID 或基于时间戳生成
- entityId：必须唯一，建议使用 UUID 或基于时间戳生成

### 执行约束
- 最大共享次数：20 次/天/应用，3000 次/天/所有应用
- 最大数据量：50KB/次
- 意图执行模式：前台模式（foreground）或后台模式（background）
- API 版本：起始版本 4.0.0(10)，元服务从 5.0.0(12) 开始支持
- `InsightIntentExecutor` 首批接口从 API version 11 开始支持，仅可在 Stage 模型下使用

### 内容约束
- 禁止自定义意图名称：必须使用预置垂域意图
- 禁止多次注册相同意图：应用内意图名称必须唯一
- 禁止超出共享限制：超出限制会返回错误码
- 禁止使用未注册意图：调用未注册意图返回错误码 1000101101
- 禁止在 `insight_intent.json` 中使用错误格式：必须符合 JSON 规范
- 禁止在高频场景频繁共享：建议积攒数据后批量共享

### 降级约束
- 共享次数超出限制：提示用户等待第二天或减少共享频率
- 数据量超出限制：分批共享或压缩数据
- 意图未注册：提示开发者先注册意图
- 服务异常：重试或提示用户稍后再试
- 网络失败：缓存数据稍后重试

## 调用流程和步骤

### 步骤1：意图注册

**前置校验**：
1. 确认应用支持的意图类型（如 PlayMusic）
2. 确认意图所属垂域（如 MusicDomain）
3. 确认意图版本号（如 1.0.1）
4. 确认意图执行入口文件路径

**参数准备**：
创建 `insight_intent.json` 配置文件，放置在 `src/main/resources/base/profile/` 目录：

```json
{
  "insightIntents": [
    {
      "intentName": "PlayMusic",
      "domain": "MusicDomain",
      "intentVersion": "1.0.1",
      "srcEntry": "./ets/entryability/InsightIntentExecutorImpl.ets",
      "uiAbility": {
        "ability": "EntryAbility",
        "executeMode": [
          "background",
          "foreground"
        ]
      }
    }
  ]
}
```

**配置说明**：
- `intentName`：意图名称，必须使用预置垂域意图，应用内唯一
- `domain`：意图所属垂域
- `intentVersion`：意图版本号，必须与插件定义一致
- `srcEntry`：意图调用逻辑入口文件路径
- `uiAbility.ability`：意图所在的 Ability 名称
- `uiAbility.executeMode`：UIAbility 支持前后台两种执行模式

完整配置文件示例见 [assets/insight_intent.json](assets/insight_intent.json)。

### 步骤2：端侧意图共享

**构建意图对象**：
```typescript
import { insightIntent } from '@kit.IntentsKit';
import { BusinessError } from '@kit.BasicServicesKit';

let playMusicIntent: insightIntent.InsightIntent = {
  intentName: 'PlayMusic',
  intentVersion: '1.0.1',
  identifier: '52dac3b0-6520-4974-81e5-25f0879449b5',
  intentActionInfo: {
    actionMode: 'EXECUTED',
    executedTimeSlots: {
      executedStartTime: Date.now() - 100000,
      executedEndTime: Date.now()
    },
    currentPercentage: 50
  },
  intentEntityInfo: {
    entityName: 'Music',
    entityId: 'C10194368',
    displayName: '测试歌曲1',
    artist: ['测试歌手1'],
    albumName: '测试专辑',
    duration: 244000,
    playCount: 100000,
    musicalGenre: ['流行', '华语'],
    isPublicData: false
  }
};
```

**调用 shareIntent 接口**（支持 Promise 与 Callback 两种方式）：
```typescript
// Promise 方式
insightIntent.shareIntent(this.getUIContext().getHostContext(), [playMusicIntent])
  .then(() => {
    console.info('shareIntent succeed');
  })
  .catch((err: BusinessError) => {
    console.error(`shareIntent failed, Code: ${err?.code}, message: ${err?.message}`);
  });

// Callback 方式
insightIntent.shareIntent(context, [playMusicIntent], (error) => {
  if (error?.code) {
    console.error(`shareIntent failed, error.code: ${error?.code}, error.message: ${error?.message}`);
    return;
  }
  console.info('shareIntent succeed');
});
```

**字段说明**：
- `intentActionInfo.actionMode`：执行模式，如 `EXECUTED`（已执行）
- `intentActionInfo.executedTimeSlots`：执行时间区间
- `intentActionInfo.currentPercentage`：当前进度百分比
- `intentEntityInfo`：实体信息，字段因意图名称而异，参考各垂域意图 Schema

### 步骤3：端侧意图调用（UIAbility 模式）

当意图执行依赖 UIAbility 组件时，开发者需继承 `InsightIntentExecutor` 并重写对应方法。前台模式重写 `onExecuteInUIAbilityForegroundMode`，后台模式重写 `onExecuteInUIAbilityBackgroundMode`。

```typescript
import { insightIntent, InsightIntentExecutor } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

export default class InsightIntentExecutorImpl extends InsightIntentExecutor {
  private static readonly PLAY_MUSIC = 'PlayMusic';

  onExecuteInUIAbilityForegroundMode(name: string, param: Record<string, Object>,
    pageLoader: window.WindowStage): Promise<insightIntent.ExecuteResult> {
    switch (name) {
      case InsightIntentExecutorImpl.PLAY_MUSIC:
        return this.playMusic(param, pageLoader);
      default:
        break;
    }
    const data: insightIntent.ExecuteResult = {
      code: -1,
      result: { message: 'unknown intent' }
    };
    return Promise.resolve(data);
  }

  private playMusic(param: Record<string, Object>, pageLoader: window.WindowStage):
    Promise<insightIntent.ExecuteResult> {
    return new Promise((resolve, reject) => {
      let localStorage: LocalStorage = new LocalStorage(param);
      pageLoader.loadContent('pages/MusicPlay', localStorage)
        .then(() => {
          const items: Array<PlayMusicEntity> =
            (param.items instanceof Array) ? param.items : [];
          const entityId: string = items[0]?.entityId;
          console.info(`Intent param, entityId: ${entityId}`);
          const data: insightIntent.ExecuteResult = {
            code: 0,
            result: { message: 'Intent execute succeed' }
          };
          resolve(data);
        })
        .catch((err: BusinessError) => {
          console.error(`Intent execute failed, Code: ${err?.code}, message: ${err?.message}`);
          const data: insightIntent.ExecuteResult = {
            code: -1,
            result: { message: 'Intent execute failed' }
          };
          reject(data);
        });
    });
  }
}

interface PlayMusicEntity {
  entityId: string;
  displayName?: string;
  artist?: string[];
}
```

**生命周期触发顺序**：
- 冷启动：`onCreate` -> `onWindowStageCreate` -> `onExecuteInUIAbilityForegroundMode` -> `onForeground`
- 热启动（后台）：`onNewWant` -> `onExecuteInUIAbilityForegroundMode` -> `onForeground`
- 热启动（前台）：`onExecuteInUIAbilityForegroundMode`

完整 UIAbility 模式示例见 [assets/habit-rec-uiability-example.ets](assets/habit-rec-uiability-example.ets)。

### 步骤4：端侧意图调用（Form 模式）

当意图执行依赖 FormExtensionAbility 时，在 `onAddForm` 中从 want 获取意图名与执行参数，用于卡片内容展示。预定义 keyName：
- `ohos.insightIntent.executeParam.name`：意图名
- `ohos.insightIntent.executeParam.param`：意图执行参数

```typescript
import { Want } from '@kit.AbilityKit';
import { formBindingData, FormExtensionAbility } from '@kit.FormKit';

export default class LoadCardFormAbility extends FormExtensionAbility {
  private static readonly NAME = 'ohos.insightIntent.executeParam.name';
  private static readonly PARAM = 'ohos.insightIntent.executeParam.param';
  private static readonly PLAY_MUSIC = 'PlayMusic';

  onAddForm(want: Want): formBindingData.FormBindingData {
    let formData: Record<string, string | number | string[]> = {};

    if (want?.parameters?.[LoadCardFormAbility.NAME] != undefined) {
      const intentName = want.parameters[LoadCardFormAbility.NAME] as string;
      console.info(`intentName is ${intentName}`);
      if (intentName === LoadCardFormAbility.PLAY_MUSIC) {
        formData.intentName = intentName;
      }
    }

    if (want?.parameters?.[LoadCardFormAbility.PARAM] != undefined) {
      const executeParameter = want.parameters[LoadCardFormAbility.PARAM];
      console.info(`executeParameter is ${JSON.stringify(executeParameter)}`);
      if (executeParameter && typeof executeParameter === 'object') {
        const param = executeParameter as Record<string, Object>;
        const items = param.items;
        if (items && Array.isArray(items) && items.length > 0) {
          const firstItem = items[0] as PlayMusicEntity;
          formData.entityId = firstItem.entityId;
          formData.displayName = firstItem.displayName || '未知歌曲';
          formData.artist = firstItem.artist ? firstItem.artist.join(',') : '未知歌手';
        }
      }
    }

    return formBindingData.createFormBindingData(formData);
  }
}

interface PlayMusicEntity {
  entityId: string;
  displayName?: string;
  artist?: string[];
}
```

完整 Form 模式示例见 [assets/habit-rec-form-example.ets](assets/habit-rec-form-example.ets)。

### 步骤5：删除意图与实体

**删除意图记录**（按 identifier 删除或删除整个意图）：
```typescript
// 按 identifier 删除指定记录（Promise 方式）
insightIntent.deleteIntent(context, 'PlayMusic',
  ['52dac3b0-6520-4974-81e5-25f0879449b5'])
  .then(() => {
    console.info('deleteIntent succeed');
  })
  .catch((err: BusinessError) => {
    console.error(`deleteIntent failed, Code: ${err?.code}, message: ${err?.message}`);
  });

// 删除整个意图的所有记录（Callback 方式）
insightIntent.deleteIntent(context, 'PlayMusic', (error) => {
  if (error?.code) {
    console.error(`deleteIntent failed, Code: ${error?.code}`);
    return;
  }
  console.info('deleteIntent succeed');
});
```

**删除实体记录**：
```typescript
insightIntent.deleteEntity(context, 'PlayMusic',
  ['a5c9e9e3-3d0a-4e6a-9f3d-6b7c6b8d6b9f'])
  .then(() => {
    console.info('deleteEntity succeed');
  })
  .catch((err: BusinessError) => {
    console.error(`deleteEntity failed, Code: ${err?.code}`);
  });
```

### 步骤6：获取 Service Open ID

`getSid` 用于获取 Service Open ID，起始版本 5.0.0(12)。`renew` 为 false 时优先取本地存储的 SID，为 true 时从云端获取新的 SID。

```typescript
import { insightIntent } from '@kit.IntentsKit';
import common from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

let context = AppStorage.get<common.UIAbilityContext>("Context") as common.UIAbilityContext;
insightIntent.getSid(context, false)
  .then((sid: string) => {
    console.info(`getSid succeed, SID: ${sid}`);
  })
  .catch((err: BusinessError) => {
    console.error(`getSid failed, Code: ${err?.code}, message: ${err?.message}`);
  });
```

## 错误处理与降级

### 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数校验失败 | 检查参数类型和格式是否正确 |
| 1000101101 | 应用未注册该意图 | 先在 insight_intent.json 中注册意图 |
| 1000101102 | HUAWEI Assistant 已停止服务 | 确认服务可用性 |
| 1000101104 | 共享次数超出限制 | 等待第二天或减少共享次数 |
| 1000101105 | 单次共享数据量超出限制 | 分批共享或压缩数据 |
| 1000101106 | 超出所有应用共享总次数限制 | 等待第二天 |
| 1000101107 | SID 续签请求过于频繁 | 降低 renew 请求频率 |
| 1000101201 | 服务异常 | 重试或联系技术支持 |

### 错误处理代码

```typescript
import { insightIntent } from '@kit.IntentsKit';
import { BusinessError } from '@kit.BasicServicesKit';

try {
  insightIntent.shareIntent(context, [playMusicIntent])
    .then(() => {
      console.info('shareIntent succeed');
    })
    .catch((err: BusinessError) => {
      switch (err?.code) {
        case 401:
          console.error('参数校验失败');
          break;
        case 1000101101:
          console.error('应用未注册该意图');
          break;
        case 1000101104:
          console.error('共享次数超出限制（每个应用每天最多 20 次）');
          break;
        case 1000101105:
          console.error('单次共享数据量超出限制（每次最多 50KB）');
          break;
        case 1000101106:
          console.error('超出所有应用共享总次数限制（每天 3000 次）');
          break;
        case 1000101201:
          console.error('服务异常');
          break;
        default:
          console.error(`未知错误: ${err?.message}`);
      }
    });
} catch (error) {
  console.error(`异常: ${error?.message}`);
}
```

### 降级处理代码

```typescript
async function shareIntentWithFallback(context: common.BaseContext,
  intents: insightIntent.InsightIntent[]): Promise<void> {
  try {
    await insightIntent.shareIntent(context, intents);
    console.info('shareIntent succeed');
  } catch (err) {
    const error = err as BusinessError;
    if (error?.code === 1000101104) {
      console.warn('共享次数超出限制，建议等待或减少共享频率');
      return;
    }
    if (error?.code === 1000101105) {
      console.warn('数据量超出限制，尝试分批共享');
      const chunks = splitIntents(intents, 25);
      for (const chunk of chunks) {
        await insightIntent.shareIntent(context, chunk);
      }
      return;
    }
    if (error?.code === 1000101101) {
      console.warn('意图未注册，请先注册意图');
      return;
    }
    console.error('共享失败，稍后重试');
  }
}

function splitIntents(intents: insightIntent.InsightIntent[],
  maxSizeKB: number): insightIntent.InsightIntent[][] {
  const chunks: insightIntent.InsightIntent[][] = [];
  let currentChunk: insightIntent.InsightIntent[] = [];
  let currentSize = 0;

  for (const intent of intents) {
    const intentSize = JSON.stringify(intent).length;
    if (currentSize + intentSize > maxSizeKB * 1024) {
      chunks.push(currentChunk);
      currentChunk = [];
      currentSize = 0;
    }
    currentChunk.push(intent);
    currentSize += intentSize;
  }

  if (currentChunk.length > 0) {
    chunks.push(currentChunk);
  }

  return chunks;
}
```

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.IntentsKit": "4.0.0(10)+",
    "@kit.AbilityKit": "4.0.0(10)+",
    "@kit.FormKit": "4.0.0(10)+",
    "@kit.BasicServicesKit": "4.0.0(10)+"
  }
}
```

### 环境要求
- HarmonyOS API 版本：4.0.0(10) 及以上
- 元服务支持：5.0.0(12) 及以上
- 开发环境：DevEco Studio 4.0 及以上
- 运行环境：HarmonyOS 4.0 及以上设备
- `InsightIntentExecutor` 仅可在 Stage 模型下使用

### 常见编译问题

**问题1：导入模块失败**（`Cannot find module '@kit.IntentsKit'`）
解决方法：确认 HarmonyOS SDK 版本不低于 4.0.0(10)，在 DevEco Studio 中检查 SDK 配置，确认项目 API 版本配置正确。

**问题2：insight_intent.json 配置错误**（`Invalid insight_intent.json format`）
解决方法：检查 JSON 格式，确认 intentName、domain、intentVersion 等字段完整，确认文件路径 `src/main/resources/base/profile/insight_intent.json`，确认整个工程只存在一个该文件。

**问题3：InsightIntentExecutor 继承错误**（`incorrectly extends base class`）
解决方法：确认导入 `import { InsightIntentExecutor } from '@kit.AbilityKit'`，确认方法签名与基类一致，检查返回类型为 `insightIntent.ExecuteResult` 或 `Promise<insightIntent.ExecuteResult>`，确认使用 Stage 模型。

## 常见问题与解决方法

### Q1：共享意图时提示"应用未注册该意图"（错误码 1000101101）
原因：未在 insight_intent.json 中注册该意图，或注册的意图名称不匹配。
解决方法：检查文件是否存在且路径正确（`src/main/resources/base/profile/insight_intent.json`），确认意图名称与共享时使用的 intentName 一致，检查 JSON 格式是否正确。

### Q2：共享次数超出限制（错误码 1000101104）
原因：每个应用每天最多共享 20 次。
解决方法：减少共享频率积攒数据后批量共享，等待第二天继续共享，检查是否有重复共享的数据。

### Q3：数据量超出限制（错误码 1000101105）
原因：每次共享数据量最多 50KB。
解决方法：分批共享数据，压缩数据字段移除不必要信息，使用 splitIntents 函数分批处理。

### Q4：意图调用时页面未跳转
原因：InsightIntentExecutor 实现错误，或页面路径不正确。
解决方法：检查 onExecuteInUIAbilityForegroundMode 方法实现，确认 pageLoader.loadContent 页面路径正确，检查 param 参数传递。

### Q5：Form 模式下卡片未显示意图数据
原因：FormExtensionAbility 未正确解析意图参数。
解决方法：确认 onAddForm 获取意图参数，检查 want.parameters 预定义 keyName，确认 formData 封装正确。

### Q6：如何获取 Service Open ID
使用 insightIntent.getSid 接口获取（起始版本 5.0.0(12)）。renew 为 false 优先取本地 SID，为 true 从云端获取新 SID。避免频繁调用 renew=true，否则返回错误码 1000101107。

## API 参考

| API | 说明 | 起始版本 |
|-----|------|---------|
| insightIntent.shareIntent | 共享已执行或预期的 InsightIntent | 4.0.0(10) |
| insightIntent.deleteIntent | 删除意图记录 | 4.0.0(10) |
| insightIntent.deleteEntity | 按实体 ID 删除意图实体 | 4.0.0(10) |
| insightIntent.getSid | 获取 Service Open ID | 5.0.0(12) |
| InsightIntentExecutor.onExecuteInUIAbilityForegroundMode | UIAbility 前台意图执行 | API 11 |
| InsightIntentExecutor.onExecuteInUIAbilityBackgroundMode | UIAbility 后台意图执行 | API 11 |
| InsightIntentExecutor.onExecuteInUIExtensionAbility | UIExtensionAbility 意图执行 | API 11+ |
| InsightIntentExecutor.onExecuteInServiceExtensionAbility | ServiceExtensionAbility 意图执行 | API 11+ |

详细 API 文档见：
- [接入方案开发指南](references/api-guide.md)
- [insightIntent API 参考](references/api-reference-insightintent.md)
- [InsightIntentExecutor API 参考](references/api-reference-insightintentexecutor.md)

## 完整示例代码

- [ArkTS 完整示例 - UIAbility 模式](assets/habit-rec-uiability-example.ets)：包含意图共享、删除、获取 SID 以及 UIAbility 意图执行
- [ArkTS 完整示例 - Form 模式](assets/habit-rec-form-example.ets)：包含 FormExtensionAbility 卡片意图调用
- [意图配置文件示例](assets/insight_intent.json)：包含 PlayMusic 与 PlayMusicList 两个意图注册

## 参考文档

- [接入方案开发指南](references/intents-habit-rec-access-programme.md)
- [insightIntent API 参考](references/intents-arkts-api-insightintent.md)

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "intentRegistered": "PlayMusic",
  "intentShared": true,
  "shareCount": 1,
  "dataSize": "2KB",
  "executeMode": "foreground",
  "apiUsed": ["insightIntent.shareIntent", "InsightIntentExecutor.onExecuteInUIAbilityForegroundMode"],
  "version": "4.0.0(10)"
}
```
