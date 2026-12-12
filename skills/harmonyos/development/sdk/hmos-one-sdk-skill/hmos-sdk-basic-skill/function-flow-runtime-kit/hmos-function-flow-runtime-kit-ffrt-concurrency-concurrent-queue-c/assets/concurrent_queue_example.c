#include <cstdio>
#include <unistd.h>
#include "hilog/log.h"
#include "ffrt/ffrt.h"

#undef LOG_TAG
#define LOG_TAG "ConcurrentTag"

const int SLEEP_TIME = 100 * 1000;  // 休眠时间(微秒)
const int BANK_CONCURRENCY = 2;      // 并发度(窗口数量)

// 创建银行服务系统(并发队列)
ffrt_queue_t CreateBankSystem(const char *name, int concurrency)
{
    ffrt_queue_attr_t queue_attr;
    // 初始化队列属性，必须先初始化后再设置属性
    (void)ffrt_queue_attr_init(&queue_attr);
    // 设置并发队列的最大并发度
    ffrt_queue_attr_set_max_concurrency(&queue_attr, concurrency);
    
    // 创建一个并发队列
    ffrt_queue_t queue = ffrt_queue_create(ffrt_queue_concurrent, name, &queue_attr);
    
    // 队列创建完后需要销毁队列属性
    ffrt_queue_attr_destroy(&queue_attr);
    
    if (!queue) {
        OH_LOG_INFO(LOG_APP, "create queue failed");
        return NULL;
    }
    OH_LOG_INFO(LOG_APP, "create bank system successfully");
    return queue;
}

// 销毁银行服务系统，队列必须在进程退出前显式销毁释放资源
void DestroyBankSystem(ffrt_queue_t queue_handle)
{
    ffrt_queue_destroy(queue_handle);
    OH_LOG_INFO(LOG_APP, "destroy bank system successfully");
}

// 银行业务处理函数
void BankBusiness(void *arg)
{
    usleep(SLEEP_TIME);
    const char *data = (const char *)arg;
    OH_LOG_INFO(LOG_APP, "saving or withdraw for %{public}s", data);
}

// 封装提交队列任务函数
ffrt_task_handle_t CommitRequest(ffrt_queue_t bank, void (*func)(void *), const char *name,
    ffrt_queue_priority_t level, int delay)
{
    ffrt_task_attr_t task_attr;
    // 初始化任务属性
    (void)ffrt_task_attr_init(&task_attr);
    // 设置任务名称，用于维测信息打印
    ffrt_task_attr_set_name(&task_attr, name);
    // 设置队列任务优先级，仅并发队列任务支持优先级，同队列按优先级调度
    ffrt_task_attr_set_queue_priority(&task_attr, level);
    // 设置任务延迟时间(可选)，单位微秒
    ffrt_task_attr_set_delay(&task_attr, delay);
    
    // 提交任务到队列并返回任务句柄(从API version 20开始支持)
    ffrt_task_handle_t task = ffrt_queue_submit_h_f(bank, func, (void*)name, &task_attr);
    
    // 销毁任务属性
    ffrt_task_attr_destroy(&task_attr);
    
    return task;
}

// 封装取消队列任务函数
int CancelRequest(ffrt_task_handle_t request)
{
    return ffrt_queue_cancel(request);
}

// 封装等待队列任务函数
void WaitForRequest(ffrt_task_handle_t task)
{
    ffrt_queue_wait(task);
}

int main()
{
    ffrt_queue_t bank = CreateBankSystem("Bank", BANK_CONCURRENCY);
    if (!bank) {
        printf("create bank system failed\n");
        OH_LOG_INFO(LOG_APP, "create bank system failed");
        return -1;
    }
    
    ffrt_task_handle_t task1 = CommitRequest(bank, BankBusiness, "customer1", ffrt_queue_priority_low, 0);
    ffrt_task_handle_t task2 = CommitRequest(bank, BankBusiness, "customer2", ffrt_queue_priority_low, 0);
    
    ffrt_task_handle_t task3 = CommitRequest(bank, BankBusiness, "customer3 VIP", ffrt_queue_priority_high, 0);
    // VIP享受更优先的服务
    
    ffrt_task_handle_t task4 = CommitRequest(bank, BankBusiness, "customer4", ffrt_queue_priority_low, 0);
    ffrt_task_handle_t task5 = CommitRequest(bank, BankBusiness, "customer5", ffrt_queue_priority_low, 0);
    
    // 取消客户4的服务
    CancelRequest(task4);
    
    // 等待客户5的服务完成
    WaitForRequest(task5);
    
    // 销毁银行系统
    DestroyBankSystem(bank);
    
    ffrt_task_handle_destroy(task1);
    ffrt_task_handle_destroy(task2);
    ffrt_task_handle_destroy(task3);
    ffrt_task_handle_destroy(task4);
    ffrt_task_handle_destroy(task5);
    
    return 0;
}