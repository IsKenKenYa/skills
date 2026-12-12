/**
 * Purgeable Memory完整示例代码
 * 功能：演示PurgeableMemory对象的创建、读写访问、销毁等完整生命周期
 * 环境：HarmonyOS API 10+
 */

#include <purgeable_memory/purgeable_memory.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define DATASIZE (4 * 1024 * 1024)

struct ParaData {
    int start;
    int end;
};

struct AppendParaData {
    int newPara;
};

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

bool AddFunc(void* data, size_t size, void* param) {
    bool ret = true;
    int* oriDatap = (int*)data;
    AppendParaData* apData = (AppendParaData*)param;
    *oriDatap += apData->newPara;
    return ret;
}

OH_PurgeableMemory* createPurgeableMemory(size_t size) {
    if (size < 4096) {
        printf("错误：内存大小必须≥4KB\n");
        return NULL;
    }
    
    struct ParaData pdata = {1, 2};
    OH_PurgeableMemory* pPurgmem = OH_PurgeableMemory_Create(size, FactorialFunc, &pdata);
    
    if (pPurgmem == NULL) {
        printf("创建失败，降级为普通内存\n");
        void* normalMem = malloc(size);
        if (normalMem != NULL) {
            memset(normalMem, 0, size);
            printf("使用普通内存：%zu字节\n", size);
            free(normalMem);
        }
        return NULL;
    }
    
    printf("创建成功：%zu字节\n", size);
    return pPurgmem;
}

void readPurgeableMemory(OH_PurgeableMemory* pPurgmem) {
    if (pPurgmem == NULL) {
        printf("错误：对象为NULL\n");
        return;
    }
    
    if (OH_PurgeableMemory_BeginRead(pPurgmem)) {
        size_t size = OH_PurgeableMemory_ContentSize(pPurgmem);
        void* content = OH_PurgeableMemory_GetContent(pPurgmem);
        
        if (content != NULL) {
            int* data = (int*)content;
            printf("读取成功：size=%zu, value=%d\n", size, *data);
        }
        
        OH_PurgeableMemory_EndRead(pPurgmem);
    } else {
        printf("读访问失败，内存重建失败\n");
    }
}

void writePurgeableMemory(OH_PurgeableMemory* pPurgmem) {
    if (pPurgmem == NULL) {
        printf("错误：对象为NULL\n");
        return;
    }
    
    if (OH_PurgeableMemory_BeginWrite(pPurgmem)) {
        void* content = OH_PurgeableMemory_GetContent(pPurgmem);
        
        if (content != NULL) {
            int* data = (int*)content;
            *data = 100;
            printf("写入成功：value=%d\n", *data);
        }
        
        struct AppendParaData apdata = {1};
        if (OH_PurgeableMemory_AppendModify(pPurgmem, AddFunc, &apdata)) {
            printf("扩展修改成功\n");
        }
        
        OH_PurgeableMemory_EndWrite(pPurgmem);
    } else {
        printf("写访问失败，内存重建失败\n");
    }
}

void destroyPurgeableMemory(OH_PurgeableMemory** pPurgmem) {
    if (pPurgmem == NULL || *pPurgmem == NULL) {
        return;
    }
    
    if (OH_PurgeableMemory_Destroy(*pPurgmem)) {
        printf("销毁成功\n");
    } else {
        printf("销毁失败\n");
    }
    
    *pPurgmem = NULL;
}

int main() {
    printf("=== Purgeable Memory示例 ===\n\n");
    
    printf("1. 创建对象\n");
    OH_PurgeableMemory* pPurgmem = createPurgeableMemory(DATASIZE);
    if (pPurgmem == NULL) {
        return -1;
    }
    
    printf("\n2. 读访问\n");
    readPurgeableMemory(pPurgmem);
    
    printf("\n3. 写访问\n");
    writePurgeableMemory(pPurgmem);
    
    printf("\n4. 再次读访问\n");
    readPurgeableMemory(pPurgmem);
    
    printf("\n5. 销毁对象\n");
    destroyPurgeableMemory(&pPurgmem);
    
    printf("\n=== 示例完成 ===\n");
    return 0;
}