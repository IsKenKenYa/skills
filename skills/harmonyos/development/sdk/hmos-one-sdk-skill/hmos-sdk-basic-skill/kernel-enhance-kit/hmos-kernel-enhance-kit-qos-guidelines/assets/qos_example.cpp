#include <stdio.h>
#include "qos/qos.h"

/**
 * QoS线程优先级管理完整示例
 * 功能:演示如何设置、查询和重置线程QoS等级
 */

// 设置线程QoS等级
int set_qos_example(QoS_Level level) {
    printf("=== 设置QoS等级 ===\n");
    
    int ret = OH_QoS_SetThreadQoS(level);
    if (ret == 0) {
        printf("✓ QoS设置成功\n");
        printf("等级:");
        switch(level) {
            case QOS_BACKGROUND:
                printf("后台不可见任务(0)\n");
                break;
            case QOS_UTILITY:
                printf("后台重要任务(1)\n");
                break;
            case QOS_DEFAULT:
                printf("默认等级(2)\n");
                break;
            case QOS_USER_INITIATED:
                printf("用户触发任务(3)\n");
                break;
            case QOS_DEADLINE_REQUEST:
                printf("限时关键任务(4)\n");
                break;
            case QOS_USER_INTERACTIVE:
                printf("用户交互任务(5)\n");
                break;
        }
        return 0;
    } else {
        printf("✗ QoS设置失败,返回值:%d\n", ret);
        return -1;
    }
}

// 查询当前QoS等级
int query_qos_example() {
    printf("\n=== 查询当前QoS ===\n");
    
    QoS_Level level = QOS_DEFAULT;
    int ret = OH_QoS_GetThreadQoS(&level);
    
    if (ret == 0) {
        printf("✓ 查询成功\n");
        printf("当前等级:%d\n", level);
        return 0;
    } else {
        printf("✗ 查询失败(可能未设置QoS)\n");
        return -1;
    }
}

// 重置QoS等级
void reset_qos_example() {
    printf("\n=== 重置QoS ===\n");
    
    int ret = OH_QoS_ResetThreadQoS();
    if (ret == 0) {
        printf("✓ QoS已重置\n");
    } else {
        printf("✗ 重置失败\n");
    }
}

// 完整任务流程
void complete_task_workflow() {
    printf("\n=== 完整任务流程示例 ===\n");
    
    // 1. 设置用户触发任务的QoS
    set_qos_example(QOS_USER_INITIATED);
    
    // 2. 执行任务(模拟)
    printf("执行任务...\n");
    for(int i = 0; i < 5; i++) {
        printf("任务进度:%d/5\n", i+1);
    }
    
    // 3. 查询当前QoS
    query_qos_example();
    
    // 4. 任务完成,重置QoS
    reset_qos_example();
}

// 不同场景的QoS应用示例
void scenario_examples() {
    printf("\n=== 不同场景示例 ===\n");
    
    // 场景1:UI动效绘制
    printf("\n[场景1] UI动效绘制:\n");
    set_qos_example(QOS_USER_INTERACTIVE);
    printf("执行UI刷新...\n");
    reset_qos_example();
    
    // 场景2:页面加载
    printf("\n[场景2] 页面加载:\n");
    set_qos_example(QOS_DEADLINE_REQUEST);
    printf("加载页面内容...\n");
    reset_qos_example();
    
    // 场景3:后台数据同步
    printf("\n[场景3] 后台数据同步:\n");
    set_qos_example(QOS_BACKGROUND);
    printf("同步数据到服务器...\n");
    reset_qos_example();
    
    // 场景4:下载文件
    printf("\n[场景4] 文件下载:\n");
    set_qos_example(QOS_UTILITY);
    printf("下载大文件...\n");
    reset_qos_example();
}

// 错误处理示例
void error_handling_example() {
    printf("\n=== 错误处理示例 ===\n");
    
    // 测试无效等级(边界测试)
    printf("测试边界值...\n");
    
    // 测试最低等级
    if(set_qos_example(QOS_BACKGROUND) == 0) {
        printf("✓ 最低等级有效\n");
        reset_qos_example();
    }
    
    // 测试最高等级
    if(set_qos_example(QOS_USER_INTERACTIVE) == 0) {
        printf("✓ 最高等级有效\n");
        reset_qos_example();
    }
}

int main() {
    printf("QoS线程优先级管理示例程序\n");
    printf("================================\n");
    
    // 基本操作示例
    set_qos_example(QOS_USER_INITIATED);
    query_qos_example();
    reset_qos_example();
    
    // 完整流程示例
    complete_task_workflow();
    
    // 多场景应用示例
    scenario_examples();
    
    // 错误处理示例
    error_handling_example();
    
    printf("\n================================\n");
    printf("示例程序执行完成\n");
    
    return 0;
}