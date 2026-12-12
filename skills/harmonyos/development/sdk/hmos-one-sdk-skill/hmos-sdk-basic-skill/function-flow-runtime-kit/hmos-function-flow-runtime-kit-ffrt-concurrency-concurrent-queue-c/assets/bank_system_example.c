#include <cstdio>
#include <unistd.h>
#include "hilog/log.h"
#include "ffrt/ffrt.h"

#undef LOG_TAG
#define LOG_TAG "BankSystem"

const int SLEEP_TIME = 100 * 1000;  // 休眠时间(微秒)
const int MAX_WINDOWS = 4;
// 任务优先级仅支持high/low/default三种，高优先级任务优先执行，相同优先级按排队顺序执行
const int VIP_PRIORITY = ffrt_queue_priority_high;
const int NORMAL_PRIORITY = ffrt_queue_priority_low;

typedef struct {
    const char* customer_name;
    int priority;
    int service_time;
    ffrt_task_handle_t task_handle;
} CustomerRequest;

typedef struct {
    ffrt_queue_t queue;
    int window_count;
    int total_customers;
    int vip_count;
    int normal_count;
} BankServiceSystem;

// 初始化银行系统：创建并发队列并设置最大并发度(窗口数量)
int InitializeBankSystem(BankServiceSystem* system, const char* name, int windows)
{
    if (!system || windows <= 0 || windows > MAX_WINDOWS) {
        OH_LOG_INFO(LOG_APP, "Invalid parameters for bank system initialization");
        return -1;
    }
    
    ffrt_queue_attr_t queue_attr;
    // 初始化队列属性
    int ret = ffrt_queue_attr_init(&queue_attr);
    if (ret != 0) {
        OH_LOG_INFO(LOG_APP, "Queue attribute initialization failed");
        return -1;
    }
    
    // 设置并发队列的最大并发度
    ffrt_queue_attr_set_max_concurrency(&queue_attr, windows);
    
    // 创建并发队列
    system->queue = ffrt_queue_create(ffrt_queue_concurrent, name, &queue_attr);
    
    // 队列创建完后需要销毁队列属性
    ffrt_queue_attr_destroy(&queue_attr);
    
    if (!system->queue) {
        OH_LOG_INFO(LOG_APP, "Failed to create bank queue");
        return -1;
    }
    
    system->window_count = windows;
    system->total_customers = 0;
    system->vip_count = 0;
    system->normal_count = 0;
    
    OH_LOG_INFO(LOG_APP, "Bank system initialized with %{public}d windows", windows);
    return 0;
}

void ProcessCustomerService(void *arg)
{
    CustomerRequest* request = (CustomerRequest*)arg;
    if (!request) {
        OH_LOG_INFO(LOG_APP, "Invalid customer request");
        return;
    }
    
    usleep(request->service_time);
    
    const char* priority_str = (request->priority == VIP_PRIORITY) ? "VIP" : "Normal";
    OH_LOG_INFO(LOG_APP, "Service completed for %{public}s (%{public}s priority)", 
                request->customer_name, priority_str);
}

// 提交客户服务请求到队列，设置优先级后返回任务句柄
int SubmitCustomerRequest(BankServiceSystem* system, CustomerRequest* request)
{
    if (!system || !system->queue || !request) {
        OH_LOG_INFO(LOG_APP, "Invalid parameters for customer request submission");
        return -1;
    }
    
    ffrt_task_attr_t task_attr;
    // 初始化任务属性
    int ret = ffrt_task_attr_init(&task_attr);
    if (ret != 0) {
        OH_LOG_INFO(LOG_APP, "Task attribute initialization failed for %{public}s", 
                    request->customer_name);
        return -1;
    }
    
    // 设置任务名称，用于维测信息打印
    ffrt_task_attr_set_name(&task_attr, request->customer_name);
    // 设置队列任务优先级，仅并发队列任务支持优先级
    ffrt_task_attr_set_queue_priority(&task_attr, request->priority);
    // 设置任务延迟时间(可选)
    ffrt_task_attr_set_delay(&task_attr, 0);
    
    // 提交任务到队列并返回任务句柄(从API version 20开始支持)
    request->task_handle = ffrt_queue_submit_h_f(
        system->queue, 
        ProcessCustomerService, 
        (void*)request, 
        &task_attr
    );
    
    // 销毁任务属性
    ffrt_task_attr_destroy(&task_attr);
    
    if (!request->task_handle) {
        OH_LOG_INFO(LOG_APP, "Failed to submit request for %{public}s", 
                    request->customer_name);
        return -1;
    }
    
    system->total_customers++;
    if (request->priority == VIP_PRIORITY) {
        system->vip_count++;
    } else {
        system->normal_count++;
    }
    
    OH_LOG_INFO(LOG_APP, "Request submitted for %{public}s", request->customer_name);
    return 0;
}

// 取消客户服务请求，返回0成功，其他值表示失败(任务可能已执行完成)
int CancelCustomerRequest(CustomerRequest* request)
{
    if (!request || !request->task_handle) {
        OH_LOG_INFO(LOG_APP, "Invalid request for cancellation");
        return -1;
    }
    
    int ret = ffrt_queue_cancel(request->task_handle);
    if (ret == 0) {
        OH_LOG_INFO(LOG_APP, "Request cancelled for %{public}s", request->customer_name);
    } else {
        OH_LOG_INFO(LOG_APP, "Failed to cancel request for %{public}s (may already be executing)", 
                    request->customer_name);
    }
    
    return ret;
}

// 等待客户服务请求完成，会阻塞当前线程直到任务完成
void WaitForCustomerRequest(CustomerRequest* request)
{
    if (!request || !request->task_handle) {
        OH_LOG_INFO(LOG_APP, "Invalid request for waiting");
        return;
    }
    
    ffrt_queue_wait(request->task_handle);
    OH_LOG_INFO(LOG_APP, "Service completed and waited for %{public}s", request->customer_name);
}

// 清理银行系统，队列必须在进程退出前显式销毁释放资源
void CleanupBankSystem(BankServiceSystem* system)
{
    if (!system) {
        return;
    }
    
    if (system->queue) {
        ffrt_queue_destroy(system->queue);
        OH_LOG_INFO(LOG_APP, "Bank system destroyed");
    }
    
    OH_LOG_INFO(LOG_APP, "Total customers served: %{public}d, VIP: %{public}d, Normal: %{public}d",
                system->total_customers, system->vip_count, system->normal_count);
}

// 清理客户请求的任务句柄，C API的任务句柄需要用户显式销毁
void CleanupCustomerRequests(CustomerRequest* requests, int count)
{
    for (int i = 0; i < count; i++) {
        if (requests[i].task_handle) {
            ffrt_task_handle_destroy(requests[i].task_handle);
        }
    }
}

int main()
{
    BankServiceSystem bank_system;
    
    if (InitializeBankSystem(&bank_system, "BankService", 2) != 0) {
        printf("Bank system initialization failed\n");
        return -1;
    }
    
    CustomerRequest customers[5];
    
    customers[0].customer_name = "Alice";
    customers[0].priority = NORMAL_PRIORITY;
    customers[0].service_time = SLEEP_TIME;
    
    customers[1].customer_name = "Bob";
    customers[1].priority = NORMAL_PRIORITY;
    customers[1].service_time = SLEEP_TIME;
    
    customers[2].customer_name = "VIP_Customer_1";
    // VIP享受更优先的服务
    customers[2].priority = VIP_PRIORITY;
    customers[2].service_time = SLEEP_TIME;
    
    customers[3].customer_name = "Charlie";
    customers[3].priority = NORMAL_PRIORITY;
    customers[3].service_time = SLEEP_TIME;
    
    customers[4].customer_name = "David";
    customers[4].priority = NORMAL_PRIORITY;
    customers[4].service_time = SLEEP_TIME;
    
    for (int i = 0; i < 5; i++) {
        if (SubmitCustomerRequest(&bank_system, &customers[i]) != 0) {
            printf("Failed to submit request for %s\n", customers[i].customer_name);
        }
    }
    
    if (CancelCustomerRequest(&customers[3]) != 0) {
        printf("Failed to cancel request for %s\n", customers[3].customer_name);
    }
    
    WaitForCustomerRequest(&customers[4]);
    
    CleanupCustomerRequests(customers, 5);
    CleanupBankSystem(&bank_system);
    
    printf("Bank service system completed\n");
    return 0;
}