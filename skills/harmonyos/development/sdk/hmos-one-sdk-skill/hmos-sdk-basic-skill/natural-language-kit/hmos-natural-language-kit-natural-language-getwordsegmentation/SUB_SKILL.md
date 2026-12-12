---
name: hmos-natural-language-kit-natural-language-getwordsegmentation
description: 对文本进行分词处理，支持中文/英文/繁体中文，最大支持1000字符，适用于搜索引擎关键词提取、文本分析场景
---

# 分词技能

## 功能描述

分词功能用于将输入的普通文本（中文、英文、数字）分割成单词或词组，并为每个词标注词性。分词结果是后续文本处理（如词向量转换、关键词提取）的基础。

**核心能力**：
- 支持简体中文、繁体中文、英文文本分词
- 自动识别词性并标注（名词、动词、形容词等）
- 返回分词结果数组，包含词语和词性标签
- 异步处理，使用Promise回调

**技术特点**：
- API版本：5.0.0(12)起支持
- 系统能力：SystemCapability.AI.NaturalLanguage.TextProcessing
- 异步调用模式：Promise
- 不支持模拟器运行

## 使用场景

### 触发词
- "分词"
- "文本分词"
- "中文分词"
- "词性标注"
- "文本切词"
- "Natural Language Kit"

### 能做
- 对中文文本进行智能分词
- 对英文文本进行分词和词性标注
- 对繁体中文文本进行分词
- 返回分词结果及词性标签
- 为搜索引擎提供关键词提取
- 为文本分析提供基础数据

### 绝不做
- 不处理超过1000字符的长文本
- 不支持非中英文文本（如日文、韩文、阿拉伯文等）
- 不在模拟器上运行
- 不提供文本翻译功能
- 不提供情感分析功能
- 不提供实体识别功能（该功能由getEntity API提供）

### 补充
- 文本长度限制：1000字符（建议在调用前进行长度校验）
- 支持语言：简体中文、英文、繁体中文
- 不支持模拟器调试，必须在真机上测试
- 分词结果的词性标签参考[wordTag词性表](references/natural-language-word-tag-api.md)

## 调用规范和规则

### 输入约束
- 文本语言：仅支持简体中文、英文、繁体中文
- 文本长度：不超过1000字符
- 文本内容：不能为空字符串
- 文本格式：普通文本字符串，不支持富文本格式

### 执行约束
- 最大耗时：异步调用，建议设置3-5秒超时
- API调用频次：无明确限制，建议合理控制调用频率
- 运行环境：必须在真机设备上运行，不支持模拟器

### 内容约束
- 禁止使用分词结果进行违法用途
- 禁止对分词结果进行恶意篡改
- 禁止绕过文本长度限制

### 降级约束
- 文本过长：提示用户缩减文本或自动截取前1000字符
- 运行超时：等待片刻后重试
- 服务异常：记录错误日志，提示用户稍后再试
- 参数错误：检查输入文本格式和长度

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查运行环境是否为真机设备（不支持模拟器）
2. 验证输入文本是否为非空字符串
3. 验证文本长度不超过1000字符
4. 确认文本语言为支持的类型（简体中文、英文、繁体中文）

**参数准备**：
```typescript
// 导入必要模块
import { textProcessing } from '@kit.NaturalLanguageKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 准备输入文本
const inputText: string = '这是一个测试文本';
```

### 步骤2：调用API

**示例代码**：
```typescript
import { textProcessing } from '@kit.NaturalLanguageKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function performWordSegmentation(text: string): Promise<textProcessing.WordSegment[]> {
  // 前置校验
  if (!text || text.trim().length === 0) {
    throw new Error('输入文本不能为空');
  }
  
  if (text.length > 1000) {
    throw new Error('文本长度超过限制，最大支持1000字符');
  }
  
  try {
    // 调用分词API
    const segments = await textProcessing.getWordSegment(text);
    console.info('分词成功，结果数量:', segments.length);
    return segments;
  } catch (error) {
    const err = error as BusinessError;
    console.error('分词失败:', `错误码: ${err.code}, 错误信息: ${err.message}`);
    throw err;
  }
}

// 格式化分词结果
function formatWordSegmentResult(segments: textProcessing.WordSegment[]): string {
  let output = 'Word Segments:\n';
  segments.forEach((segment, index) => {
    output += `Word[${index}]: ${segment.word}, Tag: ${segment.wordTag}\n`;
  });
  return output;
}
```

### 步骤3：错误处理

```typescript
import { BusinessError } from '@kit.BasicServicesKit';

async function wordSegmentWithErrorHandling(text: string): Promise<void> {
  try {
    const segments = await textProcessing.getWordSegment(text);
    console.info('分词成功:', formatWordSegmentResult(segments));
  } catch (error) {
    const err = error as BusinessError;
    switch (err.code) {
      case 200:
        console.error('运行超时，请稍后重试');
        // 等待后重试
        setTimeout(() => {
          wordSegmentWithErrorHandling(text);
        }, 2000);
        break;
      case 401:
        console.error('参数校验失败，请检查输入文本');
        break;
      case 1011200001:
        console.error('运行失败，请重试');
        break;
      case 1011200002:
        console.error('服务异常，建议重启设备后重试');
        break;
      default:
        console.error(`未知错误: ${err.code}, ${err.message}`);
    }
  }
}
```

### 步骤4：降级处理

```typescript
async function wordSegmentWithFallback(text: string): Promise<textProcessing.WordSegment[]> {
  // 文本过长降级处理
  const processedText = text.length > 1000 ? text.substring(0, 1000) : text;
  
  if (text.length > 1000) {
    console.warn(`文本过长(${text.length}字符)，已截取前1000字符进行处理`);
  }
  
  try {
    const segments = await textProcessing.getWordSegment(processedText);
    return segments;
  } catch (error) {
    const err = error as BusinessError;
    
    // 超时重试降级
    if (err.code === 200) {
      console.warn('分词超时，使用简单空格分词降级方案');
      return fallbackWordSegment(processedText);
    }
    
    // 服务异常降级
    if (err.code === 1011200002) {
      console.error('服务异常，无法提供分词服务');
      return [];
    }
    
    throw error;
  }
}

// 简单空格分词降级方案
function fallbackWordSegment(text: string): textProcessing.WordSegment[] {
  const words = text.split(/\s+/);
  return words.map(word => ({
    word: word,
    wordTag: 'x' // 未知词性
  }));
}
```

## 错误码说明

| 错误码 | 说明 | 可能原因 | 解决方法 |
|-------|------|---------|---------|
| 200 | 运行超时 | 当前存在大量请求，无法及时处理 | 等待一段时间后重试，建议设置合理的超时时间和重试逻辑 |
| 401 | 参数校验失败 | 输入文本不符合要求（空字符串、超长等） | 检查输入文本格式和长度，确保符合约束条件 |
| 1011200001 | 运行失败 | 输入不符合要求或服务存在异常 | 检查输入文本，等待后重试 |
| 1011200002 | 服务异常 | 系统服务异常 | 重启设备后重试，如问题持续联系技术支持 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.NaturalLanguageKit": ">=5.0.0",
    "@kit.BasicServicesKit": ">=5.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK版本：5.0.0(12)及以上
- 开发环境：DevEco Studio 5.0.0及以上
- 运行设备：真机设备（不支持模拟器）
- 系统能力：SystemCapability.AI.NaturalLanguage.TextProcessing

### 常见编译问题

**问题1：找不到模块'@kit.NaturalLanguageKit'**
```
Error: Cannot find module '@kit.NaturalLanguageKit'
```
**解决方法**：
- 确保HarmonyOS SDK版本为5.0.0(12)及以上（工程 build-profile.json5 的 compatibleSdkVersion 不低于该版本）
- 在module.json5中添加系统能力声明
- 检查DevEco Studio版本是否支持该Kit
- 说明：`SystemCapability.AI.NaturalLanguage.TextProcessing` 系统能力通常由SDK自动声明，正常情况下无需在 module.json5 中手工添加 requestPermissions 或 metadata；若编译时提示能力不可用，多为SDK版本过低或使用了不支持该能力的模拟器镜像

**问题2：API调用提示不支持模拟器**
```
Error: This capability is not supported on emulator
```
**解决方法**：
- 使用真机设备进行测试
- 在代码中添加环境检测逻辑，模拟器环境下使用降级方案

**问题3：文本长度超限**
```
Error: Text length exceeds maximum limit
```
**解决方法**：
- 在调用API前校验文本长度
- 对超长文本进行截取或分段处理
- 提示用户输入较短的文本

## 常见问题与解决方法

### Q1：分词结果不准确怎么办？
**原因**：文本内容包含特殊字符、专业术语或新兴词汇
**解决方法**：
- 对特殊字符进行预处理
- 对分词结果进行后处理和修正
- 结合业务场景定制词库

### Q2：分词速度较慢如何优化？
**原因**：文本过长或并发请求过多
**解决方法**：
- 控制文本长度在合理范围（建议不超过500字符）
- 避免短时间内大量并发请求
- 使用init()方法预初始化引擎

### Q3：如何在模拟器环境调试？
**原因**：该能力不支持模拟器
**解决方法**：
- 使用真机设备进行测试
- 开发阶段使用Mock数据进行UI调试
- 在代码中添加环境判断，模拟器环境使用假数据

### Q4：词性标签含义是什么？
**原因**：不同词性标签代表不同的词性分类
**解决方法**：
- 参考[wordTag词性表](references/natural-language-word-tag-api.md)
- 常见词性：n(名词)、v(动词)、a(形容词)、r(代词)、m(数词)等
- 注意：词性标签存在大量前缀派生形式（如`ns.*`地点、`nr1`汉语姓氏、`nr2`汉语名字、`vd`副动词、`vn`名动词等），做标签中文名映射时建议用"前缀匹配"（先全等命中再按前缀归类），避免为每个派生标签都写映射项

### Q5：是否需要调用init()方法？
**原因**：init()方法用于预初始化引擎
**解决方法**：
- init()方法非必须调用，返回`Promise<boolean>`，true表示初始化成功
- 如果需要减少首次调用时延，可在应用启动时调用init()
- 调用init()后记得在适当时候调用release()释放资源，release()同样返回`Promise<boolean>`
- init()与release()均可能抛出 200/1011200001/1011200002 错误码，需用try/catch包裹

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "inputText": "输入的原始文本",
  "segmentCount": 5,
  "segments": [
    {
      "word": "分词",
      "wordTag": "vn"
    }
  ],
  "apiUsed": [
    "textProcessing.getWordSegment"
  ]
}
```

**输出字段说明**：
- `status`: 执行状态（success/failed）
- `inputText`: 输入的原始文本
- `segmentCount`: 分词结果数量
- `segments`: 分词结果数组
- `apiUsed`: 使用的API列表

## 参考文档

- [API开发指南 - 分词](references/natural-language-getwordsegmentation.md)
- [API参考说明 - textProcessing](references/natural-language-text-processing-api.md)
- [词性标签参考 - wordTag](references/natural-language-word-tag-api.md)
- [错误码说明](references/natural-language-error-code.md)

## 完整示例代码

- [ArkTS完整示例](assets/word-segment-demo.ets)
