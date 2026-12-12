import { textToSpeech } from '@kit.CoreSpeechKit';
import { BusinessError } from '@kit.BasicServicesKit';

let ttsEngine: textToSpeech.TextToSpeechEngine;
let engineCreated: boolean = false;

export class TTSBasicExample {
  createEngine(): void {
    // 设置创建引擎参数
    let extraParam: Record<string, Object> = {
      'style': 'interaction-broadcast',
      'locate': 'CN',
      'name': 'EngineName'
    };
    
    let initParamsInfo: textToSpeech.CreateEngineParams = {
      language: 'zh-CN',       // 语种：中文
      person: 0,               // 音色：聆小珊女声（支持13或0）
      online: 1,               // 模式：离线
      extraParams: extraParam  // 额外参数
    };
    
    // 调用createEngine方法
    textToSpeech.createEngine(initParamsInfo, (err: BusinessError, textToSpeechEngine: textToSpeech.TextToSpeechEngine) => {
      if (!err) {
        console.info('Succeeded in creating engine');
        // 接收创建引擎的实例
        ttsEngine = textToSpeechEngine;
        engineCreated = true;
      } else {
        console.error(`Failed to create engine. Code: ${err.code}, message: ${err.message}.`);
      }
    });
  }
  
  speak(text: string): void {
    if (!engineCreated) {
      console.error('Engine not created');
      return;
    }
    
    // 设置speak的回调信息
    let speakListener: textToSpeech.SpeakListener = {
      // 开始播报回调
      onStart(requestId: string, response: textToSpeech.StartResponse) {
        console.info(`onStart, requestId: ${requestId}`);
      },
      // 合成完成及播报完成回调
      onComplete(requestId: string, response: textToSpeech.CompleteResponse) {
        console.info(`onComplete, requestId: ${requestId}`);
      },
      // 停止播报回调
      onStop(requestId: string, response: textToSpeech.StopResponse) {
        console.info(`onStop, requestId: ${requestId}`);
      },
      // 返回音频流
      onData(requestId: string, audio: ArrayBuffer, response: textToSpeech.SynthesisResponse) {
        console.info(`onData, requestId: ${requestId}, sequence: ${response.sequence}`);
      },
      // 错误回调
      onError(requestId: string, errorCode: number, errorMessage: string) {
        console.error(`onError, requestId: ${requestId}, errorCode: ${errorCode}, errorMessage: ${errorMessage}`);
        if (errorCode === 1002300007) {
          engineCreated = false;
        }
      }
    };
    
    // 设置回调
    ttsEngine.setListener(speakListener);
    
    // 设置播报相关参数
    let extraParam: Record<string, Object> = {
      'queueMode': 0,        // 队列模式：0-清除队列播报当前，1-排队播报
      'speed': 1,            // 播报速度：0.5-2.0
      'volume': 2,           // 音量：0-2
      'pitch': 1,            // 音调：0.5-2.0
      'languageContext': 'zh-CN',  // 语言上下文
      'audioType': 'pcm',    // 音频类型
      'soundChannel': 3,     // 声道
      'playType': 1          // 播报类型：0-返回音频流不播报，1-合成并播报
    };
    
    let speakParams: textToSpeech.SpeakParams = {
      requestId: 'request-' + Date.now(),  // requestId在同一实例内仅能用一次，请勿重复设置
      extraParams: extraParam
    };
    
    // 调用播报方法
    try {
      ttsEngine.speak(text, speakParams);
    } catch (err) {
      console.error(`error code: ${err.code}, message: ${err.message}.`);
    }
  }
  
  stop(): void {
    if (engineCreated && ttsEngine.isBusy()) {
      ttsEngine.stop();  // 停止合成及播报
    }
  }
  
  shutdown(): void {
    if (engineCreated) {
      ttsEngine.shutdown();  // 关闭引擎，释放资源
      engineCreated = false;
    }
  }
  
  isBusy(): boolean {
    return engineCreated ? ttsEngine.isBusy() : false;
  }
}

@Entry
@Component
struct TTSBasicPage {
  @State originalText: string = 'Hello HarmonyOS';
  private ttsExample: TTSBasicExample = new TTSBasicExample();
  
  build() {
    Column() {
      TextArea({ placeholder: 'Enter text', text: this.originalText })
        .onChange((value: string) => {
          this.originalText = value;
        })
        .width('80%')
        .height(100)
      
      Button('Create Engine')
        .onClick(() => {
          this.ttsExample.createEngine();
        })
        .width('80%')
      
      Button('Speak')
        .onClick(() => {
          this.ttsExample.speak(this.originalText);
        })
        .width('80%')
      
      Button('Stop')
        .onClick(() => {
          this.ttsExample.stop();
        })
        .width('80%')
      
      Button('Shutdown')
        .onClick(() => {
          this.ttsExample.shutdown();
        })
        .width('80%')
    }
  }
}