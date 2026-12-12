import { speechRecognizer } from '@kit.CoreSpeechKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { PromptAction } from '@kit.ArkUI';
import FileCapturer from '../utils/FileCapturer';

const TAG = 'AsrDemo';
let asrEngine: speechRecognizer.SpeechRecognitionEngine | undefined = undefined;

@Entry
@Component
struct Index {
  @State createCount: number = 0;
  @State generatedText: string = 'Default Text';
  private sessionId: string = '123456';
  private sessionId2: string = '1234567';
  private mFileCapturer: FileCapturer = new FileCapturer();

  build() {
    Column() {
      Scroll() {
        Column() {
          Row() {
            Column() {
              Text(this.generatedText)
                .fontColor($r('sys.color.ohos_id_color_text_secondary'))
            }
            .width('100%')
            .constraintSize({ minHeight: 100 })
            .border({ width: 1, radius: 5 })
            .backgroundColor('#d3d3d3')
            .padding(20)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 20, bottom: 20 })

          Button() {
            Text('CreateEngineByCallback')
              .fontColor(Color.White)
              .fontSize(20)
          }
          .type(ButtonType.Capsule)
          .backgroundColor('#0x317AE7')
          .width('80%')
          .height(50)
          .margin(10)
          .onClick(() => {
            this.createByCallback();
            this.createCount++;
            console.info(TAG, `CreateAsrEngine: createCount:${this.createCount}`);
            this.sleep(500).then(() => {
              this.setListener();
              this.showToast('CreateEngine succeeded!');
            }).catch((err: BusinessError) => {
              console.error(TAG, `Error in create engine: ${err}`);
              this.showToast('CreateEngine failed!');
            });
          })

          Button() {
            Text('startRecording')
              .fontColor(Color.White)
              .fontSize(20)
          }
          .type(ButtonType.Capsule)
          .backgroundColor('#0x317AE7')
          .width('80%')
          .height(50)
          .margin(10)
          .onClick(() => {
            this.startRecording();
            this.showToast('start Recording');
          })

          Button() {
            Text('audioToText')
              .fontColor(Color.White)
              .fontSize(20)
          }
          .type(ButtonType.Capsule)
          .backgroundColor('#0x317AE7')
          .width('80%')
          .height(50)
          .margin(10)
          .onClick(() => {
            void this.audioToText();
            this.showToast('start audioToText');
          })

          Button() {
            Text('queryLanguagesCallback')
              .fontColor(Color.White)
              .fontSize(20)
          }
          .type(ButtonType.Capsule)
          .backgroundColor('#0x317AE7')
          .width('80%')
          .height(50)
          .margin(10)
          .onClick(() => {
            try {
              this.queryLanguagesCallback();
              this.showToast('queryLanguages succeeded!');
            } catch (err) {
              let e = err as BusinessError;
              this.generatedText = `Failed to query language information. message: ${e.message}.`;
              this.showToast('queryLanguages failed!');
            }
          })

          Button() {
            Text('shutdown')
              .fontColor(Color.White)
              .fontSize(20)
          }
          .type(ButtonType.Capsule)
          .backgroundColor('#0x317AA7')
          .width('80%')
          .height(50)
          .margin(10)
          .onClick(() => {
            // 释放引擎
            try {
              asrEngine?.shutdown();
              this.generatedText = `The engine has been released.`;
              this.showToast('shutdown succeeded!');
            } catch (err) {
              let e = err as BusinessError;
              this.generatedText = `Failed to release engine. message: ${e.message}.`;
              this.showToast('shutdown failed!');
            }
          })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
    }
  }

  // 创建引擎，通过callback形式返回
  private createByCallback(): void {
    // 设置创建引擎参数
    let extraParam: Record<string, Object> = { 'locate': 'CN', 'recognizerMode': 'short' };
    let initParamsInfo: speechRecognizer.CreateEngineParams = {
      language: 'zh-CN',
      online: 1,
      extraParams: extraParam
    };
    // 调用createEngine方法
    speechRecognizer.createEngine(initParamsInfo, (err: BusinessError, speechRecognitionEngine:
      speechRecognizer.SpeechRecognitionEngine) => {
      if (!err) {
        console.info(TAG, 'succeeded in creating engine.');
        // 接收创建引擎的实例
        asrEngine = speechRecognitionEngine;
      } else {
        // 无法创建引擎时返回错误码1002200001，原因：语种不支持、模式不支持、初始化超时、资源不存在等导致创建引擎失败
        // 无法创建引擎时返回错误码1002200006，原因：引擎正在忙碌中，一般多个应用同时调用语音识别引擎时触发
        // 无法创建引擎时返回错误码1002200008，原因：引擎已被销毁
        console.error(TAG, `Failed to create engine. Message: ${err.message}.`);
      }
    });
  }

  // 查询语种信息，以callback形式返回
  private queryLanguagesCallback(): void {
    // 设置查询相关参数
    let languageQuery: speechRecognizer.LanguageQuery = {
      sessionId: this.sessionId
    };
    // 调用listLanguages方法
    asrEngine?.listLanguages(languageQuery, (err: BusinessError, languages: string[]) => {
      if (!err) {
        // 接收目前支持的语种信息
        console.info(TAG, `succeeded in listing languages, result: ${JSON.stringify(languages)}`);
        this.generatedText = `languages result: ${JSON.stringify(languages)}`;
      } else {
        console.error(TAG, `Failed to list languages. Message: ${err.message}.`);
        this.generatedText = `Failed to list languages. Message: ${err.message}.`;
      }
    });
  }

  private startListeningForRecording(): void {
    let audioParam: speechRecognizer.AudioInfo = {
      audioType: 'pcm', sampleRate: 16000, soundChannel: 1, sampleBit: 16  // audioInfo参数配置请参考AudioInfo
    };
    let extraParam: Record<string, Object> = {
      'recognitionMode': 0,  // 0：实时录音
      'vadBegin': 2000,
      'vadEnd': 3000,
      'maxAudioDuration': 20000
    };
    let recognizerParams: speechRecognizer.StartParams = {
      sessionId: this.sessionId,
      audioInfo: audioParam,
      extraParams: extraParam
    };
    console.info(TAG, 'startListening start');
    try {
      asrEngine?.startListening(recognizerParams);
    } catch (err) {
      let e = err as BusinessError;
      console.error(`error code: ${e.code}, message: ${e.message}.`);
    }
  }

  // 写音频流
  private async audioToText(): Promise<void> {
    try {
      this.setListener();
      let audioParam: speechRecognizer.AudioInfo = {
        audioType: 'pcm', sampleRate: 16000, soundChannel: 1, sampleBit: 16
      };
      let recognizerParams: speechRecognizer.StartParams = {
        sessionId: this.sessionId2,
        audioInfo: audioParam
      };
      asrEngine?.startListening(recognizerParams);
      let ctx = this.getUIContext().getHostContext() as Context;
      let filenames: string[] = fileIo.listFileSync(ctx.resourceDir);
      if (filenames.length <= 0) {
        console.error('length is null');
        this.generatedText = 'No PCM file found in resfile.';
        return;
      }
      let filePath: string = ctx.resourceDir + '/' + filenames[0];
      this.mFileCapturer.setFilePath(filePath);
      this.mFileCapturer.init((dataBuffer: ArrayBuffer) => {
        let uint8Array: Uint8Array = new Uint8Array(dataBuffer);
        asrEngine?.writeAudio(this.sessionId2, uint8Array);  // sessionId 必须与 startListening 一致
      });
      await this.mFileCapturer.start();
      // sessionId 必须与 startListening 的 sessionId 一致
      asrEngine?.finish(this.sessionId2);
      this.mFileCapturer.release();
    } catch (err) {
      let e = err as BusinessError;
      this.generatedText = `Message: ${e.message}.`;
    }
  }

  // 麦克风语音转文本
  private startRecording(): void {
    try {
      this.startListeningForRecording();
    } catch (err) {
      let e = err as BusinessError;
      this.generatedText = `Message: ${e.message}.`;
    }
  }

  // 睡眠
  private async sleep(ms: number): Promise<void> {
    return new Promise<void>(resolve => setTimeout(resolve, ms));
  }

  // 设置回调
  private setListener(): void {
    // 创建回调对象
    let listener: speechRecognizer.RecognitionListener = {
      // 开始识别成功回调
      onStart: (sessionId: string, eventMessage: string) => {
        this.generatedText = '';
        console.info(TAG, `onStart, sessionId: ${sessionId} eventMessage: ${eventMessage}`);
      },
      // 事件回调
      onEvent: (sessionId: string, eventCode: number, eventMessage: string) => {
        console.info(TAG, `onEvent, sessionId: ${sessionId} eventCode: ${eventCode} eventMessage: ${eventMessage}`);
      },
      // 识别结果回调，包括中间结果和最终结果
      onResult: (sessionId: string, result: speechRecognizer.SpeechRecognitionResult) => {
        console.info(TAG, `onResult, sessionId: ${sessionId} result: ${JSON.stringify(result)}`);
        // result.result 为识别文本；result.isFinal 区分中间 / 最终结果
        this.generatedText = result.result;
      },
      // 识别完成回调
      onComplete: (sessionId: string, eventMessage: string) => {
        console.info(TAG, `onComplete, sessionId: ${sessionId} eventMessage: ${eventMessage}`);
      },
      // 错误回调，错误码通过本方法返回
      onError: (sessionId: string, errorCode: number, errorMessage: string) => {
        console.error(TAG, `onError, sessionId: ${sessionId} errorCode: ${errorCode} errorMessage: ${errorMessage}`);
      }
    };
    // 设置回调
    asrEngine?.setListener(listener);
  }

  private showToast(message: string): void {
    try {
      let promptAction: PromptAction = this.getUIContext().getPromptAction();
      promptAction.showToast({
        message: message,
        duration: 2000
      });
    } catch (error) {
      let e = error as BusinessError;
      console.error(`showToast args error code is ${e.code}, message is ${e.message}`);
    }
  }
}
