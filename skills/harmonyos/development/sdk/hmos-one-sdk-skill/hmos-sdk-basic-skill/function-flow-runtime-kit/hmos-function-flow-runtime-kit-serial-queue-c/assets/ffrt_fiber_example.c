#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "ffrt/fiber.h"

// 纤程栈大小，建议设置为4KB或以上
#define FIBER_STACK_SIZE (8 * 1024)

// 纤程入口函数
static void fiber_entry(void* arg)
{
    int* value = (int*)arg;
    printf("fiber: value before = %d\n", *value);
    *value += 100;
    printf("fiber: value after = %d\n", *value);
}

// 纤程基础示例：初始化纤程，纤程不管理内存，栈的生命周期由调用方管理
static void demo_fiber_basic(void)
{
    ffrt_fiber_t fiber;
    int value = 42;

    char* stack = (char*)malloc(FIBER_STACK_SIZE);
    if (stack == NULL) {
        printf("stack alloc failed\n");
        return;
    }

    // 初始化纤程，需传入函数指针、入参、栈空间起始地址和栈大小(从API version 20开始支持)
    // 成功返回ffrt_success，失败返回ffrt_error(常见原因是stack_size不满足最小限制)
    int ret = ffrt_fiber_init(&fiber, fiber_entry, &value, stack, FIBER_STACK_SIZE);
    if (ret != ffrt_success) {
        printf("ffrt_fiber_init failed: %d\n", ret);
        free(stack);
        return;
    }
    printf("fiber init success\n");

    free(stack);
    printf("fiber basic demo done\n");
}

// 纤程最小栈大小示例：测试4KB栈空间是否满足最小限制
static void demo_fiber_min_stack(void)
{
    ffrt_fiber_t fiber;
    int value = 0;

    char* stack = (char*)malloc(4096);
    if (stack == NULL) {
        printf("min stack alloc failed\n");
        return;
    }

    int ret = ffrt_fiber_init(&fiber, fiber_entry, &value, stack, 4096);
    if (ret == ffrt_success) {
        printf("fiber init with 4KB stack: success\n");
    } else {
        printf("fiber init with 4KB stack: failed (%d)\n", ret);
    }

    free(stack);
}

int main(void)
{
    printf("=== FFRT Fiber Demo ===\n");
    demo_fiber_basic();
    demo_fiber_min_stack();
    printf("=== All fiber demos completed ===\n");
    return 0;
}
