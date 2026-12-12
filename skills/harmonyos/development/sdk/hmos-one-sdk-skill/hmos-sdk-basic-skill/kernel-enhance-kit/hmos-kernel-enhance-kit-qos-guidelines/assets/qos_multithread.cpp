#include <stdio.h>
#include <thread>
#include <vector>
#include "qos/qos.h"

/**
 * 多线程QoS管理示例
 * 演示如何在多线程环境中为不同任务设置不同的QoS等级
 */

// 后台数据同步线程
void background_sync_thread() {
    printf("[后台同步线程] 启动\n");
    
    // 设置后台任务QoS
    int ret = OH_QoS_SetThreadQoS(QOS_BACKGROUND);
    if (ret == 0) {
        printf("[后台同步] QoS设置成功(QOS_BACKGROUND)\n");
        
        // 执行长时间数据同步
        for(int i = 0; i < 10; i++) {
            printf("[后台同步] 进度:%d%%\n", (i+1)*10);
            std::this_thread::sleep_for(std::chrono::milliseconds(100));
        }
        
        printf("[后台同步] 数据同步完成\n");
        OH_QoS_ResetThreadQoS();
    } else {
        printf("[后台同步] QoS设置失败\n");
    }
}

// 文件下载线程
void download_thread() {
    printf("[下载线程] 启动\n");
    
    // 设置后台重要任务QoS
    int ret = OH_QoS_SetThreadQoS(QOS_UTILITY);
    if (ret == 0) {
        printf("[下载] QoS设置成功(QOS_UTILITY)\n");
        
        // 执行文件下载
        for(int i = 0; i < 20; i++) {
            printf("[下载] 已下载:%dMB\n", i*5);
            std::this_thread::sleep_for(std::chrono::milliseconds(50));
        }
        
        printf("[下载] 文件下载完成\n");
        OH_QoS_ResetThreadQoS();
    }
}

// UI渲染线程
void ui_render_thread() {
    printf("[UI线程] 启动\n");
    
    // 设置用户交互任务QoS(最高优先级)
    int ret = OH_QoS_SetThreadQoS(QOS_USER_INTERACTIVE);
    if (ret == 0) {
        printf("[UI] QoS设置成功(QOS_USER_INTERACTIVE)\n");
        
        // 执行UI刷新和动效绘制
        for(int i = 0; i < 30; i++) {
            printf("[UI] 渲染帧:%d\n", i);
            std::this_thread::sleep_for(std::chrono::milliseconds(33)); // 30fps
        }
        
        printf("[UI] 动效完成\n");
        OH_QoS_ResetThreadQoS();
    }
}

// 页面加载线程
void page_load_thread() {
    printf("[页面加载线程] 启动\n");
    
    // 设置限时关键任务QoS
    int ret = OH_QoS_SetThreadQoS(QOS_DEADLINE_REQUEST);
    if (ret == 0) {
        printf("[页面加载] QoS设置成功(QOS_DEADLINE_REQUEST)\n");
        
        // 快速加载页面内容
        printf("[页面加载] 加载HTML结构...\n");
        std::this_thread::sleep_for(std::chrono::milliseconds(20));
        
        printf("[页面加载] 加载CSS样式...\n");
        std::this_thread::sleep_for(std::chrono::milliseconds(15));
        
        printf("[页面加载] 加载JavaScript...\n");
        std::this_thread::sleep_for(std::chrono::milliseconds(25));
        
        printf("[页面加载] 页面加载完成\n");
        OH_QoS_ResetThreadQoS();
    }
}

// 用户操作响应线程
void user_action_thread() {
    printf("[用户操作线程] 启动\n");
    
    // 设置用户触发任务QoS
    int ret = OH_QoS_SetThreadQoS(QOS_USER_INITIATED);
    if (ret == 0) {
        printf("[用户操作] QoS设置成功(QOS_USER_INITIATED)\n");
        
        // 处理用户触发的操作(如打开文档)
        printf("[用户操作] 打开文档...\n");
        std::this_thread::sleep_for(std::chrono::milliseconds(100));
        
        printf("[用户操作] 解析内容...\n");
        std::this_thread::sleep_for(std::chrono::milliseconds(150));
        
        printf("[用户操作] 显示文档\n");
        OH_QoS_ResetThreadQoS();
    }
}

// QoS等级监控函数
void monitor_qos_levels() {
    printf("\n=== QoS等级监控 ===\n");
    
    QoS_Level level;
    int ret = OH_QoS_GetThreadQoS(&level);
    
    if (ret == 0) {
        printf("当前线程QoS等级:%d\n", level);
        switch(level) {
            case QOS_BACKGROUND: printf("类型:后台不可见\n"); break;
            case QOS_UTILITY: printf("类型:后台重要\n"); break;
            case QOS_DEFAULT: printf("类型:默认\n"); break;
            case QOS_USER_INITIATED: printf("类型:用户触发\n"); break;
            case QOS_DEADLINE_REQUEST: printf("类型:限时关键\n"); break;
            case QOS_USER_INTERACTIVE: printf("类型:用户交互\n"); break;
        }
    } else {
        printf("未设置QoS等级\n");
    }
}

int main() {
    printf("多线程QoS管理示例\n");
    printf("========================================\n\n");
    
    // 创建不同优先级的线程
    std::vector<std::thread> threads;
    
    // 最低优先级:后台数据同步
    threads.emplace_back(background_sync_thread);
    
    // 较低优先级:文件下载
    threads.emplace_back(download_thread);
    
    // 中等优先级:用户操作响应
    threads.emplace_back(user_action_thread);
    
    // 较高优先级:页面加载
    threads.emplace_back(page_load_thread);
    
    // 最高优先级:UI渲染
    threads.emplace_back(ui_render_thread);
    
    // 等待所有线程完成
    printf("\n等待所有任务完成...\n");
    for(auto& t : threads) {
        t.join();
    }
    
    printf("\n========================================\n");
    printf("所有线程任务已完成\n");
    
    // 监控主线程QoS
    monitor_qos_levels();
    
    return 0;
}