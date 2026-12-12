/**
 * OHAudio音频会话管理完整示例代码
 * 功能演示: 创建音频会话管理器、激活/停用音频会话、监听音频会话事件
 * API版本: HarmonyOS API 12-24
 * 语言: C++
 */

#include <iostream>
#include <cstring>
#include "ohaudio/native_audio_session_manager.h"

// 全局变量
static OH_AudioSessionManager* g_audioSessionManager = nullptr;
static bool g_isPlaying = false;

// 音频会话停用事件回调函数
int32_t AudioSessionDeactivatedCallback(OH_AudioSession_DeactivatedEvent event) {
    std::cout << "Audio session deactivated, reason: ";
    switch (event.reason) {
        case DEACTIVATED_LOWER_PRIORITY:
            std::cout << "DEACTIVATED_LOWER_PRIORITY (焦点被抢占)" << std::endl;
            g_isPlaying = false;
            break;
        case DEACTIVATED_TIMEOUT:
            std::cout << "DEACTIVATED_TIMEOUT (超时停用)" << std::endl;
            g_isPlaying = false;
            break;
        default:
            std::cout << "Unknown reason: " << event.reason << std::endl;
            break;
    }
    return 0;
}

// 音频会话状态变更事件回调函数(API version 20+)
void AudioSessionStateChangedCallback(OH_AudioSession_StateChangedEvent event) {
    std::cout << "Audio session state changed, hint: ";
    switch (event.stateChangeHint) {
        case AUDIO_SESSION_STATE_CHANGE_HINT_RESUME:
            std::cout << "AUDIO_SESSION_STATE_CHANGE_HINT_RESUME (恢复播放)" << std::endl;
            g_isPlaying = true;
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_PAUSE:
            std::cout << "AUDIO_SESSION_STATE_CHANGE_HINT_PAUSE (暂停播放)" << std::endl;
            g_isPlaying = false;
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_STOP:
            std::cout << "AUDIO_SESSION_STATE_CHANGE_HINT_STOP (停止播放)" << std::endl;
            g_isPlaying = false;
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_TIME_OUT_STOP:
            std::cout << "AUDIO_SESSION_STATE_CHANGE_HINT_TIME_OUT_STOP (超时停止)" << std::endl;
            g_isPlaying = false;
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_DUCK:
            std::cout << "AUDIO_SESSION_STATE_CHANGE_HINT_DUCK (降低音量)" << std::endl;
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_UNDUCK:
            std::cout << "AUDIO_SESSION_STATE_CHANGE_HINT_UNDUCK (恢复音量)" << std::endl;
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_MUTE_SUGGESTION:
            std::cout << "AUDIO_SESSION_STATE_CHANGE_HINT_MUTE_SUGGESTION (静音建议)" << std::endl;
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_UNMUTE_SUGGESTION:
            std::cout << "AUDIO_SESSION_STATE_CHANGE_HINT_UNMUTE_SUGGESTION (取消静音建议)" << std::endl;
            break;
        default:
            std::cout << "Unknown hint: " << event.stateChangeHint << std::endl;
            break;
    }
}

// 错误码转字符串
const char* ErrorCodeToString(OH_AudioCommon_Result result) {
    switch (result) {
        case AUDIOCOMMON_RESULT_SUCCESS:
            return "SUCCESS";
        case AUDIOCOMMON_RESULT_ERROR_INVALID_PARAM:
            return "ERROR_INVALID_PARAM";
        case AUDIOCOMMON_RESULT_ERROR_NO_MEMORY:
            return "ERROR_NO_MEMORY";
        case AUDIOCOMMON_RESULT_ERROR_ILLEGAL_STATE:
            return "ERROR_ILLEGAL_STATE";
        case AUDIOCOMMON_RESULT_ERROR_UNSUPPORTED:
            return "ERROR_UNSUPPORTED";
        case AUDIOCOMMON_RESULT_ERROR_TIMEOUT:
            return "ERROR_TIMEOUT";
        case AUDIOCOMMON_RESULT_ERROR_SYSTEM:
            return "ERROR_SYSTEM";
        default:
            return "UNKNOWN";
    }
}

// 并发模式转字符串
const char* ConcurrencyModeToString(OH_AudioSession_ConcurrencyMode mode) {
    switch (mode) {
        case CONCURRENCY_DEFAULT:
            return "CONCURRENCY_DEFAULT";
        case CONCURRENCY_MIX_WITH_OTHERS:
            return "CONCURRENCY_MIX_WITH_OTHERS";
        case CONCURRENCY_DUCK_OTHERS:
            return "CONCURRENCY_DUCK_OTHERS";
        case CONCURRENCY_PAUSE_OTHERS:
            return "CONCURRENCY_PAUSE_OTHERS";
        default:
            return "UNKNOWN";
    }
}

// 场景参数转字符串
const char* SceneToString(OH_AudioSession_Scene scene) {
    switch (scene) {
        case AUDIO_SESSION_SCENE_MEDIA:
            return "AUDIO_SESSION_SCENE_MEDIA";
        case AUDIO_SESSION_SCENE_GAME:
            return "AUDIO_SESSION_SCENE_GAME";
        case AUDIO_SESSION_SCENE_VOICE_COMMUNICATION:
            return "AUDIO_SESSION_SCENE_VOICE_COMMUNICATION";
        default:
            return "UNKNOWN";
    }
}

// 初始化音频会话管理器
OH_AudioCommon_Result InitAudioSessionManager() {
    std::cout << "=== 步骤1: 获取音频会话管理器 ===" << std::endl;
    
    OH_AudioCommon_Result result = OH_AudioManager_GetAudioSessionManager(&g_audioSessionManager);
    
    if (result == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "AudioSessionManager创建成功" << std::endl;
    } else {
        std::cout << "AudioSessionManager创建失败: " << ErrorCodeToString(result) << std::endl;
        return result;
    }
    
    return AUDIOCOMMON_RESULT_SUCCESS;
}

// 注册回调函数
OH_AudioCommon_Result RegisterCallbacks() {
    std::cout << "\n=== 步骤2: 注册回调函数 ===" << std::endl;
    
    // 注册音频会话停用事件回调
    OH_AudioCommon_Result result1 = OH_AudioSessionManager_RegisterSessionDeactivatedCallback(
        g_audioSessionManager, 
        AudioSessionDeactivatedCallback
    );
    
    if (result1 == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "停用事件回调注册成功" << std::endl;
    } else {
        std::cout << "停用事件回调注册失败: " << ErrorCodeToString(result1) << std::endl;
    }
    
    // 注册音频会话状态变更事件回调(API version 20+)
    OH_AudioCommon_Result result2 = OH_AudioSessionManager_RegisterStateChangeCallback(
        g_audioSessionManager,
        AudioSessionStateChangedCallback
    );
    
    if (result2 == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "状态变更事件回调注册成功" << std::endl;
    } else {
        std::cout << "状态变更事件回调注册失败: " << ErrorCodeToString(result2) << std::endl;
    }
    
    return (result1 == AUDIOCOMMON_RESULT_SUCCESS && result2 == AUDIOCOMMON_RESULT_SUCCESS) 
           ? AUDIOCOMMON_RESULT_SUCCESS : result1;
}

// 设置音频会话场景参数
OH_AudioCommon_Result SetAudioSessionScene(OH_AudioSession_Scene scene) {
    std::cout << "\n=== 步骤3: 设置音频会话场景参数 ===" << std::endl;
    
    OH_AudioCommon_Result result = OH_AudioSessionManager_SetScene(g_audioSessionManager, scene);
    
    if (result == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "场景参数设置成功: " << SceneToString(scene) << std::endl;
    } else {
        std::cout << "场景参数设置失败: " << ErrorCodeToString(result) << std::endl;
        return result;
    }
    
    return AUDIOCOMMON_RESULT_SUCCESS;
}

// 激活音频会话
OH_AudioCommon_Result ActivateAudioSession(OH_AudioSession_ConcurrencyMode mode) {
    std::cout << "\n=== 步骤4: 激活音频会话 ===" << std::endl;
    
    // 设置音频并发模式
    OH_AudioSession_Strategy strategy;
    strategy.concurrencyMode = mode;
    
    std::cout << "音频并发模式: " << ConcurrencyModeToString(mode) << std::endl;
    
    // 激活音频会话
    OH_AudioCommon_Result result = OH_AudioSessionManager_ActivateAudioSession(
        g_audioSessionManager, 
        &strategy
    );
    
    if (result == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "音频会话激活成功" << std::endl;
        g_isPlaying = true;
    } else {
        std::cout << "音频会话激活失败: " << ErrorCodeToString(result) << std::endl;
        return result;
    }
    
    // 检查音频会话是否已激活
    bool isActivated = OH_AudioSessionManager_IsAudioSessionActivated(g_audioSessionManager);
    std::cout << "音频会话激活状态: " << (isActivated ? "已激活" : "未激活") << std::endl;
    
    return AUDIOCOMMON_RESULT_SUCCESS;
}

// 启用混音播放下静音建议通知(API version 23+)
OH_AudioCommon_Result EnableMuteSuggestion(bool enable) {
    std::cout << "\n=== 步骤5: 启用混音播放下静音建议通知 ===" << std::endl;
    
    OH_AudioCommon_Result result = OH_AudioSessionManager_EnableMuteSuggestionWhenMixWithOthers(
        g_audioSessionManager, 
        enable
    );
    
    if (result == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "静音建议通知启用成功: " << (enable ? "true" : "false") << std::endl;
    } else {
        std::cout << "静音建议通知启用失败: " << ErrorCodeToString(result) << std::endl;
        return result;
    }
    
    return AUDIOCOMMON_RESULT_SUCCESS;
}

// 设置音频会话行为参数(API version 24+)
OH_AudioCommon_Result SetAudioSessionBehavior(uint32_t behavior) {
    std::cout << "\n=== 步骤6: 设置音频会话行为参数 ===" << std::endl;
    
    OH_AudioCommon_Result result = OH_AudioSessionManager_SetBehavior(g_audioSessionManager, behavior);
    
    if (result == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "音频会话行为参数设置成功" << std::endl;
    } else {
        std::cout << "音频会话行为参数设置失败: " << ErrorCodeToString(result) << std::endl;
        return result;
    }
    
    // 设置行为参数后需重新激活音频会话
    OH_AudioSession_Strategy strategy;
    strategy.concurrencyMode = CONCURRENCY_PAUSE_OTHERS;
    
    result = OH_AudioSessionManager_ActivateAudioSession(g_audioSessionManager, &strategy);
    
    if (result == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "重新激活音频会话成功" << std::endl;
    } else {
        std::cout << "重新激活音频会话失败: " << ErrorCodeToString(result) << std::endl;
        return result;
    }
    
    return AUDIOCOMMON_RESULT_SUCCESS;
}

// 停用音频会话
OH_AudioCommon_Result DeactivateAudioSession() {
    std::cout << "\n=== 步骤7: 停用音频会话 ===" << std::endl;
    
    OH_AudioCommon_Result result = OH_AudioSessionManager_DeactivateAudioSession(g_audioSessionManager);
    
    if (result == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "音频会话停用成功" << std::endl;
        g_isPlaying = false;
    } else {
        std::cout << "音频会话停用失败: " << ErrorCodeToString(result) << std::endl;
        return result;
    }
    
    // 检查音频会话是否已停用
    bool isActivated = OH_AudioSessionManager_IsAudioSessionActivated(g_audioSessionManager);
    std::cout << "音频会话激活状态: " << (isActivated ? "已激活" : "未激活") << std::endl;
    
    return AUDIOCOMMON_RESULT_SUCCESS;
}

// 取消注册回调函数
OH_AudioCommon_Result UnregisterCallbacks() {
    std::cout << "\n=== 步骤8: 取消注册回调函数 ===" << std::endl;
    
    // 取消注册音频会话停用事件回调
    OH_AudioCommon_Result result1 = OH_AudioSessionManager_UnregisterSessionDeactivatedCallback(
        g_audioSessionManager,
        AudioSessionDeactivatedCallback
    );
    
    if (result1 == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "停用事件回调取消注册成功" << std::endl;
    } else {
        std::cout << "停用事件回调取消注册失败: " << ErrorCodeToString(result1) << std::endl;
    }
    
    // 取消注册音频会话状态变更事件回调
    OH_AudioCommon_Result result2 = OH_AudioSessionManager_UnregisterStateChangeCallback(
        g_audioSessionManager,
        AudioSessionStateChangedCallback
    );
    
    if (result2 == AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "状态变更事件回调取消注册成功" << std::endl;
    } else {
        std::cout << "状态变更事件回调取消注册失败: " << ErrorCodeToString(result2) << std::endl;
    }
    
    return (result1 == AUDIOCOMMON_RESULT_SUCCESS && result2 == AUDIOCOMMON_RESULT_SUCCESS) 
           ? AUDIOCOMMON_RESULT_SUCCESS : result1;
}

// 完整流程演示
void DemoFullProcess() {
    std::cout << "\n========================================" << std::endl;
    std::cout << "OHAudio音频会话管理完整流程演示" << std::endl;
    std::cout << "========================================" << std::endl;
    
    // 步骤1: 获取音频会话管理器
    if (InitAudioSessionManager() != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "初始化失败,退出演示" << std::endl;
        return;
    }
    
    // 步骤2: 注册回调函数
    if (RegisterCallbacks() != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "回调注册失败,但可继续演示" << std::endl;
    }
    
    // 步骤3: 设置音频会话场景参数(可选)
    if (SetAudioSessionScene(AUDIO_SESSION_SCENE_MEDIA) != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "场景设置失败,但可继续演示" << std::endl;
    }
    
    // 步骤4: 激活音频会话
    if (ActivateAudioSession(CONCURRENCY_MIX_WITH_OTHERS) != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "激活失败,退出演示" << std::endl;
        UnregisterCallbacks();
        return;
    }
    
    // 模拟播放一段时间
    std::cout << "\n模拟播放10秒..." << std::endl;
    for (int i = 0; i < 10 && g_isPlaying; i++) {
        std::cout << "播放第 " << (i+1) << " 秒,播放状态: " << (g_isPlaying ? "播放中" : "已停止") << std::endl;
    }
    
    // 步骤7: 停用音频会话
    if (DeactivateAudioSession() != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "停用失败" << std::endl;
    }
    
    // 步骤8: 取消注册回调函数
    if (UnregisterCallbacks() != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "回调取消注册失败" << std::endl;
    }
    
    std::cout << "\n演示完成!" << std::endl;
    std::cout << "========================================" << std::endl;
}

// 直播场景示例(避免画面中断)
void DemoLiveStreamScenario() {
    std::cout << "\n========================================" << std::endl;
    std::cout << "直播场景示例: 避免画面中断" << std::endl;
    std::cout << "========================================" << std::endl;
    
    if (InitAudioSessionManager() != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "初始化失败" << std::endl;
        return;
    }
    
    RegisterCallbacks();
    
    if (SetAudioSessionScene(AUDIO_SESSION_SCENE_MEDIA) != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "场景设置失败" << std::endl;
    }
    
    // 设置音频会话行为参数: 被打断时保持静音播放，避免直播画面中断
    uint32_t behavior = 0x01; // MUTE_WHEN_INTERRUPTED
    if (SetAudioSessionBehavior(behavior) != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "行为参数设置失败" << std::endl;
    }
    
    if (ActivateAudioSession(CONCURRENCY_PAUSE_OTHERS) != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "激活失败" << std::endl;
        UnregisterCallbacks();
        return;
    }
    
    std::cout << "直播音频会话已激活,当被打断时会保持静音播放而非暂停" << std::endl;
    std::cout << "这样可以避免直播画面中断" << std::endl;
    
    std::cout << "\n模拟直播播放..." << std::endl;
    for (int i = 0; i < 5 && g_isPlaying; i++) {
        std::cout << "直播第 " << (i+1) << " 秒" << std::endl;
    }
    
    DeactivateAudioSession();
    UnregisterCallbacks();
    
    std::cout << "\n直播场景演示完成!" << std::endl;
    std::cout << "========================================" << std::endl;
}

// 游戏场景示例(混音播放)
void DemoGameScenario() {
    std::cout << "\n========================================" << std::endl;
    std::cout << "游戏场景示例: 混音播放" << std::endl;
    std::cout << "========================================" << std::endl;
    
    if (InitAudioSessionManager() != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "初始化失败" << std::endl;
        return;
    }
    
    RegisterCallbacks();
    
    if (SetAudioSessionScene(AUDIO_SESSION_SCENE_GAME) != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "场景设置失败" << std::endl;
    }
    
    // 启用混音播放下静音建议通知
    if (EnableMuteSuggestion(true) != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "静音建议启用失败" << std::endl;
    }
    
    // 激活音频会话(混音模式)
    if (ActivateAudioSession(CONCURRENCY_MIX_WITH_OTHERS) != AUDIOCOMMON_RESULT_SUCCESS) {
        std::cout << "激活失败" << std::endl;
        UnregisterCallbacks();
        return;
    }
    
    std::cout << "游戏音频会话已激活,采用混音播放模式" << std::endl;
    std::cout << "当其他应用播放非混音音频时,会收到静音建议通知" << std::endl;
    std::cout << "应用可选择静音或继续混音播放" << std::endl;
    
    std::cout << "\n模拟游戏播放..." << std::endl;
    for (int i = 0; i < 5 && g_isPlaying; i++) {
        std::cout << "游戏第 " << (i+1) << " 秒" << std::endl;
    }
    
    DeactivateAudioSession();
    UnregisterCallbacks();
    
    std::cout << "\n游戏场景演示完成!" << std::endl;
    std::cout << "========================================" << std::endl;
}

// 主函数
int main() {
    std::cout << "OHAudio音频会话管理示例程序" << std::endl;
    std::cout << "API版本: HarmonyOS API 12-24" << std::endl;
    std::cout << "语言: C++" << std::endl;
    
    DemoFullProcess();
    DemoLiveStreamScenario();
    DemoGameScenario();
    
    std::cout << "\n所有演示完成!" << std::endl;
    
    return 0;
}
