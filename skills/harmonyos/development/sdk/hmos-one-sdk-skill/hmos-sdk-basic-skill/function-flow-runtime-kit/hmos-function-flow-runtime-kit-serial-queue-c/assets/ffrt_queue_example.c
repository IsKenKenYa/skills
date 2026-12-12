#include <stdio.h>
#include <string.h>
#include "ffrt/queue.h"
#include "ffrt/task.h"

typedef struct {
    ffrt_function_header_t header;
    int* result;
    int increment;
} queue_task_data;

static void queue_task_exec(void* data)
{
    queue_task_data* task = (queue_task_data*)data;
    *(task->result) += task->increment;
}

static void queue_task_destroy(void* data)
{
    (void)data;
}

// 串行队列示例：创建串行队列，提交任务并等待完成
static void demo_serial_queue(void)
{
    ffrt_queue_attr_t queue_attr;
    // 初始化队列属性，必须先初始化后再设置属性
    if (ffrt_queue_attr_init(&queue_attr) != 0) {
        printf("ffrt_queue_attr_init failed\n");
        return;
    }
    // 设置队列的QoS等级
    ffrt_queue_attr_set_qos(&queue_attr, ffrt_qos_utility);
    // 设置队列的超时时间(微秒)
    ffrt_queue_attr_set_timeout(&queue_attr, 10000);

    // 创建串行队列，成功返回非空句柄，否则返回空指针
    ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_serial, "demo_serial_queue", &queue_attr);
    if (queue == NULL) {
        printf("ffrt_queue_create failed\n");
        ffrt_queue_attr_destroy(&queue_attr);
        return;
    }

    int result = 0;

    // 分配队列任务执行体，头部为ffrt_function_header_t结构体
    queue_task_data* task1 =
        (queue_task_data*)ffrt_alloc_auto_managed_function_storage_base(ffrt_function_kind_queue);
    task1->header.exec = queue_task_exec;
    task1->header.destroy = queue_task_destroy;
    task1->result = &result;
    task1->increment = 10;
    // 提交任务到队列中
    ffrt_queue_submit(queue, (ffrt_function_header_t*)task1, NULL);

    queue_task_data* task2 =
        (queue_task_data*)ffrt_alloc_auto_managed_function_storage_base(ffrt_function_kind_queue);
    task2->header.exec = queue_task_exec;
    task2->header.destroy = queue_task_destroy;
    task2->result = &result;
    task2->increment = 20;
    // 提交任务到队列中并返回任务句柄
    ffrt_task_handle_t handle = ffrt_queue_submit_h(queue, (ffrt_function_header_t*)task2, NULL);

    // 等待一个队列任务完成
    ffrt_queue_wait(handle);
    printf("serial queue result: %d\n", result);

    // 销毁任务句柄，C API的任务句柄需要用户显式销毁
    ffrt_task_handle_destroy(handle);
    // 销毁队列属性对象
    ffrt_queue_attr_destroy(&queue_attr);
    // 销毁队列，必须在进程退出前显式销毁
    ffrt_queue_destroy(queue);
}

// 并发队列示例：设置最大并发度，提交多个任务并行执行
static void demo_concurrent_queue(void)
{
    ffrt_queue_attr_t queue_attr;
    ffrt_queue_attr_init(&queue_attr);
    // 设置队列的最大并发数(仅支持并发队列)
    ffrt_queue_attr_set_max_concurrency(&queue_attr, 4);

    // 创建并发队列
    ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_concurrent, "demo_concurrent_queue", &queue_attr);
    if (queue == NULL) {
        printf("concurrent queue create failed\n");
        ffrt_queue_attr_destroy(&queue_attr);
        return;
    }

    int result = 0;

    for (int i = 0; i < 5; i++) {
        void increment_task(void* arg)
        {
            (*(int*)arg) += 1;
        }
        // 当任务不需要销毁回调时，提交任务到队列中(从API version 20开始支持)
        ffrt_queue_submit_f(queue, increment_task, &result, NULL);
    }

    ffrt_task_handle_t last_handle = NULL;
    void final_task(void* arg)
    {
        (void)arg;
    }
    // 当任务不需要销毁回调时，提交任务到队列中并返回任务句柄(从API version 20开始支持)
    last_handle = ffrt_queue_submit_h_f(queue, final_task, NULL, NULL);
    if (last_handle) {
        ffrt_queue_wait(last_handle);
        ffrt_task_handle_destroy(last_handle);
    }

    printf("concurrent queue result: %d\n", result);

    ffrt_queue_attr_destroy(&queue_attr);
    ffrt_queue_destroy(queue);
}

// 队列任务取消示例
static void demo_queue_cancel(void)
{
    ffrt_queue_attr_t queue_attr;
    ffrt_queue_attr_init(&queue_attr);
    ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_serial, "demo_cancel_queue", &queue_attr);

    void long_task(void* arg)
    {
        (void)arg;
    }

    ffrt_task_handle_t handle = ffrt_queue_submit_h_f(queue, long_task, NULL, NULL);
    if (handle) {
        // 取消一个队列任务，返回0表示成功，其他值表示失败
        int ret = ffrt_queue_cancel(handle);
        printf("cancel result: %d\n", ret);
        ffrt_task_handle_destroy(handle);
    }

    ffrt_queue_attr_destroy(&queue_attr);
    ffrt_queue_destroy(queue);
}

// 队列线程模式示例：设置任务以线程模式还是协程模式运行(从API version 20开始支持)
static void demo_queue_thread_mode(void)
{
    ffrt_queue_attr_t queue_attr;
    ffrt_queue_attr_init(&queue_attr);
    // 设置队列任务运行方式，true表示线程模式，false表示协程模式(默认)
    ffrt_queue_attr_set_thread_mode(&queue_attr, true);

    ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_concurrent, "demo_thread_mode", &queue_attr);

    // 获取队列任务运行方式
    bool mode = ffrt_queue_attr_get_thread_mode(&queue_attr);
    printf("thread mode: %s\n", mode ? "true" : "false");

    // 获取当前属性中设置的最大并发数
    int max_conc = ffrt_queue_attr_get_max_concurrency(&queue_attr);
    printf("max concurrency: %d\n", max_conc);

    ffrt_queue_attr_destroy(&queue_attr);
    ffrt_queue_destroy(queue);
}

int main(void)
{
    printf("=== FFRT Queue Demo ===\n");
    demo_serial_queue();
    demo_concurrent_queue();
    demo_queue_cancel();
    demo_queue_thread_mode();
    printf("=== All queue demos completed ===\n");
    return 0;
}
