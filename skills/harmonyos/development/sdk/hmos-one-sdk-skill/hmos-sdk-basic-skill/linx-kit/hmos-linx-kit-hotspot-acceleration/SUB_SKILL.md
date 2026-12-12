---
name: hmos-linx-kit-hotspot-acceleration
description: 启用Linx Kit热点加速功能，通过记录和重放线程热点代码行为提升执行效率，支持多context加速策略，适用于帧粒度周期性线程性能优化场景
---

# 启用热点加速技能

## 功能描述

本技能提供 Linx Kit（灵犀加速库）热点加速功能的完整调用方案。通过对线程执行过程中具有帧粒度周期性的热点代码模式进行针对性优化，记录程序运行行为（如分支跳转等关键信息）并在下一帧进行重放，从而提升线程执行效率。

**核心API**：
- `HMS_LINX_HotspotAccelerateInit()` — 初始化热点加速模块
- `HMS_LINX_HotspotAccelerateBegin(uint32_t *ctx)` — 开始热点加速，分配上下文
- `HMS_LINX_HotspotAccelerateEnd(uint32_t ctx)` — 停止热点加速，释放资源

**系统能力**：SystemCapability.Commonlibrary.Linx
**起始版本**：26.0.0
**库**：liblinx.so
**头文件**：`LinxKit/linx_hotspot.h`

## 使用场景

### 触发词
- "启用热点加速"
- "热点加速"
- "Linx Kit 加速"
- "灵犀加速库"
- "hotspot accelerate"
- "线程性能优化"
- "帧粒度周期性优化"

### 能做
- 初始化 Linx Kit 热点加速模块
- 在热点流程入口/出口分别调用 Begin/End 实现加速
- 支持多线程同时调用，每个线程拥有独立上下文索引
- 支持将热点流程划分为多个 context，按优先级实施加速
- 通过记录和重放机制优化帧粒度周期性线程执行效率

### 绝不做
- 不处理非周期性线程的优化（热点加速依赖帧粒度周期性）
- 不替代性能分析工具（需先用性能分析工具定位热点）
- 不支持非 Linx Kit 平台的加速方案
- 不直接修改线程调度策略

### 补充
- 调用前必须使用性能分析工具定位进程中的热点函数/流程
- 多个线程可同时调用，但每个线程必须拥有唯一且合法的上下文索引
- ctx 初始值为0，由 API 自动分配有效值
- 设备需支持 SystemCapability.Commonlibrary.Linx 系统能力

## 调用规范和规则

### 输入约束
- ctx 参数：`uint32_t` 类型指针，初始值必须为0
- Begin 的 ctx 参数：不可为 NULL
- End 的 ctx 参数：必须与 Begin 返回的值一致
- 帧间隔：建议不低于设备帧周期（如60fps约16ms）

### 执行约束
- Init 必须在其他热点加速API之前调用
- Begin/End 必须成对调用，确保资源释放
- 同一上下文索引不可被多个线程同时操作
- 前一个加速操作完成后才能开始新的操作
- 最大重试次数：3次（资源被占用时）

### 内容约束
- 禁止在非热点流程中调用 Begin/End（无效优化）
- 禁止跳过 Init 直接调用 Begin/End
- 禁止重复 End 同一 ctx（可能导致未定义行为）
- 代码中必须检查所有API返回值

### 降级约束
- 设备不支持（返回801）：跳过加速，使用原始执行路径
- Init 失败：记录日志，不调用后续API，降级为无加速模式
- Begin 失败（501）：短暂等待后重试，重试耗尽则跳过当前帧加速
- End 失败：记录日志，不影响下一帧正常执行

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认设备支持 SystemCapability.Commonlibrary.Linx 系统能力
2. 使用性能分析工具定位进程中的热点函数/流程
3. 确定热点流程的源码入口和出口位置

**依赖配置**：
```cmake
# CMakeLists.txt
find_library(linxkit-lib liblinx.so)
target_link_libraries(entry PUBLIC ${linxkit-lib})
```

**引入头文件**：
```c
#include "LinxKit/linx_hotspot.h"
```

### 步骤2：初始化热点加速模块

在应用进程创建时调用 `HMS_LINX_HotspotAccelerateInit()` 完成初始化。

```c
int32_t ret = HMS_LINX_HotspotAccelerateInit();
if (ret != 0) {
    // 记录错误日志，降级为无加速模式
    (void)OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_ID, "linxkit_test",
                       "LinxKit init error: %{public}d", ret);
    // ret=801 表示设备不支持此API，降级处理
}
```

**判定条件**：
- 返回值为0 → 初始化成功，继续后续步骤
- 返回值为801 → 设备不支持，降级为无加速模式
- 其他返回值 → 初始化失败，记录日志，降级处理

### 步骤3：开始热点加速

在热点流程入口调用 `HMS_LINX_HotspotAccelerateBegin()`。

```c
uint32_t ctx = g_ctx;  // 初始为0，由API自动分配
int32_t ret = HMS_LINX_HotspotAccelerateBegin(&ctx);
g_ctx = ctx;  // 保存分配的ctx供后续使用
if (ret != 0) {
    (void)OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_ID, "linxkit_test",
                       "LinxKit acc begin error: %{public}d", ret);
    // 降级处理：跳过当前帧加速
}
```

**判定条件**：
- 返回值为0 → 成功，ctx已分配有效值，继续执行热点流程
- 返回值为501 → 资源被其他线程占用，等待后重试
- 返回值为1026800001 → API未初始化，需先调用Init
- 返回值为1026800002 → 无效上下文索引，检查ctx初始值

### 步骤4：执行热点流程主体

在 Begin 和 End 之间放置需要加速的周期性热点代码。

```c
/* ===== 热点流程主体 =====
 * 此处放置帧粒度周期性热点代码
 * 例如：渲染管线关键路径、逻辑线程帧处理
 */
```

### 步骤5：停止热点加速

在热点流程出口调用 `HMS_LINX_HotspotAccelerateEnd()` 释放资源。

```c
ret = HMS_LINX_HotspotAccelerateEnd(ctx);
if (ret != 0) {
    (void)OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_ID, "linxkit_test",
                       "LinxKit acc end error: %{public}d", ret);
    // 记录日志，不影响下一帧执行
}
```

**判定条件**：
- 返回值为0 → 成功释放资源
- 返回值为501 → 资源被占用，确保同一ctx不被多线程操作
- 返回值为1026800001 → API未初始化
- 返回值为1026800002 → 无效ctx，检查是否与Begin返回值一致

### 步骤6：降级处理

当加速API不可用或失败时的完整降级方案：

```c
// 降级处理：加速失败时使用原始执行路径
if (ret != 0) {
    // 记录日志
    (void)OH_LOG_Print(LOG_APP, LOG_WARN, LOG_ID, "linxkit_test",
                       "Hotspot accelerate unavailable, fallback to normal execution");
    // 继续执行热点流程（无加速），确保功能不受影响
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 0 | 成功 | — |
| 801 | 设备不支持此API | 检查设备系统能力，降级为无加速模式 |
| 501 | 资源被其他线程占用 | 确保同一上下文只在一个线程中使用；等待前一个操作完成 |
| 1026800001 | API未正确初始化 | 确保在使用其他API前先调用 `HMS_LINX_HotspotAccelerateInit()` |
| 1026800002 | 无效的上下文索引 | 检查ctx初始值是否为0；确保ctx未被销毁或失效 |

详细错误码说明请参考 [热点加速错误码](references/hotspot-accelerate-errorcode.md)。

## 编译和修复问题

### 依赖声明

```cmake
# CMakeLists.txt
find_library(linxkit-lib liblinx.so)
target_link_libraries(entry PUBLIC ${linxkit-lib})
```

### 环境要求
- HarmonyOS 版本：>= 26.0.0
- 系统能力：SystemCapability.Commonlibrary.Linx
- 库依赖：liblinx.so

### 常见编译问题

**问题1：找不到 liblinx.so**
```
CMake Error: cannot find library liblinx.so
```
**解决方法**：确认设备已安装 Linx Kit，检查库搜索路径配置。

**问题2：找不到头文件 linx_hotspot.h**
```
fatal error: LinxKit/linx_hotspot.h: No such file or directory
```
**解决方法**：确认 SDK 包含 Linx Kit 头文件，检查 include 路径配置。

**问题3：链接错误 - 未定义的 HMS_LINX_ 符号**
```
undefined reference to `HMS_LINX_HotspotAccelerateInit'
```
**解决方法**：确保 `target_link_libraries` 中包含 `${linxkit-lib}`。

## 常见问题与解决方法

### Q1：Init 返回 801 怎么办？
**原因**：当前设备不支持 SystemCapability.Commonlibrary.Linx 系统能力。
**解决方法**：
- 检查设备 HarmonyOS 版本是否 >= 26.0.0
- 检查设备是否支持 Linx Kit
- 降级为无加速模式，跳过所有热点加速API调用

### Q2：Begin 返回 501（资源被占用）怎么办？
**原因**：同一个热点加速上下文被多个线程同时操作，或前一个操作未完成。
**解决方法**：
- 确保每个线程使用独立的 ctx 上下文
- 确保上一个 Begin 已通过 End 释放后再调用新的 Begin
- 添加短暂等待（如1ms）后重试，最多重试3次

### Q3：Begin 返回 1026800002（无效上下文索引）怎么办？
**原因**：传入的 ctx 不符合规范，或有效 ctx 已分配完。
**解决方法**：
- 确保 ctx 初始值为0，由 API 自动分配
- 不要手动设置 ctx 值
- 检查是否已达到 ctx 分配上限

### Q4：加速效果不明显怎么办？
**原因**：热点流程可能不具备帧粒度周期性，或热点位置定位不准确。
**解决方法**：
- 使用性能分析工具重新定位热点函数/流程
- 确认热点流程具有帧粒度周期性特征
- 将热点流程划分为多个 context，优先加速最重要的部分
- 确保 Begin/End 调用位置准确覆盖热点流程入口和出口

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "module": "LinxKit-HotspotAccelerate",
  "initResult": "HMS_LINX_HotspotAccelerateInit() -> 0",
  "accelerateEnabled": true,
  "apiUsed": [
    "HMS_LINX_HotspotAccelerateInit",
    "HMS_LINX_HotspotAccelerateBegin",
    "HMS_LINX_HotspotAccelerateEnd"
  ],
  "contextCount": 1,
  "framesAccelerated": 10
}
```

## 参考文档

- [API开发指南 - 启用热点加速](references/hotspot-accelerate-development.md)
- [API参考说明 - linx_hotspot.h](references/linx-hotspot-h.md)
- [API模块概述 - hotspot-accelerate](references/hotspot-accelerate-module.md)
- [热点加速错误码](references/hotspot-accelerate-errorcode.md)

## 完整示例代码

- [C完整示例代码](assets/hotspot_accelerate_example.c) — 包含初始化、多线程帧粒度热点加速的完整可运行示例
- [CMake构建配置](assets/CMakeLists.txt) — CMake工程构建配置，包含 liblinx.so 链接
