import contentembeddemo from 'libcontentembeddemo.so';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct Index {
  @State message: string = 'Content Embed Client Demo';
  @State logInfo: string = '';

  aboutToAppear(): void {
    this.appendLog('Content Embed Client Demo loaded');
  }

  private appendLog(msg: string): void {
    const now = new Date();
    const time = `${now.getHours()}:${now.getMinutes()}:${now.getSeconds()}`;
    this.logInfo = `[${time}] ${msg}\n` + this.logInfo;
  }

  private receiveContext(): void {
    try {
      // 获取UIAbility Context
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      // 调用Native接口，将Context传到C++侧处理
      const result: boolean = contentembeddemo.receiveContext(context);
      this.appendLog(`receiveContext result: ${result}`);
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      this.appendLog(`receiveContext error: ${JSON.stringify(error)}`);
    }
  }

  private queryFormats(): void {
    try {
      const result: boolean = contentembeddemo.queryFormats('zh-CN');
      this.appendLog(`queryFormats result: ${result}`);
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      this.appendLog(`queryFormats error: ${JSON.stringify(error)}`);
    }
  }

  private createDocumentByOeid(): void {
    try {
      const result: boolean = contentembeddemo.createDocument('test_oeid', 0);
      this.appendLog(`createDocumentByOeid result: ${result}`);
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      this.appendLog(`createDocumentByOeid error: ${JSON.stringify(error)}`);
    }
  }

  private createDocumentByFile(): void {
    try {
      const result: boolean = contentembeddemo.createDocument('/data/test.txt', 1);
      this.appendLog(`createDocumentByFile result: ${result}`);
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      this.appendLog(`createDocumentByFile error: ${JSON.stringify(error)}`);
    }
  }

  private loadDocumentFromFile(): void {
    try {
      const result: boolean = contentembeddemo.createDocument('/data/test.oe', 2);
      this.appendLog(`loadDocumentFromFile result: ${result}`);
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      this.appendLog(`loadDocumentFromFile error: ${JSON.stringify(error)}`);
    }
  }

  build() {
    Column() {
      Text(this.message)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 30, bottom: 20 })

      Button('1. Receive Context')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(() => {
          this.receiveContext();
        })

      Button('2. Query Formats')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(() => {
          this.queryFormats();
        })

      Button('3. Create Document By OEID')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(() => {
          this.createDocumentByOeid();
        })

      Button('4. Create Document By File')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(() => {
          this.createDocumentByFile();
        })

      Button('5. Load Document From File')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(() => {
          this.loadDocumentFromFile();
        })

      Scroll() {
        Text(this.logInfo)
          .fontSize(12)
          .fontColor('#333333')
          .padding(10)
          .width('100%')
      }
      .layoutWeight(1)
      .width('90%')
      .margin({ bottom: 20 })
      .backgroundColor('#F5F5F5')
      .borderRadius(8)
    }
    .height('100%')
    .width('100%')
  }
}
