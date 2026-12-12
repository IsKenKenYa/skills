import { sendableContextManager } from '@kit.AbilityKit';

// Worker线程参数传递的Sendable对象：使用@Sendable装饰器标注，通过postMessageWithSharedSendable发送
@Sendable
export class SendableObject {
  constructor(sendableContext: sendableContextManager.SendableContext, data: string = '') {
    this.sendableContext = sendableContext;
    this.data = data;
  }
  
  private sendableContext: sendableContextManager.SendableContext;
  private data: string;
  
  public getSendableContext() {
    return this.sendableContext;
  }
  
  public getData() {
    return this.data;
  }
}