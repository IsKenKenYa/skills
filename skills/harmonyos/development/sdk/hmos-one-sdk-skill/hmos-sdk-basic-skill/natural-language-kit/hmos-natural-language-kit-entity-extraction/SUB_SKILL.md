---
name: hmos-natural-language-kit-entity-extraction
description: 通过textProcessing.getEntity从文本中识别时间、地点、邮箱、快递单号、航班号、人名、电话号码、网址、验证码、证件号等实体信息，支持简体中文/英文/繁体中文，适用于信息检索、客服场景、新闻阅读场景
---

# 实体抽取技能

## 功能描述

本技能通过Natural Language Kit的textProcessing.getEntity接口，综合分析上下文信息，从文本中准确识别出多种类型的实体。支持识别10种实体类型：日期时间、电子邮件、快递单号、航班号、地址、人名、手机号、网址、验证码、身份证号。

**核心能力**：
- **多实体识别**：单次调用可识别多种类型的实体
- **实体定位**：返回实体在原文中的字符偏移量（charOffset）
- **实体分类**：支持EntityType枚举指定需要识别的实体类别
- **多语言支持**：简体中文、英文、繁体中文
- **实体扩展信息**：通过jsonObject返回实体解析后的其他字段

**支持的实体类型**：
| EntityType | 说明 | 示例 |
|------------|------|------|
| DATETIME | 日期时间 | "2024年6月18日" |
| EMAIL | 电子邮件 | "***@example.com" |
| EXPRESS_NO | 快递单号 | 快递单号信息 |
| FLIGHT_NO | 航班号 | "CA1234" |
| LOCATION | 地址 | 详细地址描述 |
| NAME | 人名 | "张三" |
| PHONE_NO | 手机号 | "12345" |
| URL | 网址 | 网址链接 |
| VERIFICATION_CODE | 验证码 | 验证码数字 |
| ID_NO | 身份证号 | 身份证号码 |

## 使用场景

### 触发词
- "实体抽取"
- "实体识别"
- "文本实体提取"
- "getEntity"
- "人名识别"
- "电话号码提取"
- "地址识别"
- "网址提取"

### 能做
- 从文本中识别10种类型的实体
- 通过entityTypes指定需要识别的实体类别（默认全选）
- 返回实体的原始文本、字符偏移量、类型和扩展信息
- 支持简体中文、英文、繁体中文文本

### 绝不做
- 不处理超过1000字符的文本
- 不在模拟器上运行（当前不支持模拟器）
- 不替代分词功能（分词请使用getWordSegmentation技能）
- 不处理超出Natural Language Kit范围的文本分析请求

### 补充
- 该能力当前不支持模拟器
- 起始版本：5.0.0(12)
- 系统能力：SystemCapability.AI.NaturalLanguage.TextProcessing
- 支持设备：Phone、PC/2in1、Tablet
- entityTypes参数可选，不传默认全选所有实体类型

## 调用规范和规则

### 输入约束
- 输入文本长度：不超过1000字符
- 支持语言：简体中文、英文、繁体中文
- entityTypes：EntityType[]类型，可选参数，默认全选
- API调用方式：Promise异步回调

### 执行约束
- 不支持模拟器运行
- 需在真机设备上测试
- 实体识别结果可能因上下文不同而有差异

### 内容约束
- 禁止生成：非NaturalLanguageKit的textProcessing API调用代码
- 禁止使用：未经验证的第三方实体识别方案
- 禁止操作：在无权限情况下调用实体抽取接口

### 降级约束
- 文本过长：截断至1000字符后重新调用
- 识别失败：记录错误日志并返回空结果
- 不支持设备：提示用户切换到支持的设备类型

## 调用流程和步骤

### 步骤1：导入模块

```typescript
import { textProcessing, EntityType } from '@kit.NaturalLanguageKit';
```

### 步骤2：调用实体抽取接口

> 说明：`entityTypes` 为可选参数，不传 `EntityConfig`（第二个参数）或 `entityTypes` 留空时默认识别全部 10 种实体类型；指定数组时只返回数组中列出的类别。

```typescript
async function extractEntities(inputText: string): Promise<textProcessing.Entity[]> {
  try {
    // 指定只识别人名和手机号；如需识别全部类型，可直接传 textProcessing.getEntity(inputText)
    let result = await textProcessing.getEntity(inputText, {
      entityTypes: [EntityType.NAME, EntityType.PHONE_NO]
    });
    return result;
  } catch (err) {
    console.error(`getEntity errorCode: ${err.code}, errorMessage: ${err.message}`);
    return [];
  }
}
```

### 步骤3：格式化实体结果

> 说明：`charOffset` 为从 0 开始计数的字符偏移量（按 Unicode 字符计，非字节偏移），用于在原文中定位实体起始位置；中文字符同样按 1 个字符计算。`entity.type` 返回 `EntityType` 枚举值，`entity.jsonObject` 为字符串形式的扩展解析字段。

```typescript
function formatEntityResult(entities: textProcessing.Entity[]): string {
  if (!entities || !entities.length) {
    return 'No entities found.';
  }

  let output = 'Entities:\n';
  for (let i = 0; i < entities.length; i++) {
    let entity = entities[i];
    output += `Entity[${i}]:\n`;
    output += `  oriText: ${entity.text}\n`;
    output += `  charOffset: ${entity.charOffset}\n`;
    output += `  entityType: ${entity.type}\n`;
    output += `  jsonObject: ${entity.jsonObject}\n\n`;
  }
  return output;
}
```

## 关键接口

| 接口名 | 描述 |
|--------|------|
| textProcessing.getEntity(text, config) | 从文本中识别实体信息 |

## 数据结构

### EntityConfig
| 名称 | 类型 | 可选 | 说明 |
|------|------|------|------|
| entityTypes | EntityType[] | 是 | 实体的类别，默认全选 |

### Entity
| 名称 | 类型 | 说明 |
|------|------|------|
| text | string | 实体的原始文本 |
| charOffset | number | 实体在原文中的字符偏移量 |
| type | EntityType | 实体类型 |
| jsonObject | string | 实体解析后的其他字段 |

### EntityType枚举
| 值 | 说明 |
|----|------|
| DATETIME | 日期时间 |
| EMAIL | 电子邮件 |
| EXPRESS_NO | 快递单号 |
| FLIGHT_NO | 航班号 |
| LOCATION | 地址 |
| NAME | 人名 |
| PHONE_NO | 手机号 |
| URL | 网址 |
| VERIFICATION_CODE | 验证码 |
| ID_NO | 身份证号 |
