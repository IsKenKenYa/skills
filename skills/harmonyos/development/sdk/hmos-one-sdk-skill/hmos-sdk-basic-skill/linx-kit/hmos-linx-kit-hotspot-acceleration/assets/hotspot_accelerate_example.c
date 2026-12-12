/*
 * hotspot_accelerate_example.c
 *
 * Linx Kit 热点加速功能完整示例
 *
 * 功能：演示如何使用 HMS_LINX_HotspotAccelerate* 系列API
 *       对帧粒度周期性热点流程进行加速优化
 *
 * 依赖：liblinx.so (LinxKit)
 * 系统能力：SystemCapability.Commonlibrary.Linx
 * 起始版本：26.0.0
 */

#include "LinxKit/linx_hotspot.h"
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <pthread.h>
#include <unistd.h>

/* 日志标签 */
#define LOG_TAG "hotspot_accelerate_demo"
#define FRAME_COUNT 10
#define MAX_RETRY 3

/* 全局上下文索引，初始为0，由API自动分配 */
static uint32_t g_ctx = 0;

/* 简单日志宏（生产环境请使用 OH_LOG_Print） */
#define LOGI(fmt, ...) printf("[I][%s] " fmt "\n", LOG_TAG, ##__VA_ARGS__)
#define LOGE(fmt, ...) fprintf(stderr, "[E][%s] " fmt "\n", LOG_TAG, ##__VA_ARGS__)

/*
 * 初始化热点加速模块
 *
 * 返回值：
 *   0  - 成功
 *   -1 - 失败
 */
static int32_t init_hotspot_accelerate(void)
{
    int32_t ret = HMS_LINX_HotspotAccelerateInit();
    if (ret != 0) {
        LOGE("HMS_LINX_HotspotAccelerateInit failed, ret=%d", ret);
        if (ret == 801) {
            LOGE("Device does not support this API (801)");
        }
        return -1;
    }
    LOGI("HMS_LINX_HotspotAccelerateInit success");
    return 0;
}

/*
 * 模拟帧粒度周期性热点流程
 *
 * 在热点流程入口调用 Begin，出口调用 End
 * 每一帧都会记录运行行为，下一帧进行重放加速
 */
static void run_hotspot_frame(uint32_t frame_id)
{
    int32_t ret;
    uint32_t retry = 0;

    /* 热点流程入口：开始热点加速 */
    while (retry < MAX_RETRY) {
        uint32_t ctx = g_ctx;
        ret = HMS_LINX_HotspotAccelerateBegin(&ctx);
        if (ret == 0) {
            g_ctx = ctx;
            break;
        }
        if (ret == 501) {
            LOGE("Frame %u: resource occupied, retrying...", frame_id);
            usleep(1000);
            retry++;
            continue;
        }
        LOGE("Frame %u: HMS_LINX_HotspotAccelerateBegin failed, ret=%d", frame_id, ret);
        return;
    }

    if (retry >= MAX_RETRY) {
        LOGE("Frame %u: begin retry exhausted, skip acceleration", frame_id);
        return;
    }

    /*
     * ===== 热点流程主体 =====
     * 此处放置需要加速的周期性热点代码
     * 例如：渲染管线的关键路径、逻辑线程的帧处理等
     */
    LOGI("Frame %u: hotspot processing with ctx=%u", frame_id, g_ctx);

    /* 模拟热点计算负载 */
    volatile uint32_t sum = 0;
    for (uint32_t i = 0; i < 100000; i++) {
        sum += i;
    }

    /* 热点流程出口：停止热点加速，释放资源 */
    ret = HMS_LINX_HotspotAccelerateEnd(g_ctx);
    if (ret != 0) {
        LOGE("Frame %u: HMS_LINX_HotspotAccelerateEnd failed, ret=%d", frame_id, ret);
    } else {
        LOGI("Frame %u: hotspot accelerate end success", frame_id);
    }
}

/*
 * 线程入口函数
 */
static void *hotspot_thread(void *arg)
{
    uint32_t thread_id = (uint32_t)(uintptr_t)arg;

    LOGI("Thread %u started", thread_id);

    for (uint32_t i = 0; i < FRAME_COUNT; i++) {
        run_hotspot_frame(i);
        usleep(16000); /* 模拟约60fps的帧间隔 */
    }

    LOGI("Thread %u finished", thread_id);
    return NULL;
}

/*
 * 主函数：演示多线程热点加速
 *
 * 流程：
 *   1. 初始化热点加速模块
 *   2. 创建多个线程，每个线程独立使用热点加速
 *   3. 等待所有线程完成
 */
int main(void)
{
    int32_t ret;
    pthread_t threads[2];

    LOGI("=== Linx Kit Hotspot Accelerate Demo ===");

    /* 步骤1：初始化热点加速模块 */
    ret = init_hotspot_accelerate();
    if (ret != 0) {
        LOGE("Init failed, exit");
        return ret;
    }

    /* 步骤2：创建线程模拟逻辑线程和渲染线程 */
    for (int i = 0; i < 2; i++) {
        ret = pthread_create(&threads[i], NULL, hotspot_thread, (void *)(uintptr_t)i);
        if (ret != 0) {
            LOGE("pthread_create failed for thread %d, ret=%d", i, ret);
            return ret;
        }
    }

    /* 步骤3：等待所有线程完成 */
    for (int i = 0; i < 2; i++) {
        pthread_join(threads[i], NULL);
    }

    LOGI("=== Demo finished ===");
    return 0;
}
