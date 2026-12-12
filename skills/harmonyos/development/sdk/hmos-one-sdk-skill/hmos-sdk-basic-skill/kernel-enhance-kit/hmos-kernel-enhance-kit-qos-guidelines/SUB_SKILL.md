---
name: hmos-kernel-enhance-kit-qos-guidelines
description: 设置线程QoS等级以优化任务调度，支持6个优先级等级，适用于后台任务、用户交互等场景，最大支持当前线程设置，适用于性能优化、任务优先级管理场景
---

# QoS开发指导技能

## 功能描述

QoS（Quality of Service）服务质量特性用于设置线程的优先调度属性。开发者可以根据任务的重要程度和用户交互关联度，为线程标记不同的QoS等级，帮助系统更好地进行任务调度，优化CPU时间分配和执行顺序。

**核心能力**：
- 设置线程的QoS等级（6个优先级）
- 获取线程当前QoS等级
- 重置线程QoS等级

**适用范围**：
- Native C/C++开发
- 多线程任务优化
- 性能关键型应用

**限制条件**：
- 仅能设置当前线程的QoS等级
- 需要链接libqos.so动态库
- API版本12+

**典型场景**：
- 后台数据同步、备份任务（QOS_BACKGROUND）
- 文件下载、数据导入（QOS_UTILITY）
- 用户触发的文档打开（QOS_USER_INITIATED）
- 页面加载（QOS_DEADLINE_REQUEST）
- UI线程、动画绘制（QOS_USER_INTERACTIVE）

## 使用场景

### 触发词
- "设置线程优先级"
- "优化任务调度"
- "设置QoS"
- "线程优先级"
- "任务调度优化"
- "性能优化"
- "后台任务优先级"
- "用户交互优化"

### 能做
- 为当前线程设置QoS等级（6个等级可选）
- 获取当前线程已设置的QoS等级
- 重置当前线程的QoS等级恢复默认
- 优化线程执行效率和响应速度
- 改善多线程应用的性能表现
- 根据任务类型合理分配系统资源

### 绝不做
- 不能设置其他线程的QoS等级（仅限当前线程）
- 不提供进程级别的优先级设置
- 不支持实时优先级设置
- 不提供QoS等级继承机制
- 不处理线程间同步问题

### 补充
- QoS设置立即生效，无需等待
- 可以多次调用调整QoS等级
- 线程结束时QoS设置自动失效
- QoS等级越高，获得的CPU时间越多
- 建议在任务开始前设置，任务结束后重置

## 调用规范和规则

### 输入约束
- QoS等级参数：必须为QoS_Level枚举值之一
- 参数类型：QoS_Level（枚举类型）
- 取值范围：QOS_BACKGROUND(0) 到 QOS_USER_INTERACTIVE(5)
- 指针参数：OH_QoS_GetThreadQoS的level参数不能为NULL

### 执行约束
- 最大耗时：单个API调用不超过1ms
- API调用频次：无限制，可在任务执行过程中动态调整
- 线程限制：只能操作当前线程，不能跨线程调用
- 依赖要求：必须链接libqos.so动态库

### 内容约束
- 禁止使用NULL指针作为OH_QoS_GetThreadQoS的参数
- 禁止在线程外调用QoS设置接口
- 禁止假设QoS设置会立即生效（需要系统调度）
- 禁止在高频循环中频繁切换QoS等级

### 降级约束
- API调用失败（返回-1）：记录日志，继续执行，使用默认调度策略
- 动态库加载失败：提供警告信息，降级为默认线程优先级
- 参数无效：返回错误码，不做任何修改
- 系统不支持：兼容处理，不影响程序正常运行

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认开发环境支持HarmonyOS NDK
2. 确认目标设备API版本>=12
3. 检查是否已链接libqos.so动态库
4. 确认调用线程为需要设置QoS的线程

**参数准备**：
```c
// 包含必要的头文件
#include "qos/qos.h"
#include <stdio.h>

// 定义QoS等级变量
QoS_Level qosLevel = QOS_USER_INITIATED;
```

### 步骤2：设置线程QoS等级

**示例代码**：
```c
#include <stdio.h>
#include "qos/qos.h"

int set_thread_qos(QoS_Level level) {
    // 参数校验：确保QoS等级在有效范围内
    if (level < QOS_BACKGROUND || level > QOS_USER_INTERACTIVE) {
        printf("Error: Invalid QoS level %d\n", level);
        return -1;
    }
    
    // 调用API设置当前线程的QoS等级
    int ret = OH_QoS_SetThreadQoS(level);
    
    if (ret == 0) {
        printf("Success: QoS level set to %d\n", level);
        return 0;
    } else {
        printf("Error: Failed to set QoS level, return code: %d\n", ret);
        return -1;
    }
}

// 使用示例
int main() {
    // 设置为用户交互任务优先级
    if (set_thread_qos(QOS_USER_INITIATED) == 0) {
        // 执行关键任务
        printf("Performing user-initiated task...\n");
    }
    
    return 0;
}
```

### 步骤3：获取线程QoS等级

**示例代码**：
```c
#include <stdio.h>
#include "qos/qos.h"

int get_current_qos() {
    QoS_Level level;
    
    // 获取当前线程的QoS等级
    int ret = OH_QoS_GetThreadQoS(&level);
    
    if (ret == 0) {
        const char* level_names[] = {
            "QOS_BACKGROUND",
            "QOS_UTILITY", 
            "QOS_DEFAULT",
            "QOS_USER_INITIATED",
            "QOS_DEADLINE_REQUEST",
            "QOS_USER_INTERACTIVE"
        };
        
        printf("Current QoS level: %s (%d)\n", 
               level_names[level], level);
        return 0;
    } else {
        printf("Error: Failed to get QoS level, return code: %d\n", ret);
        return -1;
    }
}
```

### 步骤4：重置线程QoS等级

**示例代码**：
```c
#include <stdio.h>
#include "qos/qos.h"

int reset_thread_qos() {
    // 重置当前线程的QoS等级为默认
    int ret = OH_QoS_ResetThreadQoS();
    
    if (ret == 0) {
        printf("Success: QoS level reset to default\n");
        return 0;
    } else {
        printf("Error: Failed to reset QoS level, return code: %d\n", ret);
        return -1;
    }
}

// 使用示例：任务完成后重置QoS
void perform_critical_task() {
    // 设置高优先级执行关键任务
    OH_QoS_SetThreadQoS(QOS_USER_INTERACTIVE);
    
    printf("Executing critical UI task...\n");
    // ... 执行任务 ...
    
    // 任务完成后重置QoS
    OH_QoS_ResetThreadQoS();
}
```

### 步骤5：错误处理

**示例代码**：
```c
#include <stdio.h>
#include "qos/qos.h"

int set_qos_with_error_handling(QoS_Level level) {
    int ret = OH_QoS_SetThreadQoS(level);
    
    switch (ret) {
        case 0:
            printf("QoS set successfully\n");
            return 0;
        case -1:
            printf("Error: Failed to set QoS - system error\n");
            return -1;
        default:
            printf("Warning: Unexpected return code %d\n", ret);
            return ret;
    }
}

// 降级处理示例
void perform_task_with_qos(QoS_Level preferred_level) {
    // 尝试设置首选QoS等级
    if (OH_QoS_SetThreadQoS(preferred_level) != 0) {
        printf("Warning: Cannot set preferred QoS, using default\n");
        // 降级方案：使用默认QoS继续执行
    }
    
    // 执行任务
    printf("Executing task...\n");
    
    // 重置QoS
    OH_QoS_ResetThreadQoS();
}
```

### 步骤6：完整应用示例

**示例代码**：
```c
#include <stdio.h>
#include <pthread.h>
#include "qos/qos.h"

// 线程函数示例
void* background_task(void* arg) {
    printf("Background task started\n");
    
    // 设置为后台任务优先级
    if (OH_QoS_SetThreadQoS(QOS_BACKGROUND) == 0) {
        printf("Background QoS set successfully\n");
        
        // 执行后台任务（如数据同步）
        for (int i = 0; i < 10; i++) {
            printf("Processing background data %d/10\n", i+1);
        }
        
        // 重置QoS
        OH_QoS_ResetThreadQoS();
    } else {
        printf("Failed to set background QoS, using default\n");
    }
    
    return NULL;
}

void* ui_task(void* arg) {
    printf("UI task started\n");
    
    // 设置为用户交互优先级
    if (OH_QoS_SetThreadQoS(QOS_USER_INTERACTIVE) == 0) {
        printf("UI QoS set successfully\n");
        
        // 执行UI相关任务（如动画渲染）
        for (int i = 0; i < 10; i++) {
            printf("Rendering UI frame %d/10\n", i+1);
        }
        
        // 重置QoS
        OH_QoS_ResetThreadQoS();
    } else {
        printf("Failed to set UI QoS, using default\n");
    }
    
    return NULL;
}

int main() {
    pthread_t thread1, thread2;
    
    // 创建后台任务线程
    pthread_create(&thread1, NULL, background_task, NULL);
    
    // 创建UI任务线程
    pthread_create(&thread2, NULL, ui_task, NULL);
    
    // 等待线程完成
    pthread_join(thread1, NULL);
    pthread_join(thread2, NULL);
    
    printf("All tasks completed\n");
    return 0;
}
```

## 错误码说明

| 返回值 | 说明 | 可能原因 | 解决方法 |
|--------|------|----------|----------|
| 0 | 成功 | 操作成功完成 | 无需处理 |
| -1 | 失败 | 系统调用失败、参数无效、权限不足 | 检查参数有效性、确认系统支持QoS |
| 无效参数 | QoS等级超出范围 | 传入的QoS_Level不在枚举范围内 | 使用QoS_Level枚举值，范围0-5 |
| NULL指针 | GetThreadQoS参数为NULL | 传入的level指针为NULL | 确保传入有效的QoS_Level指针 |

**错误处理最佳实践**：
```c
// 推荐的错误处理方式
int safe_set_qos(QoS_Level level) {
    // 参数校验
    if (level < QOS_BACKGROUND || level > QOS_USER_INTERACTIVE) {
        return -1; // 无效参数
    }
    
    // 调用API
    int ret = OH_QoS_SetThreadQoS(level);
    if (ret != 0) {
        // 记录日志，降级处理
        printf("Warning: QoS set failed (ret=%d), using default\n", ret);
    }
    
    return ret;
}
```

## 编译和修复问题

### 依赖声明

**CMakeLists.txt示例**：
```cmake
cmake_minimum_required(VERSION 3.4.1)
project(qos_example)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})
include_directories(
    ${NATIVERENDER_ROOT_PATH}
    ${NATIVERENDER_ROOT_PATH}/include
)

add_library(entry SHARED qos_example.cpp)

# 链接libqos.so（NDK中已包含，无需额外声明路径）
target_link_libraries(entry PUBLIC libqos.so)
```

**build-profile.json5配置**：
```json
{
  "apiType": "stageMode",
  "buildOption": {
    "externalNativeOptions": {
      "path": "./src/main/cpp/CMakeLists.txt",
      "arguments": "",
      "cppFlags": ""
    }
  },
  "targets": [
    {
      "name": "default"
    }
  ]
}
```

### 环境要求
- HarmonyOS SDK：API 12+
- NDK版本：HarmonyOS Native SDK r12+
- 开发工具：DevEco Studio 4.0+
- 目标设备：HarmonyOS 4.0+

### 常见编译问题

**问题1：找不到qos.h头文件**
```
fatal error: qos/qos.h: No such file or directory
```
**解决方法**：
- 确认NDK版本>=API 12
- 检查include路径配置
- 在CMakeLists.txt中添加正确的include目录

**问题2：链接libqos.so失败**
```
error: cannot find -lqos
```
**解决方法**：
- 确认使用HarmonyOS NDK编译环境
- 检查CMakeLists.txt中的target_link_libraries配置
- 确保libqos.so在NDK库路径中

**问题3：API未定义错误**
```
undefined reference to `OH_QoS_SetThreadQoS'
```
**解决方法**：
- 检查是否正确链接libqos.so
- 确认API版本>=12
- 检查头文件引用是否正确：`#include "qos/qos.h"`

**问题4：QoS_Level枚举未定义**
```
error: 'QoS_Level' has not been declared
```
**解决方法**：
- 确保包含了正确的头文件
- 检查命名空间（QoS_Level在全局命名空间）

## 常见问题与解决方法

### Q1：QoS设置后没有明显效果
**原因**：
- 系统调度需要时间生效
- 其他线程也在竞争CPU资源
- QoS等级设置不当

**解决方法**：
- 在任务开始前提前设置QoS
- 根据任务类型选择合适的QoS等级（参考QoS等级定义表）
- 使用性能分析工具验证效果
- 避免频繁切换QoS等级

### Q2：OH_QoS_SetThreadQoS返回-1
**原因**：
- 系统不支持QoS特性
- 参数无效
- 权限不足

**解决方法**：
- 检查设备API版本>=12
- 确认参数为有效的QoS_Level枚举值
- 检查系统系统能力：SystemCapability.Resourceschedule.QoS.Core
- 实现降级方案继续执行

### Q3：如何选择合适的QoS等级
**原因**：
- 不了解各等级的适用场景
- QoS等级设置不合理

**解决方法**：
参考QoS等级定义选择：
- **QOS_BACKGROUND**：后台数据同步、备份，完成时间几分钟到几小时
- **QOS_UTILITY**：文件下载、数据导入，完成时间几秒到几分钟
- **QOS_DEFAULT**：默认等级，完成时间几秒
- **QOS_USER_INITIATED**：用户触发的任务（如打开文档），几秒内完成
- **QOS_DEADLINE_REQUEST**：关键任务（如页面加载），瞬间完成
- **QOS_USER_INTERACTIVE**：UI线程、动画绘制，即时响应

### Q4：多线程环境下如何使用QoS
**原因**：
- 每个线程需要单独设置QoS
- 不清楚线程间的QoS关系

**解决方法**：
- 每个线程在开始执行任务前调用OH_QoS_SetThreadQoS
- QoS设置仅影响当前线程，不会影响其他线程
- 任务完成后调用OH_QoS_ResetThreadQoS重置
- 线程结束时QoS设置自动失效

### Q5：QoS等级是否可以动态调整
**原因**：
- 任务执行过程中优先级可能变化

**解决方法**：
- 可以在任务执行过程中多次调用OH_QoS_SetThreadQoS调整等级
- 建议在任务不同阶段设置不同QoS
- 例如：下载任务开始时QOS_UTILITY，解析数据时QOS_USER_INITIATED
- 调整频率不宜过高，避免频繁切换影响性能

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "qos_level": "QOS_USER_INITIATED",
  "thread_id": "<current_thread_id>",
  "apiUsed": [
    "OH_QoS_SetThreadQoS",
    "OH_QoS_GetThreadQoS",
    "OH_QoS_ResetThreadQoS"
  ],
  "performance_metrics": {
    "set_qos_latency_ms": "<0.1ms>",
    "get_qos_latency_ms": "<0.05ms>",
    "reset_qos_latency_ms": "<0.1ms>"
  }
}
```

## 参考文档

- [QoS开发指导](references/qos-guidelines.md)
- [QoS API参考](references/capi-qos-h.md)

## 完整示例代码

- [C示例：基础QoS设置](assets/qos_basic_example.c)
- [C示例：多线程QoS管理](assets/qos_multithread_example.c)
- [CMake配置示例](assets/CMakeLists.txt)
