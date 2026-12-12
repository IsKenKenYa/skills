---
name: hmos-function-flow-runtime-kit-ffrt-concurrency-concurrent-queue-c
description: 创建并发队列并设置任务优先级和队列并发度，控制同一时刻执行的任务数量，支持任务提交、取消、等待操作，适用于银行服务系统、任务调度等需要优先级管理的场景，最大并发度建议不超过Worker线程数，API版本12+
---

# Function Flow Runtime并发队列(C)技能

## 功能描述

FFRT并发队列提供了设置任务优先级(Priority)和队列并发度的能力，使得队列中的任务能同时在多个线程上执行，获得更高的并行效果。

**核心能力**：
- **队列并发度控制**：通过设置队列最大并发度，控制同一时刻同时执行的任务数量，避免任务并发过多对系统资源造成冲击
- **任务优先级管理**：为每个任务设置优先级，高优先级任务优先执行，相同优先级按排队顺序执行
- **任务生命周期管理**：支持提交任务、取消任务、等待任务完成、销毁队列等完整生命周期管理

**适用场景**：银行服务系统、VIP用户优先处理、多窗口并行服务、任务调度系统等需要优先级和并发度控制的场景。

## 使用场景

### 触发词
- "FFRT并发队列"
- "创建并发队列"
- "任务优先级队列"
- "队列并发度"
- "FFRT C语言队列"
- "银行服务系统并发"

### 能做
- 创建并发队列并设置最大并发度
- 为队列任务设置优先级(high/low/default)
- 提交任务到队列并获取任务句柄
- 取消队列中已提交的任务
- 等待队列任务执行完成
- 销毁队列和任务句柄释放资源

### 绝不做
- 不支持创建串行队列(需使用ffrt_queue_serial类型)
- 不处理超出并发度限制的任务调度策略
- 不管理队列任务的输入输出依赖关系
- 不支持跨队列任务协调

### 补充
- 并发队列最大并发度建议控制在合理范围内，配置过大超过Worker线程数没有意义，配置过小可能导致系统资源利用率不足
- ffrt_queue_attr_t必须先调用ffrt_queue_attr_init初始化后再设置属性，不再使用后需要显式调用ffrt_queue_attr_destroy释放资源
- ffrt_queue_t必须在进程退出前显式调用ffrt_queue_destroy释放资源
- API版本要求：并发队列从API version 12开始支持，ffrt_queue_submit_h_f从API version 20开始支持

## 调用规范和规则

### 输入约束
- 并发度范围：建议设置为Worker线程数量范围内(通常2-8)，最小值为1
- 任务优先级：仅支持ffrt_queue_priority_high、ffrt_queue_priority_low、ffrt_queue_priority_default三种优先级
- 队列名称：建议使用有意义的名称，长度不超过64字符
- 任务数量：建议不超过100个并发任务，避免资源耗尽

### 执行约束
- 最大耗时：单个任务建议不超过30秒，避免阻塞队列
- API调用顺序：必须遵循初始化->创建->提交->等待/取消->销毁的顺序
- 资源释放：任务句柄必须显式销毁，队列必须在进程退出前销毁
- 并发度限制：并发度设置后不可动态修改，需重新创建队列

### 内容约束
- 禁止使用eval、exec等高危函数
- 禁止在任务函数中调用exit，可能导致未定义行为
- 禁止跨队列共享任务句柄
- 禁止在销毁的队列上提交任务

### 降级约束
- 队列创建失败：返回NULL指针，需检查返回值并记录日志
- 任务提交失败：返回NULL任务句柄，需检查返回值并采用同步执行降级方案
- 任务取消失败：返回-1，任务可能已执行完成，采用等待完成的降级方案
- 并发度设置不合理：自动调整为默认值(通常为Worker线程数)

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查FFRT库是否已安装和链接
2. 验证系统API版本是否>=12(并发队列)或>=20(ffrt_queue_submit_h_f)
3. 确定并发度参数是否合理(建议不超过Worker线程数)

**参数准备**：
```c
#include <cstdio>
#include <unistd.h>
#include "hilog/log.h"
#include "ffrt/ffrt.h" // 来自 OpenHarmony 第三方库 "@ppd/ffrt"

#undef LOG_TAG
#define LOG_TAG "ConcurrentTag"

const int SLEEP_TIME = 100 * 1000;  // 休眠时间(微秒)
const int BANK_CONCURRENCY = 2;      // 并发度(窗口数量)
```

### 步骤2：创建并发队列

**示例代码**：
```c
// 创建银行服务系统(并发队列)
ffrt_queue_t CreateBankSystem(const char *name, int concurrency)
{
    // 初始化队列属性
    ffrt_queue_attr_t queue_attr;
    int ret = ffrt_queue_attr_init(&queue_attr);
    if (ret != 0) {
        OH_LOG_INFO(LOG_APP, "queue attr init failed, ret=%{public}d", ret);
        return NULL;
    }
    
    // 设置并发队列的最大并发度
    ffrt_queue_attr_set_max_concurrency(&queue_attr, concurrency);
    
    // 创建并发队列
    ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_concurrent, name, &queue_attr);
    
    // 队列创建完后需要销毁队列属性
    ffrt_queue_attr_destroy(&queue_attr);
    
    if (!queue) {
        OH_LOG_INFO(LOG_APP, "create queue failed");
        return NULL;
    }
    
    OH_LOG_INFO(LOG_APP, "create bank system successfully, concurrency=%{public}d", concurrency);
    return queue;
}
```

**关键点**：
- 必须先初始化队列属性(ffrt_queue_attr_init)
- 设置并发度(ffrt_queue_attr_set_max_concurrency)
- 使用ffrt_queue_concurrent类型创建并发队列
- 创建后立即销毁队列属性释放资源
- 检查返回值是否为NULL

### 步骤3：提交队列任务

**示例代码**：
```c
// 银行业务处理函数
void BankBusiness(void *arg)
{
    usleep(SLEEP_TIME);  // 模拟业务处理时间
    const char *data = (const char *)arg;
    OH_LOG_INFO(LOG_APP, "saving or withdraw for %{public}s", data);
}

// 封装提交队列任务函数
ffrt_task_handle_t CommitRequest(ffrt_queue_t bank, void (*func)(void *), const char *name,
    ffrt_queue_priority_t level, int delay)
{
    // 初始化任务属性
    ffrt_task_attr_t task_attr;
    int ret = ffrt_task_attr_init(&task_attr);
    if (ret != 0) {
        OH_LOG_INFO(LOG_APP, "task attr init failed, ret=%{public}d", ret);
        return NULL;
    }
    
    // 设置任务名称
    ffrt_task_attr_set_name(&task_attr, name);
    
    // 设置队列任务优先级
    ffrt_task_attr_set_queue_priority(&task_attr, level);
    
    // 设置任务延迟时间(可选)
    ffrt_task_attr_set_delay(&task_attr, delay);
    
    // 提交任务到队列并返回任务句柄
    ffrt_task_handle_t task_handle = ffrt_queue_submit_h_f(bank, func, (void*)name, &task_attr);
    
    // 销毁任务属性
    ffrt_task_attr_destroy(&task_attr);
    
    if (!task_handle) {
        OH_LOG_INFO(LOG_APP, "submit task failed, name=%{public}s", name);
        return NULL;
    }
    
    OH_LOG_INFO(LOG_APP, "submit task successfully, name=%{public}s, priority=%{public}d", 
                name, level);
    return task_handle;
}
```

**关键点**：
- 使用ffrt_queue_submit_h_f提交任务并获取任务句柄
- 设置任务优先级(ffrt_queue_priority_high/low/default)
- 设置任务名称用于调试和追踪
- 任务属性使用后立即销毁
- 检查任务句柄是否为NULL

### 步骤4：取消队列任务

**示例代码**：
```c
// 封装取消队列任务函数
int CancelRequest(ffrt_task_handle_t request)
{
    if (!request) {
        OH_LOG_INFO(LOG_APP, "cancel request failed: task handle is null");
        return -1;
    }
    
    int ret = ffrt_queue_cancel(request);
    if (ret == 0) {
        OH_LOG_INFO(LOG_APP, "cancel task successfully");
    } else {
        OH_LOG_INFO(LOG_APP, "cancel task failed, ret=%{public}d, task may already completed", ret);
    }
    
    return ret;
}
```

**关键点**：
- 检查任务句柄是否有效
- 调用ffrt_queue_cancel取消任务
- 取消失败(ret=-1)表示任务可能已执行完成
- 取消后的任务句柄仍需销毁

### 步骤5：等待队列任务

**示例代码**：
```c
// 封装等待队列任务函数
void WaitForRequest(ffrt_task_handle_t task)
{
    if (!task) {
        OH_LOG_INFO(LOG_APP, "wait request failed: task handle is null");
        return;
    }
    
    ffrt_queue_wait(task);
    OH_LOG_INFO(LOG_APP, "task execution completed");
}
```

**关键点**：
- 检查任务句柄是否有效
- 使用ffrt_queue_wait等待单个任务完成
- 等待会阻塞当前线程直到任务完成

### 步骤6：销毁队列和释放资源

**示例代码**：
```c
// 销毁银行服务系统
void DestroyBankSystem(ffrt_queue_t queue_handle)
{
    if (!queue_handle) {
        OH_LOG_INFO(LOG_APP, "destroy bank system failed: queue handle is null");
        return;
    }
    
    ffrt_queue_destroy(queue_handle);
    OH_LOG_INFO(LOG_APP, "destroy bank system successfully");
}

// 销毁任务句柄
void DestroyTaskHandles(ffrt_task_handle_t *handles, int count)
{
    for (int i = 0; i < count; i++) {
        if (handles[i]) {
            ffrt_task_handle_destroy(handles[i]);
            handles[i] = NULL;
        }
    }
    OH_LOG_INFO(LOG_APP, "destroy all task handles successfully");
}
```

**关键点**：
- 队列销毁前确保所有任务已完成或已取消
- 使用ffrt_queue_destroy销毁队列
- 使用ffrt_task_handle_destroy销毁每个任务句柄
- 销毁顺序：先销毁任务句柄，再销毁队列

### 步骤7：完整示例代码

**示例代码**：
```c
int ConcurrentQueueCExec()
{
    // 创建并发队列(银行系统)
    ffrt_queue_t bank = CreateBankSystem("Bank", BANK_CONCURRENCY);
    if (!bank) {
        printf("create bank system failed\n");
        OH_LOG_INFO(LOG_APP, "create bank system failed");
        return -1;
    }
    
    // 提交普通客户任务
    ffrt_task_handle_t task1 = CommitRequest(bank, BankBusiness, "customer1", 
                                              ffrt_queue_priority_low, 0);
    ffrt_task_handle_t task2 = CommitRequest(bank, BankBusiness, "customer2", 
                                              ffrt_queue_priority_low, 0);
    
    // 提交VIP客户任务(高优先级)
    ffrt_task_handle_t task3 = CommitRequest(bank, BankBusiness, "customer3 VIP", 
                                              ffrt_queue_priority_high, 0);
    
    // 继续提交普通客户任务
    ffrt_task_handle_t task4 = CommitRequest(bank, BankBusiness, "customer4", 
                                              ffrt_queue_priority_low, 0);
    ffrt_task_handle_t task5 = CommitRequest(bank, BankBusiness, "customer5", 
                                              ffrt_queue_priority_low, 0);
    
    // 取消客户4的服务请求
    CancelRequest(task4);
    
    // 等待客户5的服务完成(阻塞直到完成)
    WaitForRequest(task5);
    
    // 销毁银行系统
    DestroyBankSystem(bank);
    
    // 销毁所有任务句柄
    ffrt_task_handle_t handles[5] = {task1, task2, task3, task4, task5};
    DestroyTaskHandles(handles, 5);
    
    return 0;
}
```

**执行流程**：
1. 创建并发队列，并发度设置为2
2. 提交5个任务，其中task3为VIP高优先级任务
3. 取消task4任务
4. 等待task5完成
5. 销毁队列和所有任务句柄
6. VIP任务(task3)会优先执行，普通任务按顺序执行

## 错误码说明

| 错误码/返回值 | 说明 | 解决方法 |
|-------------|------|---------|
| NULL(队列句柄) | 队列创建失败 | 检查队列属性初始化、并发度参数是否合理、系统资源是否充足 |
| NULL(任务句柄) | 任务提交失败 | 检查队列是否有效、任务属性初始化是否成功、任务函数是否有效 |
| -1(ffrt_queue_attr_init) | 队列属性初始化失败 | 检查attr指针是否有效、内存是否充足 |
| -1(ffrt_queue_cancel) | 任务取消失败 | 任务可能已执行完成，采用等待完成的降级方案 |
| -1(ffrt_task_attr_init) | 任务属性初始化失败 | 检查attr指针是否有效、内存是否充足 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@ppd/ffrt": "latest"
  }
}
```

### 环境要求
- HarmonyOS API version：>=12(并发队列)，>=20(ffrt_queue_submit_h_f)
- 库文件：libffrt.z.so
- 系统能力：SystemCapability.Resourceschedule.Ffrt.Core
- 头文件：<ffrt/ffrt.h> 或 <ffrt/queue.h>

### 常见编译问题

**问题1：找不到ffrt头文件**
```
fatal error: ffrt/ffrt.h: No such file or directory
```
**解决方法**：
- 确保已安装OpenHarmony第三方库"@ppd/ffrt"
- 在build.gradle或cmake中添加依赖：`@ppd/ffrt`
- 检查头文件路径配置是否正确

**问题2：链接libffrt.z.so失败**
```
undefined reference to 'ffrt_queue_create'
```
**解决方法**：
- 确保libffrt.z.so库已正确链接
- 在编译配置中添加：`-lffrt.z.so`
- 检查库文件路径是否在系统搜索路径中

**问题3：API版本不兼容**
```
ffrt_queue_submit_h_f未声明
```
**解决方法**：
- 检查系统API版本是否>=20
- 使用ffrt_queue_submit_h替代(API version 10+)
- 或升级HarmonyOS系统版本

**问题4：并发度设置无效**
```
并发队列实际并发度不符合预期
```
**解决方法**：
- 检查并发度设置是否在合理范围内(不超过Worker线程数)
- 确认队列类型为ffrt_queue_concurrent而非ffrt_queue_serial
- 检查ffrt_queue_attr_set_max_concurrency调用是否成功

## 常见问题与解决方法

### Q1：队列创建后任务无法执行
**原因**：
- 队列类型设置错误(使用了ffrt_queue_serial而非ffrt_queue_concurrent)
- 并发度设置为0或负数
- 任务提交失败未检查返回值

**解决方法**：
- 确认队列类型为ffrt_queue_concurrent
- 设置合理的并发度(建议1-8)
- 检查ffrt_queue_submit_h_f返回值是否为NULL
- 检查任务函数指针是否有效

### Q2：VIP任务没有优先执行
**原因**：
- 未正确设置任务优先级
- 任务优先级设置时机错误
- 并发度设置过低导致所有任务立即执行

**解决方法**：
- 使用ffrt_task_attr_set_queue_priority设置优先级
- 确保优先级参数为ffrt_queue_priority_high
- 在提交任务前设置任务属性
- 检查并发度是否合理设置

### Q3：任务取消失败
**原因**：
- 任务已开始执行或已完成
- 任务句柄无效
- 取消时机过晚

**解决方法**：
- 在任务提交后立即尝试取消
- 检查ffrt_queue_cancel返回值，-1表示任务已执行完成
- 采用等待任务完成的降级方案
- 确保任务句柄有效

### Q4：资源泄漏或内存溢出
**原因**：
- 未销毁队列属性(ffrt_queue_attr_t)
- 未销毁任务属性(ffrt_task_attr_t)
- 未销毁任务句柄(ffrt_task_handle_t)
- 未销毁队列(ffrt_queue_t)

**解决方法**：
- 队列创建后立即销毁队列属性：ffrt_queue_attr_destroy
- 任务提交后立即销毁任务属性：ffrt_task_attr_destroy
- 所有任务完成后销毁任务句柄：ffrt_task_handle_destroy
- 进程退出前销毁队列：ffrt_queue_destroy
- 检查所有资源是否都已正确释放

### Q5：队列销毁后程序崩溃
**原因**：
- 队列销毁前仍有任务在执行
- 销毁后仍尝试提交任务
- 任务句柄销毁顺序错误

**解决方法**：
- 确保所有任务已完成或已取消后再销毁队列
- 使用ffrt_queue_wait等待任务完成
- 销毁顺序：先销毁任务句柄，再销毁队列
- 销毁后不再操作队列和任务句柄

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "queue_created": true,
  "queue_name": "Bank",
  "concurrency": 2,
  "tasks_submitted": 5,
  "tasks_cancelled": 1,
  "tasks_completed": 4,
  "queue_destroyed": true,
  "handles_destroyed": true,
  "apiUsed": [
    "ffrt_queue_attr_init",
    "ffrt_queue_attr_set_max_concurrency",
    "ffrt_queue_attr_destroy",
    "ffrt_queue_create",
    "ffrt_task_attr_init",
    "ffrt_task_attr_set_name",
    "ffrt_task_attr_set_queue_priority",
    "ffrt_task_attr_set_delay",
    "ffrt_task_attr_destroy",
    "ffrt_queue_submit_h_f",
    "ffrt_queue_cancel",
    "ffrt_queue_wait",
    "ffrt_queue_destroy",
    "ffrt_task_handle_destroy"
  ]
}
```

## 参考文档

- [API开发指南](references/ffrt-concurrency-concurrent-queue-c.md)
- [队列API参考](references/capi-queue-h.md)
- [任务API参考](references/capi-task-h.md)
- [FFRT C API指南](references/ffrt-api-guideline-c.md)

## 完整示例代码

- [银行服务系统示例(C)](assets/bank_system_concurrent_queue.c)
- [配置文件示例](assets/build_config.json)
