import { BusinessError } from "@kit.BasicServicesKit";
import { localChatModel } from '@kit.DataAugmentationKit'
import { common } from '@kit.AbilityKit'

@Entry
@Component
struct Index {
  @State title: string = '端侧大模型问答助手';
  @State isStreamMode: boolean = true;
  @State messages: string[] = [];
  @State inputText: string = '';
  @State initFlag: boolean = false;
  @State isProcessing: boolean = false;
  @State assistantContent: string = '';
  @State chatCounter: number = 0;

  onPageShow() {
    this.initModel();
  }

  private async initModel(): Promise<void> {
    try {
      // 初始化端侧问答模型，拉起模型管理应用
      await localChatModel.init();
      this.initFlag = true;
      this.messages = [...this.messages, '模型初始化完成！'];
    } catch (err) {
      const error = err as BusinessError;
      this.initFlag = false;
      this.messages = [...this.messages, `模型初始化出错: ${error.message}`];
    }
  }

  private async doChat(questionId: number): Promise<void> {
    if (!this.inputText.trim() || this.isProcessing) {
      return;
    }
    const userQuestion = this.inputText.trim();
    this.inputText = '';
    this.messages = [...this.messages, `用户: ${userQuestion}`];
    this.assistantContent = '思考中...';
    this.isProcessing = true;

    // 问题信息：questionId取值范围[0,65535]，content为问题内容，建议不超过4500字节
    const questionInfo: localChatModel.QuestionInfo = {
      questionId: questionId,
      content: userQuestion
    };
    // 问答配置：isStream为true表示流式问答，为false表示非流式问答
    const localConfig: localChatModel.Config = {
      isStream: this.isStreamMode
    };

    // 回调函数：流式模式下回调会被多次调用，需累加ans.content，直到ans.isFinished为true
    const localChatCallback = async (err: BusinessError, ans: localChatModel.Answer): Promise<void> => {
      if (err) {
        this.isProcessing = false;
        this.messages = [...this.messages, `错误: ${err.message}`];
        return;
      }
      // ans.content为回答内容
      if (ans.content && ans.content.trim() !== '') {
        if (this.assistantContent === '思考中...') {
          this.assistantContent = '';
        }
        this.assistantContent += ans.content;
      }
      // ans.isFinished为true表示回答完成
      if (ans.isFinished) {
        this.messages = [...this.messages, `助手: ${this.assistantContent}`];
        this.isProcessing = false;
      }
    };

    try {
      // 对端侧问答模型进行问答，调用chat前需先调用init初始化模型
      localChatModel.chat(questionInfo, localConfig, localChatCallback);
    } catch (err) {
      const error = err as BusinessError;
      this.messages = [...this.messages, `错误: ${error.message}`];
      this.isProcessing = false;
    }
  }

  build() {
    Column() {
      Text(this.title)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin(20)

      Text(this.initFlag ? '已就绪' : '未就绪')
        .fontSize(14)
        .fontColor(this.initFlag ? Color.Green : Color.Red)
        .margin(10)

      Scroll() {
        Column() {
          ForEach(this.messages, (msg: string) => {
            Text(msg)
              .fontSize(16)
              .margin(5)
              .width('90%')
          })
          if (this.isProcessing) {
            Text(this.assistantContent)
              .fontSize(16)
              .margin(5)
              .width('90%')
          }
        }
      }
      .height('60%')

      Row() {
        TextInput({ text: this.inputText, placeholder: '请输入您的问题...' })
          .width('70%')
          .height(40)
          .onChange((value: string) => {
            this.inputText = value;
          })

        Button('发送')
          .width('25%')
          .height(40)
          .onClick(() => {
            if (!this.isProcessing && this.inputText.trim() !== '') {
              const chatId = this.chatCounter++;
              this.doChat(chatId);
            }
          })
      }
      .width('90%')
      .margin(10)
    }
    .width('100%')
    .height('100%')
  }
}
