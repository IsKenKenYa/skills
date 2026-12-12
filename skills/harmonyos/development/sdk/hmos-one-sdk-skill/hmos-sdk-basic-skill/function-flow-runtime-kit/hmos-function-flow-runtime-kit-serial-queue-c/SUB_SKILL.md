---
name: hmos-function-flow-runtime-kit-serial-queue-c
description: 使用FFRT C API提交并发任务、管理任务依赖、创建任务队列、使用同步原语（互斥锁/读写锁/条件变量）、定时器和事件循环，支持API 10+，适用于Native层任务并发调度、数据依赖编排、串行/并发队列、线程安全共享资源保护场景
---

# Function Flow Runtime C API 技能

## 功能描述

本技能提供 HarmonyOS Function Flow Runtime（FFRT）C API 的完整调用能力。FFRT 是一种基于任务的并发运行时库，根据任务依赖关系自动调度任务，开发者无需手动管理线程。覆盖以下功能域：

- **任务管理**：任务提交（submit/submit_h）、任务属性配置（QoS/延迟/栈大小/优先级）、数据依赖与任务依赖编排、任务等待（wait/wait_deps）、任务句柄引用计数管理
- **任务队列**：串行队列与并发队列创建、队列属性配置（QoS/超时/回调/最大并发数/线程模式）、队列任务提交与取消
- **同步原语**：互斥锁（mutex/递归锁）、读写锁（rwlock）、条件变量（cond/timedwait）
- **阻塞原语**：ffrt_usleep 微秒级睡眠
- **协同原语**：ffrt_yield 主动让出 CPU
- **定时器**：单次/循环定时器，基于 QoS 的定时调度
- **事件循环**：Loop 创建与销毁、fd 事件监听（epoll）、Loop 定时器
- **纤程**：用户态轻量级线程，上下文切换

**适用版本**：API 10+（部分接口 API 18/20 新增，详见各接口说明）
**依赖库**：libffrt.z.so
**系统权限**：SystemCapability.Resourceschedule.Ffrt.Core

## 使用场景

### 触发词
- "FFRT C API"
- "ffrt_submit_base" / "ffrt_submit_f" / "ffrt_submit_h_base" / "ffrt_submit_h_f"
- "ffrt_queue" / "串行队列" / "并发队列"
- "ffrt_mutex" / "ffrt_rwlock" / "ffrt_cond"
- "ffrt_timer" / "定时器"
- "ffrt_loop" / "事件循环"
- "ffrt_fiber" / "纤程"
- "任务并发调度" / "任务依赖"
- "Function Flow Runtime"

### 能做
- 提交普通任务并配置 QoS、延迟、栈大小等属性
- 通过数据依赖（ffrt_deps_t）编排任务间 Read-After-Write 依赖关系
- 通过任务句柄（ffrt_task_handle_t）构建任务间依赖并等待特定任务完成
- 创建串行/并发队列，向队列提交任务并管理队列生命周期
- 使用互斥锁、读写锁、条件变量保护共享资源的并发访问
- 创建单次或循环定时器，在指定时间后执行回调
- 创建事件循环（Loop），监听 fd 事件和定时器
- 初始化和切换纤程上下文
- 在任务执行过程中动态获取/修改 QoS 等级和任务 ID
- 使用 ffrt_usleep 进行微秒级阻塞睡眠
- 使用 ffrt_yield 主动让出 CPU 执行资源

### 绝不做
- 不替代 ArkTS 层的 @ohos.taskpool 或 @ohos.worker，本技能仅覆盖 Native C API
- 不处理 C++ FFRT API（ffrt::submit 等 C++ 封装），仅处理 C 接口
- 不在回调函数中调用 exit 函数（可能导致未定义行为）
- 不对已销毁的 ffrt_mutex_t / ffrt_cond_t / ffrt_rwlock_t 进行访问
- 不重复调用 ffrt_mutex_destroy / ffrt_cond_destroy / ffrt_rwlock_destroy
- 不在 ffrt_loop_epoll_ctl 的回调中调用 exit
- 不使用 PTHREAD_MUTEX_INITIALIZER / PTHREAD_COND_INITIALIZER 风格的静态初始化

### 补充
- C API 中的 mutex/cond/rwlock/task_attr/queue_attr 对象必须显式调用 init 和 destroy
- ffrt_task_handle_t（submit_h 系列返回）需要用户调用 ffrt_task_handle_destroy 显式销毁
- ffrt_queue_t 通过 ffrt_queue_create 创建后必须 ffrt_queue_destroy 销毁
- 设置 delay 属性后，任务的输入输出依赖关系不再生效
- ffrt_get_current_queue 已于 API 18 废弃，不建议使用
- ffrt_rwlockattr_t 仅支持空指针（默认模式）

## 调用规范和规则

### 输入约束
- 任务函数指针（exec/destroy）不能为 NULL（使用 submit_f 系列时 destroy 可为 NULL）
- ffrt_deps_t 的 len 字段必须与 items 数组实际长度一致
- ffrt_mutexattr_settype 的 type 仅支持 ffrt_mutex_normal(0) 和 ffrt_mutex_recursive(2)
- ffrt_rwlock_init 的 attr 参数必须为 NULL（仅支持默认模式）
- ffrt_fiber_init 的 stack_size 建议设为 4KB 或以上（不同平台最小值有差异）
- ffrt_timer_start 的 timeout 单位为毫秒
- ffrt_task_attr_set_delay 的 delay_us 单位为微秒
- ffrt_usleep 的 usec 单位为微秒

### 执行约束
- 所有需要显式销毁的对象（task_attr/mutexattr/mutex/rwlock/cond/queue_attr/queue/loop/task_handle）必须在生命周期结束时销毁
- 对同一对象仅能调用一次 destroy，重复 destroy 行为未定义
- ffrt_mutex_init 后、ffrt_mutex_destroy 前必须调用 ffrt_mutexattr_destroy
- ffrt_submit_h_base/ffrt_submit_h_f 返回的 task_handle 必须调用 ffrt_task_handle_destroy 销毁
- ffrt_loop_run 为阻塞调用，应在独立线程中执行
- ffrt_timer_stop 为阻塞接口，避免在回调函数内调用

### 内容约束
- 禁止在回调函数（timer_cb/poller_cb/queue 超时回调）中调用 exit
- 禁止使用未初始化的 ffrt_mutex_t/ffrt_cond_t/ffrt_rwlock_t（不支持静态初始化）
- 禁止在 ffrt_mutex_destroy 之后访问该 mutex
- 禁止对同一 ffrt_rwlock_t 重复调用 ffrt_rwlock_destroy
- 禁止在任务函数中使用裸指针操作共享数据而不加锁保护

### 降级约束
- mutex/cond/rwlock 传入 NULL 指针时返回 ffrt_error_inval，不会崩溃
- ffrt_queue_create 失败返回 NULL，调用方需检查返回值
- ffrt_loop_create 失败返回 NULL，调用方需检查返回值
- ffrt_fiber_init 的 stack_size 不满足最小限制时返回 ffrt_error
- ffrt_task_attr_init 失败返回 -1，调用方需检查返回值
- ffrt_queue_attr_init 失败返回非零值，调用方需检查返回值

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认目标 HarmonyOS API 版本 >= 10（部分接口需要 API 18 或 20）
2. 确认工程已链接 libffrt.z.so 库
3. 确认已包含对应头文件

**头文件包含**：
```c
#include "ffrt/task.h"              // 任务管理
#include "ffrt/queue.h"             // 队列管理
#include "ffrt/mutex.h"             // 互斥锁
#include "ffrt/shared_mutex.h"      // 读写锁
#include "ffrt/condition_variable.h" // 条件变量
#include "ffrt/sleep.h"             // 睡眠/让出
#include "ffrt/timer.h"             // 定时器
#include "ffrt/loop.h"              // 事件循环
#include "ffrt/fiber.h"             // 纤程
#include "ffrt/type_def.h"          // 通用类型定义
```

**CMake 配置**：
```cmake
find_library(ffrt_lib libffrt.z.so)
target_link_libraries(your_target ${ffrt_lib})
```

### 步骤2：提交普通任务

**基础任务提交**（使用 ffrt_submit_f 简化接口）：
```c
#include <stdio.h>
#include "ffrt/task.h"

void my_task(void* arg)
{
    int* value = (int*)arg;
    *value += 1;
}

int main(void)
{
    int result = 0;
    ffrt_submit_f(my_task, &result, NULL, NULL, NULL);
    ffrt_wait();
    printf("result = %d\n", result); // 输出 1
    return 0;
}
```

**带属性的任务提交**（使用 ffrt_submit_base）：
```c
#include <stdio.h>
#include "ffrt/task.h"

void task_exec(void* data) { (void)data; }
void task_destroy(void* data) { (void)data; }

int main(void)
{
    ffrt_task_attr_t attr;
    ffrt_task_attr_init(&attr);
    ffrt_task_attr_set_name(&attr, "my_task");
    ffrt_task_attr_set_qos(&attr, ffrt_qos_background);
    ffrt_task_attr_set_delay(&attr, 1000); // 1ms 延迟
    ffrt_task_attr_set_stack_size(&attr, 2 * 1024 * 1024); // 2MB

    ffrt_function_header_t* func =
        (ffrt_function_header_t*)ffrt_alloc_auto_managed_function_storage_base(ffrt_function_kind_general);
    func->exec = task_exec;
    func->destroy = task_destroy;
    ffrt_submit_base(func, NULL, NULL, &attr);
    ffrt_wait();
    ffrt_task_attr_destroy(&attr);
    return 0;
}
```

### 步骤3：数据依赖编排

**使用 ffrt_deps_t 构建 Read-After-Write 依赖**：
```c
#include <stdio.h>
#include "ffrt/task.h"

void write_x(void* arg) { *(int*)arg = 42; }
void read_x(void* arg) { printf("x = %d\n", *(int*)arg); }

int main(void)
{
    int x = 0;

    ffrt_dependence_t dep_x[1];
    dep_x[0].type = ffrt_dependence_data;
    dep_x[0].ptr = &x;
    ffrt_deps_t deps_x = { .len = 1, .items = dep_x };

    // 提交写任务：输出依赖 &x
    ffrt_submit_f(write_x, &x, NULL, &deps_x, NULL);
    // 提交读任务：输入依赖 &x（等待写任务完成）
    ffrt_submit_f(read_x, &x, &deps_x, NULL, NULL);
    ffrt_wait();
    return 0;
}
```

### 步骤4：任务句柄与等待

**使用 ffrt_submit_h_f 获取任务句柄并等待**：
```c
#include <stdio.h>
#include "ffrt/task.h"

void worker(void* arg) { *(int*)arg += 10; }

int main(void)
{
    int result = 0;
    ffrt_task_handle_t handle = ffrt_submit_h_f(worker, &result, NULL, NULL, NULL);

    // 构建任务依赖并等待
    ffrt_dependence_t dep[1];
    dep[0].type = ffrt_dependence_task;
    dep[0].ptr = handle;
    ffrt_deps_t deps = { .len = 1, .items = dep };
    ffrt_wait_deps(&deps);

    printf("result = %d\n", result); // 输出 10
    ffrt_task_handle_destroy(handle); // 必须销毁
    return 0;
}
```

### 步骤5：队列任务

**串行队列创建与任务提交**：
```c
#include <stdio.h>
#include "ffrt/queue.h"
#include "ffrt/task.h"

void queue_task(void* arg) { *(int*)arg += 1; }

int main(void)
{
    ffrt_queue_attr_t attr;
    ffrt_queue_attr_init(&attr);
    ffrt_queue_attr_set_qos(&attr, ffrt_qos_utility);
    ffrt_queue_attr_set_timeout(&attr, 10000);

    ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_serial, "my_queue", &attr);
    int result = 0;

    // 提交任务并获取句柄
    ffrt_task_handle_t h = ffrt_queue_submit_h_f(queue, queue_task, &result, NULL);
    ffrt_queue_wait(h);
    ffrt_task_handle_destroy(h);

    ffrt_queue_attr_destroy(&attr);
    ffrt_queue_destroy(queue);
    printf("result = %d\n", result);
    return 0;
}
```

### 步骤6：同步原语

**互斥锁保护共享资源**：
```c
#include "ffrt/mutex.h"
#include "ffrt/task.h"

void worker(void* arg) {
    // arg 指向 mutex 和 counter
}

int main(void)
{
    ffrt_mutex_t lock;
    ffrt_mutex_init(&lock, NULL);
    int sum = 0;

    void safe_worker(void* arg) {
        ffrt_mutex_lock(&lock);
        sum++;
        ffrt_mutex_unlock(&lock);
    }

    for (int i = 0; i < 10; i++) {
        ffrt_submit_f(safe_worker, NULL, NULL, NULL, NULL);
    }
    ffrt_wait();

    ffrt_mutex_destroy(&lock);
    printf("sum = %d\n", sum); // 输出 10
    return 0;
}
```

### 步骤7：错误处理

```c
// 检查初始化返回值
ffrt_task_attr_t attr;
if (ffrt_task_attr_init(&attr) != 0) {
    printf("task_attr_init failed\n");
    return -1;
}

// 检查队列创建返回值
ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_serial, "q", &attr);
if (queue == NULL) {
    printf("queue_create failed\n");
    ffrt_task_attr_destroy(&attr);
    return -1;
}

// 检查 mutex 操作返回值
ffrt_mutex_t lock;
ffrt_mutex_init(&lock, NULL);
int ret = ffrt_mutex_trylock(&lock);
if (ret == ffrt_error_busy) {
    // 锁被占用，执行降级逻辑
} else if (ret == ffrt_error_inval) {
    // 参数无效
}
```

### 步骤8：降级处理

```c
// 队列创建失败的降级方案
ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_serial, "fallback_q", &attr);
if (queue == NULL) {
    // 降级：使用普通任务提交替代队列
    printf("queue creation failed, falling back to direct submit\n");
    ffrt_submit_f(task_func, &arg, NULL, NULL, NULL);
    ffrt_wait();
} else {
    // 正常队列流程
    ffrt_queue_submit_f(queue, task_func, &arg, NULL);
}

// 定时器启动失败的降级方案
ffrt_timer_t timer = ffrt_timer_start(ffrt_qos_default, timeout, data, cb, false);
if (timer < 0) {
    // 降级：使用 ffrt_usleep + 直接调用替代定时器
    printf("timer start failed, using sleep fallback\n");
}
```

## 错误码说明

| 错误码 | 枚举值 | 说明 | 解决方法 |
|-------|--------|------|---------|
| ffrt_success | 0 | 操作成功 | 无需处理 |
| ffrt_error | -1 | 通用错误 | 检查参数和系统状态 |
| ffrt_error_inval | EINVAL | 参数无效（如传入 NULL 指针） | 检查指针参数是否为空 |
| ffrt_error_nomem | ENOMEM | 内存不足 | 释放资源后重试或减少并发量 |
| ffrt_error_timedout | ETIMEDOUT | 操作超时（如 cond_timedwait） | 增加超时时间或检查条件是否满足 |
| ffrt_error_busy | EBUSY | 资源忙（如 trylock 时锁被占用） | 稍后重试或使用阻塞锁 |

**task_attr_init 返回值**：0 表示成功，-1 表示失败
**ffrt_this_task_update_qos 返回值**：0 表示成功，1 表示失败
**ffrt_timer_stop 返回值**：0 表示成功，-1 表示失败
**ffrt_loop_destroy 返回值**：0 表示成功，-1 表示失败
**ffrt_queue_cancel 返回值**：0 表示成功，其他值表示失败

## 编译和修复问题

### 依赖声明

**CMakeLists.txt**：
```cmake
cmake_minimum_required(VERSION 3.16)
project(ffrt_example C)

set(CMAKE_C_STANDARD 11)

find_library(ffrt_lib libffrt.z.so)

add_executable(ffrt_example main.c)
target_link_libraries(ffrt_example ${ffrt_lib})
```

**模块配置（oh-package.json5 / build-profile.json5）**：
确保 Native 模块的 CMakeLists.txt 中正确链接 libffrt.z.so。

### 环境要求
- HarmonyOS API 版本：>= 10（基础功能）
- 读写锁（ffrt_rwlock）：API >= 18
- 纤程（ffrt_fiber）：API >= 20
- ffrt_submit_f / ffrt_submit_h_f：API >= 20
- ffrt_queue_attr_set_thread_mode / get_thread_mode：API >= 20
- ffrt_loop_timer_start / stop：API >= 20
- ffrt_loop_epoll_ctl：API >= 20
- 编译器：支持 C11 标准

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: ffrt/task.h: No such file or directory
```
**解决方法**：确认 HarmonyOS NDK 已安装，并在 CMakeLists.txt 中设置正确的 include 路径：
```cmake
include_directories(${OHOS_SDK_NATIVE}/sysroot/usr/include)
```

**问题2：链接错误**
```
undefined reference to 'ffrt_submit_base'
```
**解决方法**：确认 CMakeLists.txt 中已链接 libffrt.z.so：
```cmake
target_link_libraries(your_target libffrt.z.so)
```

**问题3：nested function 警告（GCC）**
```
warning: ISO C forbids nested functions
```
**解决方法**：FFRT C API 的 submit_f 系列接受函数指针，避免在函数内部定义嵌套函数，改为在文件作用域定义任务函数。

**问题4：ffrt_function_header_t 结构体大小不匹配**
**解决方法**：使用 ffrt_alloc_auto_managed_function_storage_base 分配内存，不要手动声明 ffrt_function_header_t 变量。

## 常见问题与解决方法

### Q1：ffrt_submit_base 和 ffrt_submit_f 有什么区别？
**原因**：ffrt_submit_base 是底层接口，接受 ffrt_function_header_t* 指针；ffrt_submit_f 是简化包装，接受函数指针和参数，内部自动包装。
**解决方法**：
- 不需要 destroy 回调时使用 ffrt_submit_f
- 需要自定义 destroy 回调或携带参数/返回值时使用 ffrt_submit_base + ffrt_alloc_auto_managed_function_storage_base

### Q2：ffrt_submit_base 和 ffrt_submit_h_base 有什么区别？
**原因**：ffrt_submit_h_base 返回 ffrt_task_handle_t，可用于构建任务依赖和等待特定任务。
**解决方法**：
- 不需要后续操作任务时使用 ffrt_submit_base
- 需要等待特定任务或将其作为其他任务依赖时使用 ffrt_submit_h_base
- submit_h 系列返回的句柄必须调用 ffrt_task_handle_destroy 销毁

### Q3：设置了 delay 后数据依赖为什么失效？
**原因**：设置 ffrt_task_attr_set_delay 后，任务在延迟结束后直接调度，输入输出依赖关系不再生效。
**解决方法**：如需保留依赖关系，不要使用 delay 属性，改为在任务内部自行控制时序。

### Q4：ffrt_mutex_t 是否支持 PTHREAD_MUTEX_INITIALIZER 风格初始化？
**原因**：FFRT C API 不支持静态初始化，必须调用 ffrt_mutex_init。
**解决方法**：始终使用 ffrt_mutex_init/ffrt_mutex_destroy 管理互斥锁生命周期。

### Q5：ffrt_rwlock_init 的 attr 参数应该传什么？
**原因**：C API 中 ffrt_rwlockattr_t 仅支持默认模式。
**解决方法**：ffrt_rwlock_init 的第二个参数传 NULL（空指针）。

### Q6：ffrt_task_handle_t 需要手动销毁吗？
**原因**：C API 中 ffrt_task_handle_t 不自动管理生命周期。
**解决方法**：
- submit_h 系列返回的 handle 必须调用 ffrt_task_handle_destroy 销毁
- 使用 ffrt_task_handle_inc_ref / ffrt_task_handle_dec_ref 管理引用计数
- destroy 默认减去一个引用计数

### Q7：如何在 FFRT 任务中动态修改 QoS？
**解决方法**：在任务函数闭包内调用 ffrt_this_task_update_qos，注意该接口会使任务先挂起再恢复执行。使用 ffrt_this_task_get_qos 获取当前 QoS，ffrt_this_task_get_id 获取任务 ID。

### Q8：ffrt_loop_run 为什么会阻塞？
**原因**：ffrt_loop_run 是同步阻塞调用，在 loop 中执行队列任务、监听 poller 事件和 timer 触发。
**解决方法**：在独立线程中调用 ffrt_loop_run，使用 ffrt_loop_stop 停止 loop。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "skillName": "hmos-ffrt-kit-c-api",
  "apiVersion": "10+",
  "apiUsed": [
    "ffrt_submit_base",
    "ffrt_submit_f",
    "ffrt_submit_h_base",
    "ffrt_submit_h_f",
    "ffrt_alloc_auto_managed_function_storage_base",
    "ffrt_task_attr_init/destroy",
    "ffrt_task_attr_set_name/qos/delay/stack_size",
    "ffrt_task_handle_destroy/inc_ref/dec_ref",
    "ffrt_wait",
    "ffrt_wait_deps",
    "ffrt_this_task_update_qos/get_qos/get_id",
    "ffrt_queue_create/destroy",
    "ffrt_queue_submit/submit_f/submit_h/submit_h_f",
    "ffrt_queue_wait/cancel",
    "ffrt_queue_attr_init/destroy",
    "ffrt_queue_attr_set_qos/timeout/callback/max_concurrency/thread_mode",
    "ffrt_mutex_init/destroy/lock/unlock/trylock",
    "ffrt_mutexattr_init/destroy/settype/gettype",
    "ffrt_rwlock_init/destroy/wrlock/rdlock/trywrlock/tryrdlock/unlock",
    "ffrt_cond_init/destroy/signal/broadcast/wait/timedwait",
    "ffrt_usleep",
    "ffrt_yield",
    "ffrt_timer_start/stop",
    "ffrt_loop_create/destroy/run/stop",
    "ffrt_loop_epoll_ctl",
    "ffrt_loop_timer_start/stop",
    "ffrt_fiber_init",
    "ffrt_fiber_switch"
  ]
}
```

## 参考文档

### API 开发指南
- [FFRT C API 开发指南](references/ffrt-api-guideline-c.md)

### API 参考说明

#### 模块
- [FFRT 模块概述](references/FFRT.md)

#### 头文件
- [type_def.h - 通用类型定义](references/type_def.h.md)
- [task.h - 任务管理接口](references/task.h.md)
- [queue.h - 队列接口](references/queue.h.md)
- [mutex.h - 互斥锁接口](references/mutex.h.md)
- [shared_mutex.h - 读写锁接口](references/shared_mutex.h.md)
- [condition_variable.h - 条件变量接口](references/condition_variable.h.md)
- [sleep.h - 睡眠与让出接口](references/sleep.h.md)
- [timer.h - 定时器接口](references/timer.h.md)
- [loop.h - 事件循环接口](references/loop.h.md)
- [fiber.h - 纤程接口](references/fiber.h.md)

#### 结构体
- [ffrt_function_header_t](references/ffrt_function_header_t.md)
- [ffrt_dependence_t](references/ffrt_dependence_t.md)
- [ffrt_deps_t](references/ffrt_deps_t.md)
- [ffrt_task_attr_t](references/ffrt_task_attr_t.md)
- [ffrt_task_handle_t](references/ffrt_task_handle_t.md)
- [ffrt_queue_attr_t](references/ffrt_queue_attr_t.md)
- [ffrt_queue_t](references/ffrt_queue_t.md)
- [ffrt_mutexattr_t](references/ffrt_mutexattr_t.md)
- [ffrt_mutex_t](references/ffrt_mutex_t.md)
- [ffrt_rwlockattr_t](references/ffrt_rwlockattr_t.md)
- [ffrt_rwlock_t](references/ffrt_rwlock_t.md)
- [ffrt_condattr_t](references/ffrt_condattr_t.md)
- [ffrt_cond_t](references/ffrt_cond_t.md)
- [ffrt_loop_t](references/ffrt_loop_t.md)
- [ffrt_fiber_t](references/ffrt_fiber_t.md)

## 完整示例代码

- [任务管理示例](assets/ffrt_task_management_example.c) - 任务提交、属性配置、数据依赖、任务句柄、QoS 动态调整
- [队列示例](assets/ffrt_queue_example.c) - 串行/并发队列创建、任务提交与取消、线程模式
- [同步原语示例](assets/ffrt_sync_primitives_example.c) - 互斥锁、读写锁、条件变量
- [定时器与事件循环示例](assets/ffrt_timer_loop_example.c) - 单次/循环定时器、Loop 创建与定时器集成
- [纤程示例](assets/ffrt_fiber_example.c) - 纤程初始化与最小栈大小
- [CMake 构建配置](assets/CMakeLists.txt) - 示例代码的编译配置
