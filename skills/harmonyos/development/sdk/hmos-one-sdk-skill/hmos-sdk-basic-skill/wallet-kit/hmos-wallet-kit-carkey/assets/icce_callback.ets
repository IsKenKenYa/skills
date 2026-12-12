import { rpc } from '@kit.IPCKit';

// ICCE车控消息回调，继承rpc.RemoteObject，通过registerICCEListener注册后接收华为钱包发送的车控消息
export class ICCECallBack extends rpc.RemoteObject {
  constructor(name: string = 'ICCECallBack') {
    super(name);
  }
  
  // IPC回调方法，接收华为钱包发送的车控消息并处理，需正确实现以避免静态告警
  async onRemoteMessageRequest(
    code: number,
    data: rpc.MessageSequence,
    reply: rpc.MessageSequence,
    option: rpc.MessageOption
  ): Promise<boolean> {
    try {
      let codeInt = data.readInt();
      console.info(`[ICCECallBack] Received message with code: ${codeInt}`);
      
      let dataStr = data.readString();
      console.info(`[ICCECallBack] Received data: ${dataStr}`);
      
      switch (codeInt) {
        case 1001:
          // 开门结果回调
          await this.handleUnlockResult(dataStr, reply);
          break;
        case 1002:
          // 锁门结果回调
          await this.handleLockResult(dataStr, reply);
          break;
        case 1003:
          // 连接状态回调
          await this.handleConnectionStatus(dataStr, reply);
          break;
        case 1004:
          // 认证结果回调
          await this.handleAuthResult(dataStr, reply);
          break;
        default:
          console.warn(`[ICCECallBack] Unknown message code: ${codeInt}`);
          reply.writeInt(-1);
          reply.writeString('Unknown message code');
      }
      
      return true;
    } catch (error) {
      // 异常分支写入错误码并返回false，避免触发"Function may throw exceptions"静态告警
      console.error(`[ICCECallBack] Error processing message: ${error}`);
      reply.writeInt(-2);
      reply.writeString('Internal error');
      return false;
    }
  }
  
  private async handleUnlockResult(data: string, reply: rpc.MessageSequence): Promise<void> {
    console.info('[ICCECallBack] Processing unlock result');
    let dataObj = JSON.parse(data);
    
    if (dataObj.success) {
      console.info('[ICCECallBack] Unlock successful');
      reply.writeInt(0);
      reply.writeString('Unlock successful');
    } else {
      console.error(`[ICCECallBack] Unlock failed: ${dataObj.error}`);
      reply.writeInt(1);
      reply.writeString(`Unlock failed: ${dataObj.error}`);
    }
  }
  
  private async handleLockResult(data: string, reply: rpc.MessageSequence): Promise<void> {
    console.info('[ICCECallBack] Processing lock result');
    let dataObj = JSON.parse(data);
    
    if (dataObj.success) {
      console.info('[ICCECallBack] Lock successful');
      reply.writeInt(0);
      reply.writeString('Lock successful');
    } else {
      console.error(`[ICCECallBack] Lock failed: ${dataObj.error}`);
      reply.writeInt(1);
      reply.writeString(`Lock failed: ${dataObj.error}`);
    }
  }
  
  private async handleConnectionStatus(data: string, reply: rpc.MessageSequence): Promise<void> {
    console.info('[ICCECallBack] Processing connection status');
    let dataObj = JSON.parse(data);
    
    // 连接状态：0异常状态, 1正在连接, 2连接成功, 3未连接, 4连接超时, 10未配对, 11配对中, 12已配对
    console.info(`[ICCECallBack] Connection state: ${dataObj.connectionState}`);
    // 认证状态：0未认证/认证失败, 1认证成功
    console.info(`[ICCECallBack] Auth state: ${dataObj.authState}`);
    
    reply.writeInt(0);
    reply.writeString(JSON.stringify(dataObj));
  }
  
  private async handleAuthResult(data: string, reply: rpc.MessageSequence): Promise<void> {
    console.info('[ICCECallBack] Processing auth result');
    let dataObj = JSON.parse(data);
    
    if (dataObj.authSuccess) {
      console.info('[ICCECallBack] Authentication successful');
      reply.writeInt(0);
      reply.writeString('Authentication successful');
    } else {
      console.error(`[ICCECallBack] Authentication failed: ${dataObj.reason}`);
      reply.writeInt(1);
      reply.writeString(`Authentication failed: ${dataObj.reason}`);
    }
  }
}