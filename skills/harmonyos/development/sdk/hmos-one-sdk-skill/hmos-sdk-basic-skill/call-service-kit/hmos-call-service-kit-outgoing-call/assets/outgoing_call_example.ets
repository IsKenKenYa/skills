import { voipCall } from '@kit.CallServiceKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0x0000;
const TAG = 'OutgoingCallDemo';

interface OutgoingCallParams {
  callId: string;
  userName: string;
  callType: voipCall.VoipCallType;
  abilityName: string;
}

export default class OutgoingCallAbility extends UIAbility {
  private voipCallUiEventCallback: (data: voipCall.VoipCallUiEventInfo) => void = (data) => {
    this.handleVoipCallUiEvent(data);
  };

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'OutgoingCallAbility onCreate.');
    this.registerVoipCallUiEvent();
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'OutgoingCallAbility onNewWant.');
    if (want.parameters?.callId) {
      let callId = want.parameters.callId as string;
      let userName = (want.parameters.userName as string) ?? 'Unknown';
      let callType = (want.parameters.callType as number) === 1
        ? voipCall.VoipCallType.VOIP_CALL_VIDEO
        : voipCall.VoipCallType.VOIP_CALL_VOICE;
      this.startOutgoingCall(callId, userName, callType, 'OutgoingCallAbility');
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'OutgoingCallAbility onDestroy.');
    this.unregisterVoipCallUiEvent();
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, 'OutgoingCallAbility onWindowStageCreate.');
    windowStage.loadContent('pages/OutgoingCallPage', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load content. code: %{public}d, message: %{public}s', err.code, err.message);
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading content.');
    });
  }

  /**
   * 注册voipCallUiEvent事件，感知用户在实况窗上的静音/解除静音、挂断等操作。
   * 建议在上报去电之前注册。
   */
  private registerVoipCallUiEvent(): void {
    try {
      voipCall.on('voipCallUiEvent', this.voipCallUiEventCallback);
      hilog.info(DOMAIN, TAG, 'Succeeded in registering voipCallUiEvent.');
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to register voipCallUiEvent: %{public}d %{public}s', e.code, e.message);
    }
  }

  /**
   * 解除voipCallUiEvent事件。
   * 通话结束后调用。
   */
  private unregisterVoipCallUiEvent(): void {
    try {
      voipCall.off('voipCallUiEvent', this.voipCallUiEventCallback);
      hilog.info(DOMAIN, TAG, 'Succeeded in unregistering voipCallUiEvent.');
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to unregister voipCallUiEvent: %{public}d %{public}s', e.code, e.message);
    }
  }

  /**
   * 处理voipCallUiEvent回调事件。
   * 根据不同的事件类型执行对应的业务逻辑。
   */
  private handleVoipCallUiEvent(data: voipCall.VoipCallUiEventInfo): void {
    hilog.info(DOMAIN, TAG, 'VoipCallUiEvent received. callId: %{public}s, event: %{public}d', data.callId, data.voipCallUiEvent);

    switch (data.voipCallUiEvent) {
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_MUTED:
        this.onUserMute(data.callId);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_UNMUTED:
        this.onUserUnmute(data.callId);
        break;
      case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_HANGUP:
        this.onUserHangup(data.callId);
        break;
      default:
        hilog.info(DOMAIN, TAG, 'Unhandled voipCallUiEvent: %{public}d', data.voipCallUiEvent);
        break;
    }
  }

  /**
   * 用户在实况窗点击静音。
   * 应用内完成静音后，向Call Service Kit上报AUDIO_EVENT_MUTED。
   */
  private async onUserMute(callId: string): Promise<void> {
    try {
      // ...应用内完成静音逻辑
      await voipCall.reportCallAudioEventChange(callId, voipCall.CallAudioEvent.AUDIO_EVENT_MUTED);
      hilog.info(DOMAIN, TAG, 'Succeeded in reporting mute event. callId: %{public}s', callId);
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to report mute event: %{public}d %{public}s', e.code, e.message);
    }
  }

  /**
   * 用户在实况窗点击解除静音。
   * 应用内完成解除静音后，向Call Service Kit上报AUDIO_EVENT_UNMUTED。
   */
  private async onUserUnmute(callId: string): Promise<void> {
    try {
      // ...应用内完成解除静音逻辑
      await voipCall.reportCallAudioEventChange(callId, voipCall.CallAudioEvent.AUDIO_EVENT_UNMUTED);
      hilog.info(DOMAIN, TAG, 'Succeeded in reporting unmute event. callId: %{public}s', callId);
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to report unmute event: %{public}d %{public}s', e.code, e.message);
    }
  }

  /**
   * 用户在实况窗点击挂断。
   * 应用内完成挂断后，向Call Service Kit上报VOIP_CALL_STATE_DISCONNECTED。
   */
  private async onUserHangup(callId: string): Promise<void> {
    try {
      // ...应用内完成挂断逻辑
      await voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED);
      hilog.info(DOMAIN, TAG, 'Succeeded in reporting disconnected state. callId: %{public}s', callId);
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to report disconnected state: %{public}d %{public}s', e.code, e.message);
    }
  }

  /**
   * 发起去电。
   * 应用内部建立通话连接之后，向Call Service Kit上报去电。
   *
   * @param callId 应用内通话唯一ID
   * @param userName 用户昵称
   * @param callType 通话类型（语音/视频）
   * @param abilityName 接听后需加载的界面ability名称
   */
  public async startOutgoingCall(
    callId: string,
    userName: string,
    callType: voipCall.VoipCallType,
    abilityName: string
  ): Promise<boolean> {
    hilog.info(DOMAIN, TAG, 'startOutgoingCall. callId: %{public}s, userName: %{public}s', callId, userName);

    if (!callId || callId.trim().length === 0) {
      hilog.error(DOMAIN, TAG, 'callId is empty, cannot report outgoing call.');
      return false;
    }

    try {
      // 构建用户头像PixelMap（示例使用空数据，实际应从资源加载真实头像）
      let userProfile: image.PixelMap = this.createUserProfile();

      // 构建上报去电的参数
      // 注意：去电时voipCallState必须为VOIP_CALL_STATE_DIALING
      let voipCallAttribute: voipCall.VoipCallAttribute = {
        callId: callId,
        voipCallType: callType,
        userName: userName,
        userProfile: userProfile,
        abilityName: abilityName,
        voipCallState: voipCall.VoipCallState.VOIP_CALL_STATE_DIALING,
        showBannerForIncomingCall: true
      };

      // 向Call Service Kit上报去电
      let errorReason = await voipCall.reportOutgoingCall(voipCallAttribute);

      if (errorReason === voipCall.ErrorReason.ERROR_NONE) {
        hilog.info(DOMAIN, TAG, 'Succeeded in reporting the outgoing call.');
        return true;
      } else {
        hilog.error(DOMAIN, TAG, 'Failed to report the outgoing call. errorReason: %{public}d', errorReason);
        this.handleReportOutgoingCallError(errorReason);
        return false;
      }
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Exception in startOutgoingCall: %{public}d %{public}s', e.code, e.message);
      return false;
    }
  }

  /**
   * 对端接听后，上报通话状态为ACTIVE。
   * 系统会更新通话胶囊，开始展示通话计时。
   *
   * @param callId 与reportOutgoingCall携带的callId一致
   */
  public async reportCallAnswered(callId: string): Promise<void> {
    try {
      await voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_ACTIVE);
      hilog.info(DOMAIN, TAG, 'Succeeded in reporting ACTIVE state. callId: %{public}s', callId);
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to report ACTIVE state: %{public}d %{public}s', e.code, e.message);
    }
  }

  /**
   * 通话结束后，上报通话状态为DISCONNECTED并解除事件订阅。
   *
   * @param callId 与reportOutgoingCall携带的callId一致
   */
  public async endCall(callId: string): Promise<void> {
    try {
      await voipCall.reportCallStateChange(callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED);
      hilog.info(DOMAIN, TAG, 'Succeeded in reporting DISCONNECTED state. callId: %{public}s', callId);
      this.unregisterVoipCallUiEvent();
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to report DISCONNECTED state: %{public}d %{public}s', e.code, e.message);
    }
  }

  /**
   * 处理reportOutgoingCall返回的错误码。
   */
  private handleReportOutgoingCallError(errorReason: voipCall.ErrorReason): void {
    switch (errorReason) {
      case voipCall.ErrorReason.CELLULAR_CALL_EXISTS:
        hilog.error(DOMAIN, TAG, '当前已存在蜂窝通话，无法发起去电。');
        break;
      case voipCall.ErrorReason.VOIP_CALL_EXISTS:
        hilog.error(DOMAIN, TAG, '当前已存在其他应用内通话，无法发起去电。');
        break;
      case voipCall.ErrorReason.INVALID_CALL:
        hilog.error(DOMAIN, TAG, '通话无效，请检查callId等参数是否合法。');
        break;
      case voipCall.ErrorReason.USER_ANSWER_CELLULAR_FIRST:
        hilog.error(DOMAIN, TAG, '用户选择接听蜂窝通话。');
        break;
      default:
        hilog.error(DOMAIN, TAG, '未知错误，errorReason: %{public}d', errorReason);
        break;
    }
  }

  /**
   * 创建用户头像PixelMap。
   * 示例使用空数据创建，实际项目中应从资源文件加载真实头像。
   * 推荐图片大小为112x112px，最大不超过221x221px。
   */
  private createUserProfile(): image.PixelMap {
    // 示例：使用空ArrayBuffer创建占位PixelMap
    // 实际项目中应通过image.createImageSource从资源文件加载
    let pixelMap = image.createPixelMapSync(new ArrayBuffer(100), { size: { width: 112, height: 112 } });
    return pixelMap;
  }
}
