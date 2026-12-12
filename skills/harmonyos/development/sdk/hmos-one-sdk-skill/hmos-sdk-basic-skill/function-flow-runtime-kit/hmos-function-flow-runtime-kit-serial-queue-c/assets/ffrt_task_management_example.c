#include <stdio.h>
#include <string.h>
#include "ffrt/task.h"

typedef struct {
    ffrt_function_header_t header;
    int arg1;
    int arg2;
    int ret;
} user_defined_function;

static void add_func(void* data)
{
    user_defined_function* func = (user_defined_function*)data;
    func->ret = func->arg1 + func->arg2;
}

static void destroy_func(void* data)
{
    (void)data;
}

static void simple_task_func(void* data)
{
    (void)data;
}

static void simple_task_destroy(void* data)
{
    (void)data;
}

// 基础任务提交：使用ffrt_alloc_auto_managed_function_storage_base分配任务执行体并提交
static void demo_basic_task_submit(void)
{
    // 分配任务执行体，提交普通任务选择ffrt_function_kind_general
    ffrt_function_header_t* func =
        (ffrt_function_header_t*)ffrt_alloc_auto_managed_function_storage_base(ffrt_function_kind_general);
    func->exec = simple_task_func;
    func->destroy = simple_task_destroy;
    // 提交一个普通任务，在输入依赖解除后可调度执行
    ffrt_submit_base(func, NULL, NULL, NULL);
    // 同步等待所有前序提交的同级任务完成
    ffrt_wait();
}

// 带属性的任务提交：配置名称、QoS、延迟、栈大小等属性
static void demo_task_with_attributes(void)
{
    ffrt_task_attr_t attr;
    // 初始化任务属性，返回0表示成功，-1表示失败
    if (ffrt_task_attr_init(&attr) != 0) {
        printf("ffrt_task_attr_init failed\n");
        return;
    }
    // 设置任务名称，用于维测信息打印
    ffrt_task_attr_set_name(&attr, "demo_attr_task");
    // 设置任务的QoS等级，影响任务执行时的系统资源供给
    ffrt_task_attr_set_qos(&attr, ffrt_qos_background);
    // 设置任务的调度延迟(微秒)，设置后输入输出依赖关系不再生效
    ffrt_task_attr_set_delay(&attr, 1000);
    // 设置任务的协程栈大小，不设置时默认为1MB
    ffrt_task_attr_set_stack_size(&attr, 2 * 1024 * 1024);

    ffrt_function_header_t* func =
        (ffrt_function_header_t*)ffrt_alloc_auto_managed_function_storage_base(ffrt_function_kind_general);
    func->exec = simple_task_func;
    func->destroy = simple_task_destroy;
    ffrt_submit_base(func, NULL, NULL, &attr);
    ffrt_wait();
    // 销毁任务属性对象
    ffrt_task_attr_destroy(&attr);
}

// 带参数和返回值的任务：基于ffrt_function_header_t自定义拓展类型
static void demo_task_with_args_and_ret(void)
{
    user_defined_function* func =
        (user_defined_function*)ffrt_alloc_auto_managed_function_storage_base(ffrt_function_kind_general);
    func->header.exec = add_func;
    func->header.destroy = destroy_func;
    func->arg1 = 10;
    func->arg2 = 20;
    func->ret = 0;
    ffrt_submit_base((ffrt_function_header_t*)func, NULL, NULL, NULL);
    ffrt_wait();
    printf("task with args: 10 + 20 = %d\n", func->ret);
}

// ffrt_submit_f示例：ffrt_submit_base的简化包装形式(从API version 20开始支持)
static void demo_submit_f(void)
{
    int a = 0;
    void one_plus(void* arg)
    {
        (*(int*)arg) += 1;
    }
    ffrt_submit_f(one_plus, &a, NULL, NULL, NULL);
    ffrt_wait();
    printf("submit_f result: a = %d\n", a);
}

// ffrt_submit_h_f + wait_deps示例：提交任务获取句柄，通过任务依赖等待特定任务完成
static void demo_submit_h_and_wait_deps(void)
{
    int a = 0;
    void one_plus(void* arg)
    {
        (*(int*)arg) += 1;
    }
    // 相比ffrt_submit_f增加了任务句柄的返回值(从API version 20开始支持)
    ffrt_task_handle_t handle = ffrt_submit_h_f(one_plus, &a, NULL, NULL, NULL);

    // 构建任务依赖，ffrt_task_handle_t可作为特殊输入依赖
    ffrt_dependence_t dep[1];
    dep[0].type = ffrt_dependence_task;
    dep[0].ptr = handle;
    ffrt_deps_t deps;
    deps.len = 1;
    deps.items = dep;
    // 同步对应的数据依赖解除
    ffrt_wait_deps(&deps);

    printf("submit_h_f + wait_deps: a = %d\n", a);
    // submit_h系列返回的句柄必须调用ffrt_task_handle_destroy销毁
    ffrt_task_handle_destroy(handle);
}

// 数据依赖编排：使用ffrt_deps_t构建Read-After-Write依赖关系
static void demo_data_dependencies(void)
{
    float x = 0.5f;
    float y = 0.0f;
    float z = 0.0f;

    void cos_func(void* data)
    {
        user_defined_function* func = (user_defined_function*)data;
        *(func->arg2) = 0.0f;
        (void)(func->arg1);
    }
    void tan_func(void* data)
    {
        user_defined_function* func = (user_defined_function*)data;
        *(func->arg2) = 0.0f;
        (void)(func->arg1);
    }
    void noop_destroy(void* data) { (void)data; }

    user_defined_function* func1 =
        (user_defined_function*)ffrt_alloc_auto_managed_function_storage_base(ffrt_function_kind_general);
    func1->header.exec = cos_func;
    func1->header.destroy = noop_destroy;
    func1->arg1 = (int)&x;
    func1->arg2 = (int)&y;

    user_defined_function* func2 =
        (user_defined_function*)ffrt_alloc_auto_managed_function_storage_base(ffrt_function_kind_general);
    func2->header.exec = tan_func;
    func2->header.destroy = noop_destroy;
    func2->arg1 = (int)&y;
    func2->arg2 = (int)&z;

    // 创建数据依赖，输入数据依赖通常以实际数据地址表达
    ffrt_dependence_t dep_x[1];
    dep_x[0].type = ffrt_dependence_data;
    dep_x[0].ptr = &x;
    ffrt_deps_t deps_x;
    deps_x.len = 1;
    deps_x.items = dep_x;

    ffrt_dependence_t dep_y[1];
    dep_y[0].type = ffrt_dependence_data;
    dep_y[0].ptr = &y;
    ffrt_deps_t deps_y;
    deps_y.len = 1;
    deps_y.items = dep_y;

    ffrt_dependence_t dep_z[1];
    dep_z[0].type = ffrt_dependence_data;
    dep_z[0].ptr = &z;
    ffrt_deps_t deps_z;
    deps_z.len = 1;
    deps_z.items = dep_z;

    // 提交写任务：输出依赖&x；提交读任务：输入依赖&y(等待写任务完成)
    ffrt_submit_base((ffrt_function_header_t*)func1, &deps_x, &deps_y, NULL);
    ffrt_submit_base((ffrt_function_header_t*)func2, &deps_y, &deps_z, NULL);
    ffrt_wait_deps(&deps_z);
    printf("data dependencies demo done\n");
}

// 任务执行过程中动态获取/修改QoS等级和任务ID
static void demo_this_task_qos(void)
{
    void task_body(void* data)
    {
        // 获取当前正在执行任务的QoS等级
        ffrt_qos_t qos = ffrt_this_task_get_qos();
        printf("current task qos: %d\n", (int)qos);
        // 获取当前正在执行任务的id
        uint64_t id = ffrt_this_task_get_id();
        printf("current task id: %llu\n", (unsigned long long)id);
        // 动态修改任务的QoS等级，返回0成功1失败，接口会使任务先挂起一次再恢复执行
        int ret = ffrt_this_task_update_qos(ffrt_qos_user_initiated);
        printf("update qos ret: %d\n", ret);
    }
    ffrt_task_attr_t attr;
    ffrt_task_attr_init(&attr);
    ffrt_task_attr_set_qos(&attr, ffrt_qos_background);
    ffrt_submit_f(task_body, NULL, NULL, NULL, &attr);
    ffrt_wait();
    ffrt_task_attr_destroy(&attr);
}

int main(void)
{
    printf("=== FFRT Task Management Demo ===\n");
    demo_basic_task_submit();
    printf("[OK] basic task submit\n");

    demo_task_with_attributes();
    printf("[OK] task with attributes\n");

    demo_task_with_args_and_ret();

    demo_submit_f();

    demo_submit_h_and_wait_deps();

    demo_data_dependencies();

    demo_this_task_qos();

    printf("=== All demos completed ===\n");
    return 0;
}
