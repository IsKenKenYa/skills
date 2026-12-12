#include <stdio.h>
#include <pthread.h>
#include <unistd.h>
#include "qos/qos.h"

// 后台且用户不可见任务，例如数据同步、备份
void* background_task(void* arg) {
    int task_id = *(int*)arg;
    printf("[Thread %d] Background task started\n", task_id);
    
    // 设置为后台任务优先级
    if (OH_QoS_SetThreadQoS(QOS_BACKGROUND) == 0) {
        printf("[Thread %d] Background QoS set successfully\n", task_id);
        
        // 执行后台任务（如数据同步）
        for (int i = 0; i < 5; i++) {
            printf("[Thread %d] Syncing data %d/5\n", task_id, i+1);
            usleep(100000);
        }
        
        // 重置QoS
        OH_QoS_ResetThreadQoS();
    } else {
        printf("[Thread %d] Failed to set background QoS\n", task_id);
    }
    
    printf("[Thread %d] Background task completed\n", task_id);
    return NULL;
}

// 不需要立即看到响应效果的任务，例如下载或导入数据
void* utility_task(void* arg) {
    int task_id = *(int*)arg;
    printf("[Thread %d] Utility task started\n", task_id);
    
    // 设置为后台重要任务优先级（文件下载、数据导入）
    if (OH_QoS_SetThreadQoS(QOS_UTILITY) == 0) {
        printf("[Thread %d] Utility QoS set successfully\n", task_id);
        
        for (int i = 0; i < 5; i++) {
            printf("[Thread %d] Downloading file %d/5\n", task_id, i+1);
            usleep(150000);
        }
        
        // 重置QoS
        OH_QoS_ResetThreadQoS();
    } else {
        printf("[Thread %d] Failed to set utility QoS\n", task_id);
    }
    
    printf("[Thread %d] Utility task completed\n", task_id);
    return NULL;
}

// 用户触发并且可见进展的任务，例如打开文档
void* user_initiated_task(void* arg) {
    int task_id = *(int*)arg;
    printf("[Thread %d] User-initiated task started\n", task_id);
    
    // 设置为用户触发任务优先级
    if (OH_QoS_SetThreadQoS(QOS_USER_INITIATED) == 0) {
        printf("[Thread %d] User-initiated QoS set successfully\n", task_id);
        
        for (int i = 0; i < 5; i++) {
            printf("[Thread %d] Opening document %d/5\n", task_id, i+1);
            usleep(80000);
        }
        
        // 重置QoS
        OH_QoS_ResetThreadQoS();
    } else {
        printf("[Thread %d] Failed to set user-initiated QoS\n", task_id);
    }
    
    printf("[Thread %d] User-initiated task completed\n", task_id);
    return NULL;
}

// 用户交互任务（UI线程、刷新界面、动效）
void* ui_task(void* arg) {
    int task_id = *(int*)arg;
    printf("[Thread %d] UI task started\n", task_id);
    
    // 设置为用户交互优先级
    if (OH_QoS_SetThreadQoS(QOS_USER_INTERACTIVE) == 0) {
        printf("[Thread %d] UI QoS set successfully\n", task_id);
        
        // 执行UI相关任务（如动画渲染）
        for (int i = 0; i < 5; i++) {
            printf("[Thread %d] Rendering frame %d/5\n", task_id, i+1);
            usleep(50000);
        }
        
        // 重置QoS
        OH_QoS_ResetThreadQoS();
    } else {
        printf("[Thread %d] Failed to set UI QoS\n", task_id);
    }
    
    printf("[Thread %d] UI task completed\n", task_id);
    return NULL;
}

int main() {
    printf("=== QoS Multithread Example ===\n\n");
    
    pthread_t threads[4];
    int thread_ids[4] = {1, 2, 3, 4};
    
    printf("Creating threads with different QoS levels...\n\n");
    
    pthread_create(&threads[0], NULL, background_task, &thread_ids[0]);
    pthread_create(&threads[1], NULL, utility_task, &thread_ids[1]);
    pthread_create(&threads[2], NULL, user_initiated_task, &thread_ids[2]);
    pthread_create(&threads[3], NULL, ui_task, &thread_ids[3]);
    
    for (int i = 0; i < 4; i++) {
        pthread_join(threads[i], NULL);
    }
    
    printf("\n=== All threads completed ===\n");
    
    printf("\n=== Example Completed ===\n");
    return 0;
}