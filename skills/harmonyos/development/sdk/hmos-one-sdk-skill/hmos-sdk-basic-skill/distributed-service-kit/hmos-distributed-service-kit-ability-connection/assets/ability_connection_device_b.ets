import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { abilityConnectionManager } from '@kit.DistributedServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'AbilityConnectionDeviceB';
const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  private sessionId: number = -1;
  
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'Ability onCreate');
  }
  
  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onDestroy');
    if (this.sessionId !== -1) {
      this.cleanupSession();
    }
  }
  
  // 设备A调用connect()后，设备B的应用会通过协同方式被拉起，拉起时触发协同生命周期函数onCollaborate()，可在该接口中配置createAbilityConnectionSession()和acceptConnect()的调用
  onCollaborate(wantParam: Record<string, Object>): AbilityConstant.CollaborateResult {
    hilog.info(DOMAIN, TAG, 'onCollaborate triggered');
    
    try {
      const collabParam = wantParam['ohos.extra.param.key.supportCollaborateIndex'] as Record<string, Object>;
      if (!collabParam) {
        hilog.error(DOMAIN, TAG, 'No collaboration parameters found');
        return AbilityConstant.CollaborateResult.REJECT;
      }
      
      const sessionId = this.createSessionFromCollabParam(collabParam);
      if (sessionId === -1) {
        hilog.error(DOMAIN, TAG, 'Failed to create session from collaboration parameters');
        return AbilityConstant.CollaborateResult.REJECT;
      }
      
      this.sessionId = sessionId;
      this.registerEventListeners(sessionId);
      
      const collabToken = collabParam['ohos.dms.collabToken'] as string;
      if (!collabToken) {
        hilog.error(DOMAIN, TAG, 'No collaboration token found');
        return AbilityConstant.CollaborateResult.REJECT;
      }
      
      // 设备B在创建会话成功并获得sessionId后，调用acceptConnect接受连接（sink侧进行ability的连接）
      abilityConnectionManager.acceptConnect(sessionId, collabToken).then(() => {
        hilog.info(DOMAIN, TAG, 'acceptConnect succeeded');
        AppStorage.setOrCreate<number>('sessionId', sessionId);
      }).catch((err) => {
        const error = err as BusinessError;
        hilog.error(DOMAIN, TAG, `acceptConnect failed: code=${error.code}, message=${error.message}`);
        this.cleanupSession();
      });
      
      return AbilityConstant.CollaborateResult.ACCEPT;
      
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `onCollaborate error: code=${error.code}, message=${error.message}`);
      return AbilityConstant.CollaborateResult.REJECT;
    }
  }
  
  createSessionFromCollabParam(collabParam: Record<string, Object>): number {
    let sessionId = -1;
    
    try {
      const peerInfo = collabParam['PeerInfo'] as abilityConnectionManager.PeerInfo;
      if (!peerInfo) {
        hilog.error(DOMAIN, TAG, 'PeerInfo not found in collaboration parameters');
        return sessionId;
      }
      
      hilog.info(DOMAIN, TAG, `PeerInfo: deviceId=${peerInfo.deviceId}, bundleName=${peerInfo.bundleName}, abilityName=${peerInfo.abilityName}`);
      
      const options = collabParam['ConnectOption'] as abilityConnectionManager.ConnectOptions;
      if (!options) {
        hilog.error(DOMAIN, TAG, 'ConnectOptions not found in collaboration parameters');
        return sessionId;
      }
      
      // 设备B从协同参数中获取peerInfo和ConnectOption，创建会话并获得sessionId
      sessionId = abilityConnectionManager.createAbilityConnectionSession(
        'collabTestService',
        this.context,
        peerInfo,
        options
      );
      
      hilog.info(DOMAIN, TAG, `Session created successfully, sessionId=${sessionId}`);
      
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `createSessionFromCollabParam failed: code=${error.code}, message=${error.message}`);
    }
    
    return sessionId;
  }
  
  // 在应用创建会话成功并获得sessionId后，调用on()方法进行对应事件的监听
  registerEventListeners(sessionId: number): void {
    abilityConnectionManager.on('connect', sessionId, (callbackInfo) => {
      hilog.info(DOMAIN, TAG, `Connect event received, sessionId=${callbackInfo.sessionId}`);
      AppStorage.setOrCreate<string>('connectionState', 'connected');
    });
    
    abilityConnectionManager.on('disconnect', sessionId, (callbackInfo) => {
      hilog.info(DOMAIN, TAG, `Disconnect event received, sessionId=${callbackInfo.sessionId}`);
      AppStorage.setOrCreate<string>('connectionState', 'disconnected');
      
      if (callbackInfo.reason) {
        hilog.info(DOMAIN, TAG, `Disconnect reason: ${callbackInfo.reason}`);
        
        // DisconnectReason：PEER_APP_CLOSE_COLLABORATION表示对端应用主动关闭了协作；PEER_APP_EXIT表示对端应用退出；NETWORK_DISCONNECTED表示网络断开
        switch (callbackInfo.reason) {
          case abilityConnectionManager.DisconnectReason.PEER_APP_CLOSE_COLLABORATION:
            hilog.info(DOMAIN, TAG, 'Peer app closed collaboration');
            break;
          case abilityConnectionManager.DisconnectReason.PEER_APP_EXIT:
            hilog.info(DOMAIN, TAG, 'Peer app exited');
            break;
          case abilityConnectionManager.DisconnectReason.NETWORK_DISCONNECTED:
            hilog.info(DOMAIN, TAG, 'Network disconnected');
            break;
        }
      }
    });
    
    abilityConnectionManager.on('receiveMessage', sessionId, (callbackInfo) => {
      hilog.info(DOMAIN, TAG, `Message received, sessionId=${callbackInfo.sessionId}`);
      
      if (callbackInfo.msg) {
        hilog.info(DOMAIN, TAG, `Received message: ${callbackInfo.msg}`);
        AppStorage.setOrCreate<string>('receivedMessage', callbackInfo.msg);
        
        this.processReceivedMessage(callbackInfo.msg);
      }
    });
    
    abilityConnectionManager.on('receiveData', sessionId, (callbackInfo) => {
      hilog.info(DOMAIN, TAG, `Data received, sessionId=${callbackInfo.sessionId}`);
      
      if (callbackInfo.data) {
        hilog.info(DOMAIN, TAG, `Received data size: ${callbackInfo.data.byteLength} bytes`);
        AppStorage.setOrCreate<number>('receivedDataSize', callbackInfo.data.byteLength);
        
        this.processReceivedData(callbackInfo.data);
      }
    });
    
    hilog.info(DOMAIN, TAG, 'Event listeners registered successfully');
  }
  
  processReceivedMessage(message: string): void {
    hilog.info(DOMAIN, TAG, `Processing received message: ${message}`);
    
    const responseMessage = `Device B received: ${message}`;
    this.sendResponse(responseMessage);
  }
  
  processReceivedData(data: ArrayBuffer): void {
    try {
      const decoder = new TextDecoder();
      const decodedString = decoder.decode(data);
      hilog.info(DOMAIN, TAG, `Decoded data: ${decodedString}`);
      
      const responseData = encoder.encode(`Device B processed: ${decodedString}`);
      this.sendDataResponse(responseData.buffer as ArrayBuffer);
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `processReceivedData failed: ${error.message}`);
    }
  }
  
  sendResponse(message: string): void {
    if (this.sessionId === -1) {
      hilog.error(DOMAIN, TAG, 'Invalid sessionId');
      return;
    }
    
    // sendMessage的msg内容最大限制1KB
    if (message.length > 1024) {
      hilog.error(DOMAIN, TAG, 'Response message exceeds 1KB limit');
      return;
    }
    
    // 发送文本信息到对端设备
    abilityConnectionManager.sendMessage(this.sessionId, message).then(() => {
      hilog.info(DOMAIN, TAG, `Response sent successfully: ${message}`);
    }).catch((err) => {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `sendMessage failed: code=${error.code}, message=${error.message}`);
    });
  }
  
  sendDataResponse(data: ArrayBuffer): void {
    if (this.sessionId === -1) {
      hilog.error(DOMAIN, TAG, 'Invalid sessionId');
      return;
    }
    
    // 发送ArrayBuffer字节流数据到对端设备
    abilityConnectionManager.sendData(this.sessionId, data).then(() => {
      hilog.info(DOMAIN, TAG, `Data response sent successfully, size=${data.byteLength} bytes`);
    }).catch((err) => {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `sendData failed: code=${error.code}, message=${error.message}`);
    });
  }
  
  cleanupSession(): void {
    if (this.sessionId === -1) {
      hilog.info(DOMAIN, TAG, 'No active session to cleanup');
      return;
    }
    
    try {
      // off取消事件的监听
      abilityConnectionManager.off('connect', this.sessionId);
      abilityConnectionManager.off('disconnect', this.sessionId);
      abilityConnectionManager.off('receiveMessage', this.sessionId);
      abilityConnectionManager.off('receiveData', this.sessionId);
      
      // 断开ability的连接
      abilityConnectionManager.disconnect(this.sessionId);
      hilog.info(DOMAIN, TAG, 'Disconnected from remote device');
      
      // 销毁应用间的会话
      abilityConnectionManager.destroyAbilityConnectionSession(this.sessionId);
      hilog.info(DOMAIN, TAG, 'Session destroyed');
      
      this.sessionId = -1;
      
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `cleanupSession failed: code=${error.code}, message=${error.message}`);
    }
  }
}