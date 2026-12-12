---
name: hmos-vision-kit-vision-cardrecognition
description: 卡证识别+支持身份证/银行卡/护照/驾驶证/行驶证/港澳台通行证+仅限中国大陆地区+适用于信息填充、身份认证场景
---

# 卡证识别技能

## 功能描述

卡证识别控件提供身份证、行驶证、驾驶证、护照、银行卡、港澳居民来往内地通行证、台湾居民来往大陆通行证的结构化识别服务，支持自动分类功能，系统可自动判断所属卡证类型并返回结构化信息和卡证图片信息。对于需要填充卡证信息的场景，可使用卡证识别控件读取OCR信息，将结果信息返回后进行填充。支持单独识别正面、反面，或同时进行双面识别。

**支持识别的卡证类型**：
- 身份证（正面、反面、双面）
- 银行卡（单面）
- 护照（单面）
- 驾驶证（正面、反面、双面）
- 行驶证（正面、反面、双面）
- 港澳居民来往内地通行证（双面）
- 台湾居民来往大陆通行证（双面）

## 使用场景

### 触发词
- "识别身份证"
- "识别银行卡"
- "识别护照"
- "识别驾驶证"
- "识别行驶证"
- "卡证识别"
- "证件OCR识别"
- "身份证信息填充"
- "银行卡号识别"

### 能做
- 识别中国大陆地区的二代身份证（正面、反面或双面）
- 识别银行卡信息
- 识别护照信息
- 识别驾驶证信息（正面、反面或双面）
- 识别行驶证信息（正面、反面或双面）
- 识别港澳居民来往内地通行证（双面）
- 识别台湾居民来往大陆通行证（双面）
- 自动判断卡证类型（自动分类），对应 `CardType.CARD_AUTO`
- 支持从图库选图或拍照识别（`isPhotoSelectionSupported`，走系统 PhotoViewPicker，无需存储权限）
- 返回结构化识别结果和卡证图片
- 支持手动拍摄和自动拍摄模式

### 绝不做
- 不识别中国大陆地区以外的卡证（香港、澳门、台湾地区卡证除外）
- 不识别民汉双语身份证
- 不识别有遮挡、反光、摩尔纹、卡套的卡证
- 不识别变形、拍摄角度大于30度的卡证
- 不执行除卡证识别外的其他OCR任务
- 不处理非简体中文和英文的卡证

### 补充
- 仅支持正向拍摄角度小于30度的卡证
- 卡证需要保持与真实证件一致的长宽比，无变形
- 卡证图像必须清晰、完整，无摩尔纹、无遮挡、无反光、无卡套
- 控件被拉起或退出时会触发接入页面的生命周期变化（onPageHide/onPageShow）
- callback参数从API版本5.1.1(19)开始废弃，建议使用onResult替代

## 调用规范和规则

### 输入约束
- 卡证类型：必须是CardType枚举值之一
- 卡证页面：CardSide枚举值（FRONT、BACK、DEFAULT）
- 拍摄模式：AUTO（自动）或MANUAL（手动）
- 图库选图：可选，通过isPhotoSelectionSupported参数控制
- 卡证边距：范围[10, 10000]像素，默认10像素
- 银行卡确认弹框：可选，通过isBankNumberDialogShown参数控制
- 身份证人像照片：可选，通过isPhotoNeeded参数控制
- 身份证质量检测：可选，通过isQualityDetectionNeeded参数控制

### 执行约束
- 最大识别耗时：取决于设备性能和网络状况
- API调用模式：同步UI组件调用（控件内部加载UIExtensionAbility拉起相机/选图UI）
- 权限要求：仅需 `ohos.permission.CAMERA`；图库选图走系统 PhotoViewPicker，无需额外存储权限
- 环境要求：HarmonyOS 5.0.0(12) 及以上；港澳/台湾通行证（CARD_MAINLAND_TRAVEL_PERMIT_HK_MO / _TW）需 6.1.1(24) 及以上，且为 `@stagemodelonly`
- 语言支持：简体中文、英文

### 内容约束
- 禁止识别非中国大陆地区卡证
- 禁止识别民汉双语身份证
- 禁止处理模糊不清、遮挡严重的卡证
- 禁止在卡证被其他组件或窗口遮挡时进行识别

### 降级约束
- 识别失败：返回错误码，提示用户重新拍摄
- 未识别：返回1008701001错误码，提示用户检查卡证类型
- 部分识别失败：返回1008701003错误码，提示用户检查卡证完整性
- 网络异常：提示用户检查网络连接
- 权限不足：引导用户授予相机和存储权限

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查设备HarmonyOS版本是否>=5.0.0(12)
2. 检查是否已授予相机权限和存储权限
3. 确认需要识别的卡证类型（身份证、银行卡、护照等）
4. 确认识别页面（正面、反面或双面）

**参数准备**：
```typescript
import { CardRecognition, CardRecognitionResult, CardType, CardSide, 
         CardRecognitionConfig, ShootingMode, CardContentConfig, 
         BankCardConfig } from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'CardRecognition';

// 配置卡证识别参数
const cardRecognitionConfig: CardRecognitionConfig = {
  defaultShootingMode: ShootingMode.MANUAL,
  isPhotoSelectionSupported: true,
  setCardMargins: 10,
  cardContentConfig: {
    bankCard: {
      isBankNumberDialogShown: true
    }
  }
};
```

### 步骤2：调用卡证识别控件

> **关键约束**：`CardRecognition` 控件内部会拉起 UIExtensionAbility，必须承载在 `Navigation` 的 `NavDestination` 目标页中，**不能直接作为 `@Entry` 入口页的根组件**。正确做法是“入口页 + 识别页”两页结构：入口页用 `Navigation` + `navDestination(this.PageMap)` 注册路由，识别页用 `NavDestination` 承载 `CardRecognition`。下列单页 `@Entry struct { Column { CardRecognition(...) } }` 的写法无法正常工作。

**卡证类型配置表**（`supportType` / `cardSide` / `cardContentConfig`）：

| 卡证 | supportType | cardSide | cardContentConfig | 返回字段 |
|------|-------------|----------|-------------------|---------|
| 身份证 | CARD_ID | DEFAULT（双面） | `{ idCard: { isPhotoNeeded: true, isQualityDetectionNeeded: true } }` | cardInfo.front / cardInfo.back |
| 银行卡 | CARD_BANK | FRONT（单面） | `{ bankCard: { isBankNumberDialogShown: true } }` | cardInfo.main |
| 护照 | CARD_PASSPORT | FRONT（单面） | 无 | cardInfo.main |
| 驾驶证 | CARD_DRIVER_LICENSE | DEFAULT（双面） | 无 | cardInfo.front / cardInfo.back |
| 行驶证 | CARD_VEHICLE_LICENSE | DEFAULT（双面） | 无 | cardInfo.front / cardInfo.back |
| 港澳通行证 | CARD_MAINLAND_TRAVEL_PERMIT_HK_MO | DEFAULT（双面） | 无（需 6.1.1(24)） | cardInfo.front / cardInfo.back |
| 台湾通行证 | CARD_MAINLAND_TRAVEL_PERMIT_TW | DEFAULT（双面） | 无（需 6.1.1(24)） | cardInfo.front / cardInfo.back |
| 自动分类 | CARD_AUTO | DEFAULT | 无 | 按实际识别类型返回 front/back 或 main |

**入口页 Index.ets**（注册路由 + 卡证类型选择）：
```typescript
import { hilog } from '@kit.PerformanceAnalysisKit';
import { CardDemoPage } from './CardDemoPage';

const TAG: string = 'CardRecognitionIndex';
const DOMAIN: number = 0x0001;

@Entry
@Component
struct Index {
  @Provide('pathStack') pathStack: NavPathStack = new NavPathStack();

  @Builder
  PageMap(name: string) {
    if (name === 'cardRecognition') {
      CardDemoPage()
    }
  }

  build() {
    Navigation(this.pathStack) {
      Button('身份证识别', { stateEffect: true, type: ButtonType.Capsule })
        .width('50%').height(40)
        .onClick(() => {
          AppStorage.setOrCreate<number>('selectedCardIndex', 0);
          this.pathStack.pushPath({ name: 'cardRecognition' });
        })
    }
    .title('卡证识别控件 demo')
    .mode(NavigationMode.Stack)
    .navDestination(this.PageMap)
  }
}
```

**识别页 CardDemoPage.ets**（NavDestination 承载 CardRecognition）：
```typescript
import { CardRecognition, CardRecognitionResult, CardType, CardSide,
         ShootingMode } from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'CardDemoPage';
const DOMAIN: number = 0x0001;

@Component
export struct CardDemoPage {
  @Consume('pathStack') pathStack: NavPathStack;
  @StorageLink('selectedCardIndex') selectedCardIndex: number = 0;
  @State cardDataSource: Record<string, string>[] = [];

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Top }) {
        CardRecognition({
          supportType: CardType.CARD_ID,
          cardSide: CardSide.DEFAULT,
          cardRecognitionConfig: {
            defaultShootingMode: ShootingMode.MANUAL,
            isPhotoSelectionSupported: true,
            cardContentConfig: {
              idCard: { isPhotoNeeded: true, isQualityDetectionNeeded: true }
            }
          },
          onResult: ((params: CardRecognitionResult) => {
            hilog.info(DOMAIN, TAG, `code: ${params.code}, cardType: ${params.cardType}`);
            if (params.code === 200) {
              // cardInfo 类型为 Record<string, Record<string, string>>
              // front/back（双面卡证）、main（单面卡证）均为 Record<string, string>
              const front: Record<string, string> | undefined = params.cardInfo?.['front'];
              const back: Record<string, string> | undefined = params.cardInfo?.['back'];
              const main: Record<string, string> | undefined = params.cardInfo?.['main'];
              if (front !== undefined) { this.cardDataSource.push(front); }
              if (back !== undefined) { this.cardDataSource.push(back); }
              if (main !== undefined) { this.cardDataSource.push(main); }
            } else {
              this.handleErrorCode(params.code);
            }
          })
        })
      }.width('100%').height('100%')
    }
    .width('100%').height('100%')
    .hideTitleBar(true)
  }

  private handleErrorCode(code: number): void {
    let msg: string;
    switch (code) {
      case 1008701001: msg = '未识别到卡证'; break;
      case 1008701002: msg = '识别失败'; break;
      case 1008701003: msg = '部分识别失败'; break;
      case 1008701004: msg = '未完成识别'; break;
      default: msg = `未知错误: ${code}`;
    }
    hilog.error(DOMAIN, TAG, msg);
    this.pathStack.pop();
  }
}
```

### 步骤3：错误处理

```typescript
private handleErrorCode(code: number): void {
  let msg: string;
  switch (code) {
    case 1008701001: msg = '未识别到卡证，请确保卡证在拍摄框内且清晰可见'; break;
    case 1008701002: msg = '识别失败，请检查卡证是否损坏或模糊'; break;
    case 1008701003: msg = '部分识别失败，请确保卡证完整无遮挡'; break;
    case 1008701004: msg = '未完成识别，请保持稳定拍摄'; break;
    default: msg = `未知错误: ${code}`;
  }
  hilog.error(0x0001, TAG, msg);
  // 注意：AlertDialog.show 已废弃，使用 UIContext.showAlertDialog 替代
  this.getUIContext().showAlertDialog({
    title: '识别失败',
    message: msg,
    confirm: {
      value: '确定',
      action: () => { this.pathStack.pop(); }
    }
  });
}
```

> **废弃提示**：`AlertDialog.show(...)` 自高版本起标记为 deprecated（编译告警 `arkts: 'show' has been deprecated`）。替换为 `this.getUIContext().showAlertDialog(options)`，参数结构（`title` / `message` / `confirm`）与旧 API 一致。

### 步骤4：降级处理

```typescript
// 需引入：import { BusinessError } from '@kit.BasicServicesKit';
private fallbackToManualInput(): void {
  try {
    hilog.warn(0x0001, TAG, 'OCR识别失败，切换到手动输入模式');
    this.getUIContext().showAlertDialog({
      title: '识别失败',
      message: '自动识别失败，是否切换到手动输入？',
      primaryButton: {
        value: '手动输入',
        action: () => { this.navigateToManualInputPage(); }
      },
      secondaryButton: {
        value: '重新识别',
        action: () => { this.restartRecognition(); }
      }
    });
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0001, TAG, `降级处理失败: ${err.message}`);
  }
}

private navigateToManualInputPage(): void {
  // 导航到手动输入页面
}

private restartRecognition(): void {
  // 重新启动识别
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 200 | 识别成功 | 无需处理，正常使用识别结果 |
| 1008701001 | 未识别到卡证 | 确保卡证在拍摄框内、清晰可见、光线充足 |
| 1008701002 | 识别失败 | 检查卡证是否损坏、模糊或有遮挡，重新拍摄 |
| 1008701003 | 部分识别失败 | 确保卡证完整无遮挡，检查拍摄角度和光线 |
| 1008701004 | 未完成识别 | 保持稳定拍摄，避免手抖或移动过快 |

**错误处理最佳实践**：
1. 所有错误码都应该在onResult回调中处理
2. 对于1008701001和1008701002，建议引导用户重新拍摄
3. 对于1008701003，提示用户检查卡证完整性
4. 对于1008701004，提示用户保持稳定拍摄
5. 建议提供降级方案，如手动输入选项

## 编译和修复问题

### 依赖声明
> `@kit.VisionKit`、`@kit.PerformanceAnalysisKit`、`@kit.BasicServicesKit` 均由 HarmonyOS SDK 提供，通过 `import { ... } from '@kit.xxx'` 直接引用，**无需在 `oh-package.json5` 的 `dependencies` 中声明**，也无需 `ohpm install`。

`oh-package.json5`（entry 模块）保持默认即可：
```json5
{
  "name": "entry",
  "version": "1.0.0",
  "dependencies": {}
}
```
仅需 `import` 语句：
```typescript
import { CardRecognition, CardRecognitionResult, CardType, CardSide,
         CardRecognitionConfig, ShootingMode, CardContentConfig,
         BankCardConfig, IdCardConfig } from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

### 环境要求
- HarmonyOS SDK: 5.0.0(12) 及以上；港澳/台湾通行证识别需 6.1.1(24) 及以上
- DevEco Studio: 6.1.1 及以上
- Node.js: 18.x 及以上（随 DevEco Studio 附带）

### module.json5权限配置
> 仅需相机权限。图库选图由 `CardRecognition` 内部走系统 PhotoViewPicker，不需要存储权限；`ohos.permission.READ_MEDIA` 已废弃，不要声明。

```json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.CAMERA",
        "reason": "$string:camera_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```
对应 `entry/src/main/resources/base/element/string.json` 需补充 `camera_reason`：
```json
{ "name": "camera_reason", "value": "用于拍摄并识别身份证、银行卡、护照、驾驶证、行驶证、港澳台通行证等卡证信息" }
```

### 构建命令
构建产物（未签名 HAP）：`entry/build/default/outputs/default/entry-default-unsigned.hap`。

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.VisionKit' or its corresponding type declarations.
```
**解决方法**：
- 确认HarmonyOS SDK版本>=5.0.0(12)
- 在DevEco Studio中检查SDK配置
- 执行`ohpm install`安装依赖

**问题2：权限未授予**
```
Error: Permission denied: ohos.permission.CAMERA
```
**解决方法**：
- 在module.json5中添加相机权限声明
- 在运行时动态申请权限
- 引导用户在设置中手动授予权限

**问题3：组件生命周期问题**
```
Warning: Component lifecycle triggered unexpectedly
```
**解决方法**：
- CardRecognition控件会触发页面的onPageHide/onPageShow
- 在这些生命周期函数中添加适当的逻辑处理
- 避免在onPageHide中执行耗时操作

**问题4：CardRecognition 直接放在入口页不生效**
```
控件被拉起后立刻退出或白屏，相机UI未正常显示
```
**解决方法**：
- `CardRecognition` 内部会加载 UIExtensionAbility，必须承载在 `NavDestination` 目标页中
- 采用“入口页 + 识别页”两页结构：入口页 `Navigation(this.pathStack).navDestination(this.PageMap)`，识别页 `NavDestination() { Stack() { CardRecognition(...) } }`
- 不要写成 `@Entry struct { build() { Column() { CardRecognition(...) } } }` 单页结构

**问题5：@Builder 方法体内不能声明局部变量**（编译报错）
```
error: A local variable declaration is not allowed directly inside a '@Builder' body;
       compute the value in a regular method or getter ... (builder-body-ui-only)
```
**解决方法**：
- `@Builder` 方法体内只能写 UI 组件语法，不能写 `const` / `let` 局部变量声明
- 把取值逻辑下沉到普通方法（如 `private getImageUri(cardData): string { return cardData['cardImageUri'] ?? ''; }`），在 Builder 内用 `this.getImageUri(cardData)` 引用

**问题6：AlertDialog.show 已废弃**（编译告警）
```
WARN: ArkTS:WARN ... 'show' has been deprecated.
```
**解决方法**：
- 替换为 `this.getUIContext().showAlertDialog(options)`，参数结构（`title` / `message` / `confirm` / `primaryButton` / `secondaryButton`）与旧 API 一致

**问题7：Record 字段的点访问在严格 ArkTS 下报错**
```
error: Property 'front' does not exist on type 'Record<string, Record<string, string>>'
```
**解决方法**：
- `cardInfo` 类型为 `Record<string, Record<string, string>>`，访问 `front` / `back` / `main` 用括号写法 `params.cardInfo?.['front']`，不要用点写法 `params.cardInfo?.front`
- 内层字段（如 `cardImageUri`）同样用括号 `cardData['cardImageUri']`

## 常见问题与解决方法

### Q1：识别结果返回undefined
**原因**：识别失败或未完成，返回的错误码不是200
**解决方法**：
- 检查onResult回调中的params.code值
- 仅在code为200时处理cardInfo
- 添加错误处理逻辑

### Q2：身份证双面识别只返回一面信息
**原因**：cardSide参数设置为FRONT或BACK，而不是DEFAULT
**解决方法**：
- 双面识别时将cardSide设置为CardSide.DEFAULT
- 检查cardInfo.front和cardInfo.back两个字段
- 对于身份证，DEFAULT表示人像面，可以同时识别双面

### Q3：银行卡识别不显示确认弹框
**原因**：isBankNumberDialogShown参数未设置或设置为false
**解决方法**：
```typescript
cardRecognitionConfig: {
  cardContentConfig: {
    bankCard: {
      isBankNumberDialogShown: true
    }
  }
}
```

### Q4：识别速度慢或超时
**原因**：网络状况差或设备性能不足
**解决方法**：
- 提示用户检查网络连接
- 建议在网络良好的环境下使用
- 使用AUTO拍摄模式提高识别效率

### Q5：身份证识别不返回人像照片
**原因**：isPhotoNeeded参数未设置或设置为false
**解决方法**：
```typescript
cardRecognitionConfig: {
  cardContentConfig: {
    idCard: {
      isPhotoNeeded: true
    }
  }
}
```
然后在cardInfo.front.photoUri中获取人像照片URI

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "cardType": "CARD_ID",
  "cardInfo": {
    "front": {
      "name": "张三",
      "sex": "男",
      "nationality": "汉",
      "birth": "1990年01月01日",
      "address": "北京市朝阳区某某街道",
      "idNumber": "110105199001011234",
      "cardImageUri": "file://...",
      "originalImageUri": "file://...",
      "photoUri": "file://...",
      "completenessProbability": "0.95",
      "clarityProbability": "0.98"
    },
    "back": {
      "authority": "某某公安局",
      "validPeriod": "2020.01.01-2040.01.01",
      "cardImageUri": "file://...",
      "originalImageUri": "file://..."
    }
  },
  "code": 200,
  "apiUsed": [
    "CardRecognition",
    "CardRecognitionResult",
    "CardType",
    "CardSide",
    "CardRecognitionConfig",
    "ShootingMode"
  ]
}
```

## 参考文档

- [卡证识别开发指南](references/vision-cardrecognition.md)
- [CardRecognition API参考](references/vision-card-recognition.md)

## 完整示例代码

> 注意：`assets/*.ets` 为单卡证类型的独立示例片段，演示 API 配置。可编译运行的完整工程见下：

- [身份证识别完整示例](assets/id_card_recognition.ets)
- [银行卡识别完整示例](assets/bank_card_recognition.ets)
- [护照识别完整示例](assets/passport_recognition.ets)
- [驾驶证识别完整示例](assets/driver_license_recognition.ets)
- [行驶证识别完整示例](assets/vehicle_license_recognition.ets)
- [港澳通行证识别完整示例](assets/hk_mo_permit_recognition.ets)
- [台湾通行证识别完整示例](assets/tw_permit_recognition.ets)
