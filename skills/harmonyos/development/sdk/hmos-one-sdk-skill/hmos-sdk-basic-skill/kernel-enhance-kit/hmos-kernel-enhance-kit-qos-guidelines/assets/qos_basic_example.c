#include <stdio.h>
#include "qos/qos.h"

int set_thread_qos(QoS_Level level) {
    // 参数校验：确保QoS等级在有效范围内
    if (level < QOS_BACKGROUND || level > QOS_USER_INTERACTIVE) {
        printf("Error: Invalid QoS level %d\n", level);
        return -1;
    }
    
    // 调用API设置当前线程的QoS等级
    int ret = OH_QoS_SetThreadQoS(level);
    
    if (ret == 0) {
        printf("Success: QoS level set to %d\n", level);
        return 0;
    } else {
        printf("Error: Failed to set QoS level, return code: %d\n", ret);
        return -1;
    }
}

int get_current_qos() {
    QoS_Level level;
    
    // 获取当前线程的QoS等级
    int ret = OH_QoS_GetThreadQoS(&level);
    
    if (ret == 0) {
        const char* level_names[] = {
            "QOS_BACKGROUND",
            "QOS_UTILITY", 
            "QOS_DEFAULT",
            "QOS_USER_INITIATED",
            "QOS_DEADLINE_REQUEST",
            "QOS_USER_INTERACTIVE"
        };
        
        printf("Current QoS level: %s (%d)\n", 
               level_names[level], level);
        return 0;
    } else {
        printf("Error: Failed to get QoS level, return code: %d\n", ret);
        return -1;
    }
}

int reset_thread_qos() {
    // 重置当前线程的QoS等级为默认
    int ret = OH_QoS_ResetThreadQoS();
    
    if (ret == 0) {
        printf("Success: QoS level reset to default\n");
        return 0;
    } else {
        printf("Error: Failed to reset QoS level, return code: %d\n", ret);
        return -1;
    }
}

// 使用示例：任务完成后重置QoS
void perform_critical_task() {
    // 设置高优先级执行关键任务
    OH_QoS_SetThreadQoS(QOS_USER_INTERACTIVE);
    
    printf("Executing critical UI task...\n");
    
    for (int i = 0; i < 5; i++) {
        printf("Processing UI frame %d/5\n", i+1);
    }
    
    // 任务完成后重置QoS
    OH_QoS_ResetThreadQoS();
}

int main() {
    printf("=== QoS Basic Example ===\n\n");
    
    printf("1. Get initial QoS level:\n");
    get_current_qos();
    printf("\n");
    
    printf("2. Set QoS to QOS_USER_INITIATED:\n");
    set_thread_qos(QOS_USER_INITIATED);
    get_current_qos();
    printf("\n");
    
    printf("3. Set QoS to QOS_BACKGROUND:\n");
    set_thread_qos(QOS_BACKGROUND);
    get_current_qos();
    printf("\n");
    
    printf("4. Reset QoS to default:\n");
    reset_thread_qos();
    get_current_qos();
    printf("\n");
    
    printf("5. Perform critical task with QOS_USER_INTERACTIVE:\n");
    perform_critical_task();
    get_current_qos();
    printf("\n");
    
    printf("=== Example Completed ===\n");
    return 0;
}