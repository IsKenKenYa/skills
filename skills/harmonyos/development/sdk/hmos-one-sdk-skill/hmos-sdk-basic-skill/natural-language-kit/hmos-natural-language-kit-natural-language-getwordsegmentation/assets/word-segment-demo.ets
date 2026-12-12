// 导入必要模块
import { textProcessing } from '@kit.NaturalLanguageKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct WordSegmentDemo {
  @State inputText: string = '';
  @State outputText: string = '';
  @State isLoading: boolean = false;
  @State errorMessage: string = '';

  build() {
    Column() {
      Text('文本分词演示')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })

      TextInput({ placeholder: '请输入文本（最多1000字符）' })
        .height(40)
        .fontSize(16)
        .width('90%')
        .margin(10)
        .onChange((value: string) => {
          this.inputText = value;
          this.errorMessage = '';
          if (value.length > 1000) {
            this.errorMessage = '提示：文本超过1000字符，将自动截取前1000字符';
          }
        })

      if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(14)
          .fontColor('#FF9800')
          .margin({ bottom: 10 })
      }

      Row() {
        Button('获取分词结果')
          .type(ButtonType.Capsule)
          .fontColor(Color.White)
          .width('45%')
          .margin(10)
          .enabled(!this.isLoading)
          .onClick(() => {
            this.performWordSegmentation();
          })

        Button('清空')
          .type(ButtonType.Capsule)
          .fontColor(Color.White)
          .backgroundColor('#666666')
          .width('45%')
          .margin(10)
          .onClick(() => {
            this.clearInput();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      if (this.isLoading) {
        LoadingProgress()
          .size(50)
          .margin(20)
      }

      Scroll() {
        Text(this.outputText)
          .fontSize(16)
          .width('90%')
          .margin(10)
      }
      .height('40%')
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .backgroundColor('#F5F5F5')
  }

  private async performWordSegmentation(): Promise<void> {
    // 前置校验：输入文本不能为空
    if (!this.inputText || this.inputText.trim().length === 0) {
      this.outputText = '错误：请输入文本';
      return;
    }

    this.isLoading = true;
    this.errorMessage = '';
    this.outputText = '正在处理...';

    try {
      let textToProcess = this.inputText;
      // 文本过长降级处理：文本长度不超过1000字符
      if (textToProcess.length > 1000) {
        textToProcess = textToProcess.substring(0, 1000);
        console.warn('文本过长，已截取前1000字符');
      }

      // 调用分词API，创建分词实例并初始化引擎，使用Promise异步回调
      const segments = await textProcessing.getWordSegment(textToProcess);
      this.outputText = this.formatWordSegmentResult(segments);
      console.info('分词成功，结果数量:', segments.length);
    } catch (error) {
      const err = error as BusinessError;
      this.outputText = '';
      this.errorMessage = `错误: ${this.getErrorMessage(err.code)}`;
      console.error('分词失败:', `错误码: ${err.code}, 错误信息: ${err.message}`);
    } finally {
      this.isLoading = false;
    }
  }

  private formatWordSegmentResult(segments: textProcessing.WordSegment[]): string {
    if (!segments || segments.length === 0) {
      return '分词结果为空';
    }

    let output = `分词结果（共 ${segments.length} 个词）:\n\n`;
    segments.forEach((segment, index) => {
      output += `词[${index}]: ${segment.word}\n`;
      output += `  词性: ${segment.wordTag} (${this.getWordTagName(segment.wordTag)})\n\n`;
    });
    return output;
  }

  private getWordTagName(tag: string): string {
    // 词性标签参考wordTag词性表，常见词性：n(名词)、v(动词)、a(形容词)、r(代词)、m(数词)等
    const tagMap: Record<string, string> = {
      'n': '名词',
      'nr': '人名',
      'ns': '地名',
      'nt': '机构团体名',
      'v': '动词',
      'a': '形容词',
      'r': '代词',
      'm': '数词',
      'q': '量词',
      'd': '副词',
      'p': '介词',
      'c': '连词',
      'u': '助词',
      'w': '标点符号',
      'x': '字符串'
    };
    return tagMap[tag] || '未知';
  }

  private getErrorMessage(code: number): string {
    switch (code) {
      case 200:
        // 运行超时，当前存在大量请求无法及时处理
        return '运行超时，请稍后重试';
      case 401:
        // 参数校验失败，输入文本不符合要求
        return '参数校验失败，请检查输入文本';
      case 1011200001:
        // 运行失败，输入不符合要求或服务存在异常
        return '运行失败，请重试';
      case 1011200002:
        // 服务异常，系统服务异常
        return '服务异常，建议重启设备后重试';
      default:
        return `未知错误 (${code})`;
    }
  }

  private clearInput(): void {
    this.inputText = '';
    this.outputText = '';
    this.errorMessage = '';
  }
}