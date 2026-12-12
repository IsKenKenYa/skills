import { TextReader, TextReaderIcon, ReadStateCode } from '@kit.SpeechKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct TextReaderDemo {
  /** 待加载的文章 */
  @State readInfoList: TextReader.ReadInfo[] = [];
  @State selectedReadInfo: TextReader.ReadInfo = this.readInfoList[0];
  /** 播放状态 */
  @State readState: ReadStateCode = ReadStateCode.WAITING;
  /** 用于显示当前页的按钮状态 */
  @State isInit: boolean = false;

  async aboutToAppear() {
    AppStorage.setOrCreate('isReadyToStart', false);
    await this.init();
    
    /** 加载数据 */
    let readInfoList: TextReader.ReadInfo[] = [{
      id: '001',
      title: {
        text: '水调歌头.明月几时有',
        isClickable: true
      },
      author: {
        text: '宋.苏轼',
        isClickable: true
      },
      date: {
        text: '2024/01/01',
        isClickable: false
      },
      bodyInfo: '明月几时有？把酒问青天。不知天上宫阙，今夕是何年。我欲乘风归去，又恐琼楼玉宇，高处不胜寒。起舞弄清影，何似在人间。'
    }];
    
    this.readInfoList = readInfoList;
    this.selectedReadInfo = this.readInfoList[0];
  }

  /** 初始化 */
  async init() {
    const readerParam: TextReader.ReaderParam = {
      isVoiceBrandVisible: true,
      businessBrandInfo: {
        panelName: '小艺朗读',
        panelIcon: $r('app.media.startIcon')
      },
      keepBackgroundRunning: true // 配置后台朗读
    };
    
    try {
      let context: Context | undefined = this.getUIContext().getHostContext();
      if (!context) {
        console.error('Context is undefined');
        return;
      }
      
      await TextReader.init(context, readerParam);
      this.isInit = true;
      this.setActionListener();
      console.info('TextReader succeeded in initializing.');
    } catch (err) {
      const error = err as BusinessError;
      console.error(`TextReader failed to init. Code: ${error.code}, message: ${error.message}`);
      
      switch (error.code) {
        case 201:
          console.error('权限不足：缺少ohos.permission.KEEP_BACKGROUND_RUNNING权限');
          break;
        case 401:
          console.error('参数错误：请检查readerParam配置');
          break;
        case 1010600011:
          console.error('初始化失败：TTS引擎或播放器初始化异常');
          break;
        default:
          console.error(`未知错误：Code: ${error.code}`);
      }
    }
  }

  // 设置操作监听
  setActionListener() {
    // 播放状态监听（必须）
    TextReader.on('stateChange', (state: TextReader.ReadState) => {
      this.onStateChanged(state);
    });

    // 请求更多文章监听
    TextReader.on('requestMore', () => {
      TextReader.loadMore([], true); // 加载完毕标记isEnd=true
    });

    // 用户交互监听（可选）
    TextReader.on('setArticle', async (id: string) => {
      console.info(`setArticle ${id}`);
      TextReader.setArticleContent(id, '动态加载的文章内容...');
    });

    TextReader.on('clickArticle', (id: string) => {
      console.info(`onClickArticle ${id}`);
    });

    TextReader.on('clickAuthor', (id: string) => {
      console.info(`onClickAuthor ${id}`);
    });

    TextReader.on('showPanel', () => {
      console.info('onShowPanel');
    });

    TextReader.on('hidePanel', () => {
      console.info('onHidePanel');
    });
  }

  onStateChanged = (state: TextReader.ReadState) => {
    if (this.selectedReadInfo?.id === state.id) {
      this.readState = state.state;
    } else {
      this.readState = ReadStateCode.WAITING;
    }
    console.info(`播放状态更新：${JSON.stringify(state)}`);
  }

  // 注销监听，根据业务情况在合适的时机调用
  releaseActionListener() {
    TextReader.off('stateChange');
    TextReader.off('requestMore');
    TextReader.off('setArticle');
    TextReader.off('clickArticle');
    TextReader.off('clickAuthor');
    TextReader.off('showPanel');
    TextReader.off('hidePanel');
  }

  async aboutToDisappear() {
    try {
      this.releaseActionListener();
      await TextReader.stop();
      await TextReader.release();
      console.info('TextReader resources released successfully');
    } catch (err) {
      const error = err as BusinessError;
      console.error(`Failed to release resources. Code: ${error.code}, message: ${error.message}`);
    }
  }

  build() {
    Column() {
      Row() {
        Text('朗读控件演示')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      
      Column() {
        Text(`当前文章: ${this.selectedReadInfo?.title?.text || '未选择'}`)
          .fontSize(18)
          .margin({ bottom: 10 })
        
        Text(`播放状态: ${this.readState}`)
          .fontSize(16)
          .margin({ bottom: 10 })
        
        Text(`初始化状态: ${this.isInit ? '已初始化' : '未初始化'}`)
          .fontSize(16)
          .margin({ bottom: 20 })
      }
      .width('100%')
      .padding(20)
      
      Row() {
        Button('上一篇')
          .onClick(() => {
            try {
              TextReader.playPrev();
              console.info('播放上一篇');
            } catch (err) {
              const error = err as BusinessError;
              console.error(`playPrev失败: Code: ${error.code}`);
            }
          })
          .margin({ right: 10 })
        
        Button('暂停')
          .onClick(() => {
            try {
              TextReader.pause();
              console.info('暂停播放');
            } catch (err) {
              const error = err as BusinessError;
              console.error(`pause失败: Code: ${error.code}`);
            }
          })
          .margin({ right: 10 })
        
        Button('继续')
          .onClick(() => {
            try {
              TextReader.resume();
              console.info('继续播放');
            } catch (err) {
              const error = err as BusinessError;
              console.error(`resume失败: Code: ${error.code}`);
            }
          })
          .margin({ right: 10 })
        
        Button('下一篇')
          .onClick(() => {
            try {
              TextReader.playNext();
              console.info('播放下一篇');
            } catch (err) {
              const error = err as BusinessError;
              console.error(`playNext失败: Code: ${error.code}`);
            }
          })
      }
      .margin({ bottom: 20 })
      
      Row() {
        Button('隐藏面板')
          .onClick(() => {
            try {
              TextReader.hidePanel();
              console.info('隐藏播放面板');
            } catch (err) {
              const error = err as BusinessError;
              console.error(`hidePanel失败: Code: ${error.code}`);
            }
          })
          .margin({ right: 10 })
        
        Button('显示面板')
          .onClick(() => {
            try {
              TextReader.showPanel();
              console.info('显示播放面板');
            } catch (err) {
              const error = err as BusinessError;
              console.error(`showPanel失败: Code: ${error.code}`);
            }
          })
      }
      .margin({ bottom: 20 })
      
      Row() {
        Button('查询状态')
          .onClick(() => {
            try {
              let readState = TextReader.queryReadState();
              console.info(`当前播放状态: ${JSON.stringify(readState)}`);
            } catch (err) {
              const error = err as BusinessError;
              console.error(`queryReadState失败: Code: ${error.code}`);
            }
          })
          .margin({ right: 10 })
        
        Button('停止朗读')
          .onClick(async () => {
            try {
              await TextReader.stop();
              console.info('停止朗读');
            } catch (err) {
              const error = err as BusinessError;
              console.error(`stop失败: Code: ${error.code}`);
            }
          })
      }
      .margin({ bottom: 20 })
      
      TextReaderIcon({ readState: this.readState })
        .margin({ top: 20 })
        .width(48)
        .height(48)
        .onClick(() => {
          // 2in1设备特殊处理
          if (deviceInfo.deviceType === '2in1') {
            let context = this.getUIContext().getHostContext();
            context?.eventHub.emit('onShowPanel');
          }
          
          try {
            if (!this.isInit) {
              console.error('朗读控件未初始化，请先调用init()');
              return;
            }
            
            void TextReader.start(this.readInfoList, this.selectedReadInfo?.id);
            TextReader.showPanel();
            console.info('启动朗读控件');
          } catch (err) {
            const error = err as BusinessError;
            console.error(`TextReader failed to start. Code: ${error.code}, message: ${error.message}`);
            
            switch (error.code) {
              case 401:
                console.error('参数错误：请检查readInfoList配置');
                break;
              case 1010600012:
                console.error('未初始化：请先调用init()');
                break;
              case 1010600013:
                console.error('TTS引擎错误：请检查设备TTS功能');
                break;
              case 1010600014:
                console.error('播放器错误：请检查音频播放器');
                break;
              default:
                console.error(`未知错误：Code: ${error.code}`);
            }
          }
        })
    }
    .height('100%')
    .width('100%')
    .padding(20)
  }
}