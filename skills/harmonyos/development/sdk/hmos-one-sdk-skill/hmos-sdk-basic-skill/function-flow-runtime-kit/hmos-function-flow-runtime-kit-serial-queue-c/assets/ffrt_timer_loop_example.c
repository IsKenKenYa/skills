#include <stdio.h>
#include <unistd.h>
#include <pthread.h>
#include <sys/epoll.h>
#include <sys/eventfd.h>
#include "ffrt/timer.h"
#include "ffrt/loop.h"
#include "ffrt/queue.h"
#include "ffrt/sleep.h"
#include "ffrt/task.h"

// 单次定时器示例：定时器到期后执行一次回调
static void demo_single_timer(void)
{
    static int x = 0;
    void timer_cb(void* data)
    {
        (*(int*)data) += 1;
    }

    uint64_t timeout = 200;
    // 启动定时器，timeout单位为毫秒，repeat为false表示只执行一次
    ffrt_timer_t handle = ffrt_timer_start(ffrt_qos_default, timeout, &x, timer_cb, false);
    usleep(300000);
    // 停止定时器，为阻塞接口，避免在回调函数内调用
    ffrt_timer_stop(ffrt_qos_default, handle);
    printf("single timer: x = %d (expected 1)\n", x);
}

// 循环定时器示例：每隔指定时间重复执行回调
static void demo_repeat_timer(void)
{
    static int y = 0;
    void timer_cb(void* data)
    {
        (*(int*)data) += 1;
    }

    uint64_t timeout = 200;
    // 启动循环定时器，repeat为true表示重复执行
    ffrt_timer_t handle = ffrt_timer_start(ffrt_qos_default, timeout, &y, timer_cb, true);
    usleep(500000);
    // 取消循环定时器
    ffrt_timer_stop(ffrt_qos_default, handle);
    printf("repeat timer: y = %d (expected 2)\n", y);
}

// loop运行线程函数，ffrt_loop_run为同步阻塞调用
static void* loop_thread_func(void* p)
{
    int ret = ffrt_loop_run(p);
    printf("loop run returned: %d\n", ret);
    return NULL;
}

// 事件循环基础示例：创建loop并绑定并发队列，在独立线程中运行
static void demo_loop_basic(void)
{
    ffrt_queue_attr_t queue_attr;
    ffrt_queue_attr_init(&queue_attr);
    // 创建并发队列，loop需绑定一个并发队列使用
    ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_concurrent, "loop_queue", &queue_attr);
    if (queue == NULL) {
        printf("queue create failed\n");
        ffrt_queue_attr_destroy(&queue_attr);
        return;
    }

    // 创建loop，需绑定一个并发队列存储任务
    ffrt_loop_t loop = ffrt_loop_create(queue);
    if (loop == NULL) {
        printf("loop create failed\n");
        ffrt_queue_destroy(queue);
        ffrt_queue_attr_destroy(&queue_attr);
        return;
    }

    pthread_t thread;
    // 在独立线程中执行loop，loop_run会阻塞该线程
    int ret = pthread_create(&thread, NULL, loop_thread_func, loop);
    if (ret != 0) {
        printf("pthread_create failed\n");
        ffrt_loop_destroy(loop);
        ffrt_queue_destroy(queue);
        ffrt_queue_attr_destroy(&queue_attr);
        return;
    }

    usleep(100000);
    // 停止loop，使执行loop的线程退出循环
    ffrt_loop_stop(loop);
    pthread_join(thread, NULL);
    // 销毁loop，同时和队列解除绑定
    ffrt_loop_destroy(loop);
    ffrt_queue_attr_destroy(&queue_attr);
    ffrt_queue_destroy(queue);
    printf("loop basic demo done\n");
}

// loop与定时器集成示例：在loop上启动定时器
static void demo_loop_with_timer(void)
{
    ffrt_queue_attr_t queue_attr;
    ffrt_queue_attr_init(&queue_attr);
    ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_concurrent, "loop_timer_queue", &queue_attr);

    ffrt_loop_t loop = ffrt_loop_create(queue);

    static int counter = 0;
    void timer_cb(void* data)
    {
        (*(int*)data) += 1;
    }

    // 在loop上启动定时器，用法和ffrt_timer_start一致，回调执行在loop线程上(从API version 20开始支持)
    ffrt_timer_t timer_handle = ffrt_loop_timer_start(loop, 50, &counter, timer_cb, false);

    pthread_t thread;
    pthread_create(&thread, NULL, loop_thread_func, loop);
    usleep(200000);

    // 取消loop上的定时器
    ffrt_loop_timer_stop(loop, timer_handle);
    ffrt_loop_stop(loop);
    pthread_join(thread, NULL);
    ffrt_loop_destroy(loop);
    ffrt_queue_attr_destroy(&queue_attr);
    ffrt_queue_destroy(queue);
    printf("loop timer: counter = %d\n", counter);
}

int main(void)
{
    printf("=== FFRT Timer & Loop Demo ===\n");
    demo_single_timer();
    demo_repeat_timer();
    demo_loop_basic();
    demo_loop_with_timer();
    printf("=== All timer/loop demos completed ===\n");
    return 0;
}
