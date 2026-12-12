import { voipCall } from '@kit.CallServiceKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { resourceManager } from '@kit.LocalizationKit';

const DOMAIN = 0x0000;
const TAG = 'VoipCallAbility';

interface VoipCallContext {
  callId: string;
  userName: string;
  isVideo: boolean;
}

export default class VoipCallAbility extends UIAbility {
  private voipCallUiEventCallback: (data: voipCall.VoipCallUiEventInfo) => void = (data) => {
    this.handleVoipCallUiEvent(data);
  };

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'VoipCallAbility onCreate.');
    this.registerVoipCallUiEvent();
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'VoipCallAbility onDestroy.');
    this.unregisterVoipCallUiEvent();
  }

  // 为了感知到用户在横幅通知上做的接听、挂断、静音与解除静音等操作，应用需要注册voipCallUiEvent事件。建议在上报来电之前注册。
  private registerVoipCallUiEvent(): void {
    try {
      // 注册voipCallUiEvent事件
      voipCall.on('voipCallUiEvent', this.voipCallUiEventCallback);
      hilog.info(DOMAIN, TAG, 'Succeeded in registering voipCallUiEvent.');
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to register voipCallUiEvent: %{public}d %{public}s', e.code, e.message);
    }
  }

  // 通话结束后，应用不再需要感知到用户在通话横幅上的操作，可以解除voipCallUiEvent事件。
  private unregisterVoipCallUiEvent(): void {
    try {
      // 解除voipCallUiEvent事件
      voipCall.off('voipCallUiEvent', this.voipCallUiEventCallback);
      hilog.info(DOMAIN, TAG, 'Succeeded in unregistering voipCallUiEvent.');
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to unregister voipCallUiEvent: %{public}d %{public}s', e.code, e.message);
    }
  }

  // 应用内部建立通话连接之后，需要向Call Service Kit上报来电，并携带通话信息。如果当时应用在后台，系统会展示来电横幅。
  async reportIncomingCall(callId: string, userName: string, isVideo: boolean): Promise<void> {
    if (!callId || callId.trim().length === 0) {
      hilog.error(DOMAIN, TAG, 'callId is empty, cannot report incoming call.');
      return;
    }

    try {
      const userProfile: image.PixelMap = await this.createUserProfile();
      // 构造上报来电的参数
      const voipCallAttribute: voipCall.VoipCallAttribute = {
        callId: callId,
        voipCallType: isVideo ? voipCall.VoipCallType.VOIP_CALL_VIDEO : voipCall.VoipCallType.VOIP_CALL_VOICE,
        userName: userName,
        userProfile: userProfile,
        abilityName: 'VoipCallAbility',
        voipCallState: voipCall.VoipCallState.VOIP_CALL_STATE_RINGING,
        showBannerForIncomingCall: true,
        // 对于视频通话，可以通过参数isVoiceAnswerSupported指定是否允许语音接听
        isVoiceAnswerSupported: isVideo ? false : true
      };

      // 上报来电。如果应用来电消息建立失败，需调用reportIncomingCallError通知来电建立失败。
      const errorReason: voipCall.ErrorReason = await voipCall.reportIncomingCall(voipCallAttribute);
      if (errorReason === voipCall.ErrorReason.ERROR_NONE) {
        hilog.info(DOMAIN, TAG, 'Succeeded in reporting the incoming call, callId: %{public}s', callId);
      } else {
        hilog.error(DOMAIN, TAG, 'Failed to report incoming call, errorReason: %{public}d', errorReason);
        await this.handleReportIncomingCallError(callId, errorReason);
      }
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Exception in reportIncomingCall: %{public}d %{public}s', e.code, e.message);
    }
  }

  private async handleReportIncomingCallError(callId: string, errorReason: voipCall.ErrorReason): Promise<void> {
    switch (errorReason) {
      case voipCall.ErrorReason.CELLULAR_CALL_EXISTS:
        // 当前已存在蜂窝通话。
        hilog.warn(DOMAIN, TAG, 'Cellular call exists, cannot report voip call.');
        break;
      case voipCall.ErrorReason.VOIP_CALL_EXISTS:
        // 当前已存在其他应用内通话。
        hilog.warn(DOMAIN, TAG, 'Another voip call exists.');
        break;
      case voipCall.ErrorReason.INVALID_CALL:
        // 通话无效，比如传入的callId未通过校验等。
        hilog.warn(DOMAIN, TAG, 'Invalid call, callId may not pass validation.');
        break;
      case voipCall.ErrorReason.USER_ANSWER_CELLULAR_FIRST:
        // 用户选择接听蜂窝。
        hilog.warn(DOMAIN, TAG, 'User chose to answer cellular call first.');
        break;
      default:
        try {
          // 来电消息建立失败原因：通话连接建立失败。
          await voipCall.reportIncomingCallError(callId, voipCall.VoipCallFailureCause.CONNECTION_FAILED);
          hilog.info(DOMAIN, TAG, 'Reported incoming call error for callId: %{public}s', callId);
        } catch (err) {
          const e: BusinessError = err as BusinessError;
          hilog.error(DOMAIN, TAG, 'Failed to report incoming call error: %{public}d', e.code);
        }
    }
  }

  private async createUserProfile(): Promise<image.PixelMap> {
    try {
      const resourceMgr: resourceManager.ResourceManager = this.context.resourceManager;
      const fileData: Uint8Array = await resourceMgr.getRawFileContent('avatar.png');
      const buffer = fileData.buffer;
      const imageSource: image.ImageSource = image.createImageSource(buffer);
      const pixelMap: image.PixelMap = await imageSource.createPixelMap({
        desiredSize: { width: 112, height: 112 }
      });
      return pixelMap;
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Failed to load avatar, use fallback: %{public}s', e.message);
      return image.createPixelMapSync(new ArrayBuffer(100), { size: { width: 90, height: 90 } });
    }
  }

  private handleVoipCallUiEvent(data: voipCall.VoipCallUiEventInfo): void {
    if (!data) {
      hilog.warn(DOMAIN, TAG, 'Received empty voipCallUiEvent data.');
      return;
    }
    hilog.info(DOMAIN, TAG, 'voipCallUiEvent: callId=%{public}s, event=%{public}d', data.callId, data.voipCallUiEvent);

    switch (data.voipCallUiEvent) {
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_VOICE_ANSWER:
        this.handleVoiceAnswer(data.callId);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_VIDEO_ANSWER:
        this.handleVideoAnswer(data.callId);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_REJECT:
        this.handleReject(data.callId);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_HANGUP:
        this.handleHangup(data.callId);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_MUTED:
        this.handleMute(data.callId, true);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_UNMUTED:
        this.handleMute(data.callId, false);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_MUTE_RINGTONE:
        hilog.info(DOMAIN, TAG, 'User muted ringtone for callId: %{public}s', data.callId);
        break;
      default:
        hilog.info(DOMAIN, TAG, 'Unhandled voipCallUiEvent: %{public}d', data.voipCallUiEvent);
    }
  }

  // 上报两次状态（推荐）：接听时先上报ANSWERED，应用内接听完成后再上报ACTIVE，系统会更新通话横幅。
  private async handleVoiceAnswer(callId: string): Promise<void> {
    try {
      // 立即向Call Service Kit上报answered状态
      await voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_ANSWERED);
      hilog.info(DOMAIN, TAG, 'Reported ANSWERED state for callId: %{public}s', callId);
      // ...在应用内完成接听
      await this.completeAppInternalAnswer(callId);
      // 应用内接听后，向Call Service Kit上报active状态，系统会更新通话横幅
      await voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_ACTIVE);
      hilog.info(DOMAIN, TAG, 'Reported ACTIVE state for callId: %{public}s', callId);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to handle voice answer: %{public}d %{public}s', e.code, e.message);
    }
  }

  private async handleVideoAnswer(callId: string): Promise<void> {
    try {
      // 立即向Call Service Kit上报answered状态
      await voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_ANSWERED);
      // ...在应用内完成接听
      await this.completeAppInternalAnswer(callId);
      // 上报通话状态改变，并指定通话类型为视频
      await voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_ACTIVE,
        voipCall.VoipCallType.VOIP_CALL_VIDEO);
      hilog.info(DOMAIN, TAG, 'Reported ACTIVE (video) state for callId: %{public}s', callId);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to handle video answer: %{public}d %{public}s', e.code, e.message);
    }
  }

  // 拒接：在应用内完成拒接，然后向Call Service Kit上报DISCONNECTED状态，系统会取消横幅通知。
  private async handleReject(callId: string): Promise<void> {
    try {
      // ...应用内完成拒接
      await this.completeAppInternalReject(callId);
      // 向Call Service Kit上报通话状态，系统会取消横幅通知
      await voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED);
      hilog.info(DOMAIN, TAG, 'Reported DISCONNECTED state (reject) for callId: %{public}s', callId);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to handle reject: %{public}d %{public}s', e.code, e.message);
    }
  }

  // 挂断：应用内完成挂断后，向Call Service Kit上报DISCONNECTED状态，系统会取消横幅通知。
  private async handleHangup(callId: string): Promise<void> {
    try {
      // ...应用内完成挂断
      await this.completeAppInternalHangup(callId);
      // 向Call Service Kit上报通话状态，系统会取消横幅通知
      await voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED);
      hilog.info(DOMAIN, TAG, 'Reported DISCONNECTED state (hangup) for callId: %{public}s', callId);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to handle hangup: %{public}d %{public}s', e.code, e.message);
    }
  }

  // 静音/解除静音：应用在完成静音后，应向Call Service Kit上报AUDIO_EVENT_MUTED音频状态。
  private async handleMute(callId: string, isMuted: boolean): Promise<void> {
    try {
      const audioEvent: voipCall.CallAudioEvent = isMuted
        ? voipCall.CallAudioEvent.AUDIO_EVENT_MUTED
        : voipCall.CallAudioEvent.AUDIO_EVENT_UNMUTED;
      // 向Call Service Kit上报静音/解除静音
      await voipCall.reportCallAudioEventChange(callId, audioEvent);
      hilog.info(DOMAIN, TAG, 'Reported audio event %{public}d for callId: %{public}s', audioEvent, callId);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to report audio event: %{public}d %{public}s', e.code, e.message);
    }
  }

  private async completeAppInternalAnswer(callId: string): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Completing app internal answer for callId: %{public}s', callId);
  }

  private async completeAppInternalReject(callId: string): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Completing app internal reject for callId: %{public}s', callId);
  }

  private async completeAppInternalHangup(callId: string): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Completing app internal hangup for callId: %{public}s', callId);
  }
}
