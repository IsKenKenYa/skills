---
name: hmos-kernel-enhance-kit-purgeable-memory-guidelines
description: 管理Purgeable内存对象+支持创建/读写/销毁操作+Native C API+适用于4KB以上可重建内存场景
---

# Purgeable内存管理技能

## 功能描述

HarmonyOS Purgeable Memory是可随时丢弃的内存机制，用于存放大块(至少4KB)且易重建的数据。系统内存压力大时优先回收，访问时重新构建。本技能通过Native C API提供PurgeableMemory对象的创建、读写访问、销毁等完整生命周期管理，支持内存重建函数和扩展修改函数。

核心特性：
- 内存自动回收：系统低内存时自动释放，无需手动干预
- 数据重建机制：提供ModifyFunc回调，内存清除后自动重建
- 读写访问保护：BeginRead/EndRead、BeginWrite/EndWrite引用计数机制
- 内存大小查询：ContentSize实时获取内存对象大小

适用场景：
- 大块可重建数据(≥4KB)
- 图片缓存、计算结果缓存
- 内存压力敏感场景
- Native层内存优化

## 使用场景

### 触发词
- "创建Purgeable内存"
- "管理可丢弃内存"
- "PurgeableMemory对象"
- "内存回收机制"
- "大块内存缓存"
- "Native内存优化"

### 能做
- 创建和销毁PurgeableMemory对象
- 配置内存重建函数(ModifyFunc)
- 读写访问内存数据(引用计数机制)
- 扩展内存修改规则(AppendModify)
- 获取内存内容和大小信息
- 处理内存回收后的自动重建

### 绝不做
- 不用于小块内存(<4KB)
- 不用于不可重建数据
- 不替代普通内存分配(malloc/new)
- 不在ArkTS层直接调用(Native API)
- 不用于持久化存储场景

### 补充
- 最低内存大小：4KB(系统要求)
- 库依赖：libpurgeable_memory_ndk.z.so
- 系统能力：SystemCapability.Kernel.Memory
- API版本：HarmonyOS API 10+
- 语言支持：C/C++ Native层

## 调用规范和规则

### 输入约束
- 内存大小：≥4KB (4096字节)
- 数据类型：可重建数据
- 重建函数：必须提供ModifyFunc
- 函数参数：自定义参数结构体

### 执行约束
- 引用计数：必须配对调用BeginRead/EndRead或BeginWrite/EndWrite
- 最大访问时长：避免长时间持有引用
- 重建函数耗时：<5秒(建议值)
- 并发访问：单线程访问，不支持多线程并发

### 内容约束
- 禁止空指针：purgObj不能为NULL
- 禁止越界访问：只访问ContentSize范围内的数据
- 禁止UAF：Destroy后必须置空指针
- 禁止在BeginRead期间修改数据

### 降级约束
- 创建失败：返回NULL，使用普通内存替代
- 重建失败：BeginRead/BeginWrite返回false，降级为重新创建对象
- 内存不足：系统自动回收，无需手动干预

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认内存大小≥4KB
2. 定义重建函数和参数结构体
3. 确认数据可重建特性
4. 验证运行环境(HarmonyOS API 10+)

**参数准备**：
```c
// 定义重建函数参数结构体
struct ParaData {
    int start;
    int end;
};

// 定义重建函数
bool FactorialFunc(void* data, size_t size, void* param) {
    bool ret = true;
    ParaData* pdata = (ParaData*)param;
    int* oriData = (int*)data;
    int i = pdata->start;
    while (i < pdata->end) {
        *oriData *= i;
        i++;
    }
    return ret;
}

// 定义扩展修改参数结构体
struct AppendParaData {
    int newPara;
};

// 定义扩展修改函数
bool AddFunc(void* data, size_t size, void* param) {
    bool ret = true;
    int* oriDatap = (int*)data;
    AppendParaData* apData = (AppendParaData*)param;
    *oriDatap += apData->newPara;
    return ret;
}
```

### 步骤2：创建PurgeableMemory对象

**示例代码**：
```c
#include <purgeable_memory/purgeable_memory.h>

// 定义内存大小(4MB示例)
#define DATASIZE (4 * 1024 * 1024)

// 创建PurgeableMemory对象
OH_PurgeableMemory* createPurgeableMemory() {
    // 准备重建函数参数
    struct ParaData pdata = {1, 2};
    
    // 创建对象
    OH_PurgeableMemory* pPurgmem = OH_PurgeableMemory_Create(
        DATASIZE,           // 内存大小
        FactorialFunc,      // 重建函数
        &pdata              // 函数参数
    );
    
    if (pPurgmem == NULL) {
        printf("创建PurgeableMemory对象失败\n");
        return NULL;
    }
    
    printf("创建PurgeableMemory对象成功，大小：%zu字节\n", DATASIZE);
    return pPurgmem;
}
```

### 步骤3：读访问PurgeableMemory对象

**示例代码**：
```c
// 业务定义对象类型
typedef struct {
    int value;
    char data[100];
} ReqObj;

// 读取内存内容
void readPurgeableMemory(OH_PurgeableMemory* pPurgmem) {
    if (pPurgmem == NULL) {
        printf("错误：purgObj为NULL\n");
        return;
    }
    
    // 开始读访问(引用计数+1)
    if (OH_PurgeableMemory_BeginRead(pPurgmem)) {
        // 获取内存大小
        size_t size = OH_PurgeableMemory_ContentSize(pPurgmem);
        printf("内存大小：%zu字节\n", size);
        
        // 获取内存内容
        ReqObj* pReqObj = (ReqObj*)OH_PurgeableMemory_GetContent(pPurgmem);
        if (pReqObj != NULL) {
            printf("读取数据成功：value=%d\n", pReqObj->value);
        }
        
        // 结束读访问(引用计数-1，允许系统回收)
        OH_PurgeableMemory_EndRead(pPurgmem);
    } else {
        printf("读访问失败，内存重建失败\n");
    }
}
```

### 步骤4：写访问PurgeableMemory对象

**示例代码**：
```c
// 修改内存内容
void writePurgeableMemory(OH_PurgeableMemory* pPurgmem) {
    if (pPurgmem == NULL) {
        printf("错误：purgObj为NULL\n");
        return;
    }
    
    // 开始写访问(引用计数+1)
    if (OH_PurgeableMemory_BeginWrite(pPurgmem)) {
        // 获取内存内容
        ReqObj* pReqObj = (ReqObj*)OH_PurgeableMemory_GetContent(pPurgmem);
        if (pReqObj != NULL) {
            // 修改数据
            pReqObj->value = 100;
            printf("写入数据：value=%d\n", pReqObj->value);
        }
        
        // 添加扩展修改函数
        struct AppendParaData apdata = {1};
        if (OH_PurgeableMemory_AppendModify(pPurgmem, AddFunc, &apdata)) {
            printf("扩展修改规则成功\n");
        }
        
        // 结束写访问(引用计数-1，允许系统回收)
        OH_PurgeableMemory_EndWrite(pPurgmem);
    } else {
        printf("写访问失败，内存重建失败\n");
    }
}
```

### 步骤5：销毁PurgeableMemory对象

**示例代码**：
```c
// 销毁对象并防止UAF
void destroyPurgeableMemory(OH_PurgeableMemory** pPurgmem) {
    if (pPurgmem == NULL || *pPurgmem == NULL) {
        return;
    }
    
    // 销毁对象
    if (OH_PurgeableMemory_Destroy(*pPurgmem)) {
        printf("销毁PurgeableMemory对象成功\n");
    } else {
        printf("销毁PurgeableMemory对象失败\n");
    }
    
    // 置空指针防止Use-After-Free
    *pPurgmem = NULL;
}
```

### 步骤6：完整使用示例

**完整代码**：
```c
#include <purgeable_memory/purgeable_memory.h>
#include <stdio.h>
#include <stdlib.h>

// 定义参数结构体
struct ParaData {
    int start;
    int end;
};

struct AppendParaData {
    int newPara;
};

// 重建函数
bool FactorialFunc(void* data, size_t size, void* param) {
    ParaData* pdata = (ParaData*)param;
    int* oriData = (int*)data;
    for (int i = pdata->start; i < pdata->end; i++) {
        *oriData *= i;
    }
    return true;
}

// 扩展修改函数
bool AddFunc(void* data, size_t size, void* param) {
    int* oriDatap = (int*)data;
    AppendParaData* apData = (AppendParaData*)param;
    *oriDatap += apData->newPara;
    return true;
}

int main() {
    // 创建对象
    struct ParaData pdata = {1, 2};
    OH_PurgeableMemory* pPurgmem = OH_PurgeableMemory_Create(
        4 * 1024 * 1024, FactorialFunc, &pdata
    );
    
    if (pPurgmem == NULL) {
        printf("创建失败\n");
        return -1;
    }
    
    // 读访问
    if (OH_PurgeableMemory_BeginRead(pPurgmem)) {
        int* data = (int*)OH_PurgeableMemory_GetContent(pPurgmem);
        size_t size = OH_PurgeableMemory_ContentSize(pPurgmem);
        printf("读取：size=%zu, data=%d\n", size, *data);
        OH_PurgeableMemory_EndRead(pPurgmem);
    }
    
    // 写访问
    if (OH_PurgeableMemory_BeginWrite(pPurgmem)) {
        int* data = (int*)OH_PurgeableMemory_GetContent(pPurgmem);
        *data = 100;
        struct AppendParaData apdata = {1};
        OH_PurgeableMemory_AppendModify(pPurgmem, AddFunc, &apdata);
        OH_PurgeableMemory_EndWrite(pPurgmem);
    }
    
    // 销毁对象
    OH_PurgeableMemory_Destroy(pPurgmem);
    pPurgmem = NULL;
    
    return 0;
}
```

### 步骤7：错误处理

**错误处理代码**：
```c
// 完整错误处理示例
void handlePurgeableMemoryErrors(OH_PurgeableMemory* pPurgmem) {
    // 1. NULL指针检查
    if (pPurgmem == NULL) {
        printf("错误：对象指针为NULL\n");
        return;
    }
    
    // 2. 创建失败处理
    OH_PurgeableMemory* newObj = OH_PurgeableMemory_Create(1024, NULL, NULL);
    if (newObj == NULL) {
        printf("创建失败，降级为普通内存\n");
        void* normalMem = malloc(1024);
        if (normalMem != NULL) {
            // 使用普通内存
            free(normalMem);
        }
        return;
    }
    
    // 3. 读访问失败处理
    if (!OH_PurgeableMemory_BeginRead(pPurgmem)) {
        printf("读访问失败，内存重建失败\n");
        // 降级：重新创建对象
        OH_PurgeableMemory_Destroy(pPurgmem);
        pPurgmem = OH_PurgeableMemory_Create(
            4 * 1024 * 1024, FactorialFunc, &pdata
        );
        if (pPurgmem == NULL) {
            printf("重建对象失败\n");
            return;
        }
    }
    
    // 4. 销毁失败处理
    if (!OH_PurgeableMemory_Destroy(pPurgmem)) {
        printf("销毁失败，强制置空指针\n");
        pPurgmem = NULL;
    }
}
```

## 错误码说明

PurgeableMemory API通过返回值表示成功/失败，不使用错误码机制：

| API返回值 | 说明 | 解决方法 |
|----------|------|---------|
| NULL | OH_PurgeableMemory_Create创建失败 | 检查参数有效性，降级为普通内存 |
| false | OH_PurgeableMemory_BeginRead读访问失败 | 内存重建失败，重新创建对象 |
| false | OH_PurgeableMemory_BeginWrite写访问失败 | 内存重建失败，重新创建对象 |
| false | OH_PurgeableMemory_Destroy销毁失败 | 对象已销毁或NULL，强制置空指针 |
| false | OH_PurgeableMemory_AppendModify追加失败 | 检查函数指针和参数有效性 |
| NULL | OH_PurgeableMemory_GetContent返回NULL | 对象为NULL或未调用BeginRead/BeginWrite |
| 0 | OH_PurgeableMemory_ContentSize返回0 | 对象为NULL |

## 编译和修复问题

### 依赖声明

**CMake配置**：
```cmake
# CMakeLists.txt
cmake_minimum_required(VERSION 3.4.1)
project(purgeable_memory_example)

# 添加PurgeableMemory库依赖
target_link_libraries(${PROJECT_NAME} 
    libpurgeable_memory_ndk.z.so
)
```

**头文件引用**：
```c
#include <purgeable_memory/purgeable_memory.h>
```

### 环境要求
- HarmonyOS SDK：API 10及以上
- 开发环境：DevEco Studio 3.1+
- 目标设备：支持SystemCapability.Kernel.Memory
- 编译工具：Native C/C++编译器

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: purgeable_memory/purgeable_memory.h: No such file or directory
```
**解决方法**：
- 检查HarmonyOS SDK安装路径
- 确认API版本≥10
- 添加SDK头文件路径到编译配置

**问题2：链接库失败**
```
undefined reference to 'OH_PurgeableMemory_Create'
```
**解决方法**：
- 添加库依赖：libpurgeable_memory_ndk.z.so
- 检查CMakeLists.txt链接配置
- 确认库文件存在于SDK路径

**问题3：运行时崩溃**
```
Segmentation fault when accessing memory
```
**解决方法**：
- 检查对象是否为NULL
- 确认调用BeginRead/BeginWrite保护
- 验证内存访问范围≤ContentSize

## 常见问题与解决方法

### Q1：创建对象返回NULL
**原因**：
- 内存大小<4KB
- 系统内存不足
- 参数无效

**解决方法**：
- 确认内存大小≥4KB
- 检查系统内存状态
- 验证重建函数指针有效
- 降级为普通内存分配

### Q2：BeginRead返回false
**原因**：
- 对象已被系统回收
- 重建函数执行失败
- 对象指针为NULL

**解决方法**：
- 检查重建函数实现
- 验证重建参数有效性
- 重新创建PurgeableMemory对象
- 检查重建函数返回值

### Q3：内存数据丢失
**原因**：
- 系统内存压力回收
- 未调用BeginRead/BeginWrite保护
- EndRead/EndWrite后立即回收

**解决方法**：
- 在BeginRead/BeginWrite期间访问数据
- 缩短访问时长，减少持有时间
- 配置可靠的重建函数
- 预期数据可能被回收的特性

### Q4：Destroy后访问崩溃(UAF)
**原因**：
- Destroy后未置空指针
- 保存了旧指针副本
- 多线程并发访问

**解决方法**：
- Destroy后立即置空指针：`pPurgmem = NULL`
- 使用二级指针传递对象
- 单线程访问，避免并发

### Q5：扩展修改函数无效
**原因**：
- AppendModify调用时机错误
- 函数参数不匹配
- 未在BeginWrite期间调用

**解决方法**：
- 在BeginWrite期间调用AppendModify
- 检查ModifyFunc参数类型匹配
- 确认返回值为true

### Q6：性能优化建议
**优化方法**：
- 重建函数耗时<5秒
- 减少BeginRead/EndRead频率
- 合理设置内存大小(4KB~10MB)
- 避免长时间持有引用计数
- 批量读写替代频繁单次访问

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "purgeable_memory_management",
  "objectSize": "4MB",
  "apiUsed": [
    "OH_PurgeableMemory_Create",
    "OH_PurgeableMemory_BeginRead",
    "OH_PurgeableMemory_GetContent",
    "OH_PurgeableMemory_ContentSize",
    "OH_PurgeableMemory_EndRead",
    "OH_PurgeableMemory_BeginWrite",
    "OH_PurgeableMemory_AppendModify",
    "OH_PurgeableMemory_EndWrite",
    "OH_PurgeableMemory_Destroy"
  ],
  "memoryReclaimed": false,
  "timestamp": "2026-07-03T19:41:00Z"
}
```

## 参考文档

- [Purgeable内存开发指导](references/purgeable-memory-guidelines.md)
- [Purgeable Memory API参考](references/capi-purgeable-memory-h.md)
- [OH_PurgeableMemory结构体](references/capi-memory-purgmem.md)

## 完整示例代码

- [C完整示例](assets/example_purgeable_memory.c)
- [CMake配置示例](assets/CMakeLists.txt)
- [参数结构体示例](assets/para_struct.h)
