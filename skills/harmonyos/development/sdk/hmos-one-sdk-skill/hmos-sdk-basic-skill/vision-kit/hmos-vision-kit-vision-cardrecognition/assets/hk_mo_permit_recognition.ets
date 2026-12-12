// 港澳通行证识别完整示例（需6.1.1(24)及以上）
import { CardRecognition, CardRecognitionResult, CardType, CardSide,
         CardRecognitionConfig, ShootingMode } from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'HKMOPermitRecognition';
const DOMAIN: number = 0x0001;

@Entry
@Component
struct HKMOPermitRecognition {
  @State cardDataSource: Record<string, string>[] = [];
  @State message: string = '';
  @State isRecognized: boolean = false;

  build() {
    Navigation() {
      Column() {
        Text('港澳居民来往内地通行证识别')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20, bottom: 20 });

        if (this.isRecognized) {
          this.PermitInfoDisplay()
        } else {
          this.RecognitionComponent()
        }

        if (this.message !== '') {
          Text(this.message)
            .fontSize(16)
            .fontColor(this.isRecognized ? Color.Green : Color.Red)
            .margin({ top: 10 });
        }
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Start)
      .alignItems(HorizontalAlign.Center)
    }
    .title('港澳通行证识别Demo')
    .mode(NavigationMode.Stack)
  }

  @Builder
  PermitInfoDisplay() {
    Column() {
      Text('通行证信息')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 10, bottom: 10 });

      if (this.cardDataSource.length > 0) {
        ForEach(this.cardDataSource, (cardData: Record<string, string>, index: number) => {
          Column() {
            if (cardData.cardImageUri) {
              Image(cardData.cardImageUri)
                .objectFit(ImageFit.Contain)
                .width(300)
                .height(200)
                .margin({ top: 10, bottom: 10 });
            }

            if (index === 0) {
              Text('正面信息')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .margin({ top: 5, bottom: 5 });
              
              this.DisplayCardInfo(cardData);
            } else if (index === 1) {
              Text('反面信息')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .margin({ top: 5, bottom: 5 });
              
              this.DisplayCardInfo(cardData);
            }

            Divider().margin({ top: 10, bottom: 10 });
          }
          .width('90%')
          .alignItems(HorizontalAlign.Start);
        })
      }

      Button('重新识别')
        .width('50%')
        .height(40)
        .onClick(() => {
          this.isRecognized = false;
          this.cardDataSource = [];
          this.message = '';
        });
    }
    .width('90%')
    .alignItems(HorizontalAlign.Center);
  }

  @Builder
  DisplayCardInfo(cardData: Record<string, string>) {
    Column() {
      ForEach(Object.keys(cardData), (key: string) => {
        if (key !== 'cardImageUri' && key !== 'originalImageUri') {
          Row() {
            Text(`${key}:`)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .width('30%');
            Text(cardData[key] || '')
              .fontSize(14)
              .width('70%');
          }
          .width('100%')
          .margin({ top: 3, bottom: 3 });
        }
      });
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start);
  }

  @Builder
  RecognitionComponent() {
    Stack() {
      CardRecognition({
        supportType: CardType.CARD_MAINLAND_TRAVEL_PERMIT_HK_MO,
        cardSide: CardSide.DEFAULT,
        // 配置卡证识别参数
        cardRecognitionConfig: {
          defaultShootingMode: ShootingMode.MANUAL,
          isPhotoSelectionSupported: true
        },
        onResult: ((params: CardRecognitionResult) => {
          hilog.info(DOMAIN, TAG, `Result code: ${params.code}`);
          hilog.info(DOMAIN, TAG, `Card type: ${params.cardType}`);

          // cardInfo 类型为 Record<string, Record<string, string>>，front/back（双面卡证）、main（单面卡证）均为 Record<string, string>
          if (params.code === 200) {
            if (params.cardInfo?.front) {
              hilog.info(DOMAIN, TAG, `Front info: ${JSON.stringify(params.cardInfo.front)}`);
              this.cardDataSource.push(params.cardInfo.front);
            }

            if (params.cardInfo?.back) {
              hilog.info(DOMAIN, TAG, `Back info: ${JSON.stringify(params.cardInfo.back)}`);
              this.cardDataSource.push(params.cardInfo.back);
            }

            this.isRecognized = true;
            this.message = '识别成功！';
          } else {
            this.handleRecognitionError(params.code);
          }
        })
      })
    }
    .width('100%')
    .height('100%')
  }

  private handleRecognitionError(code: number): void {
    const errorMessages: Record<number, string> = {
      1008701001: '未识别到港澳通行证，请确保通行证在拍摄框内且清晰可见',
      1008701002: '识别失败，请检查通行证是否损坏或模糊',
      1008701003: '部分识别失败，请确保通行证完整无遮挡',
      1008701004: '未完成识别，请保持稳定拍摄'
    };

    this.message = errorMessages[code] || `未知错误: ${code}`;
    hilog.error(DOMAIN, TAG, this.message);

    AlertDialog.show({
      title: '识别失败',
      message: this.message,
      confirm: {
        value: '确定',
        action: () => {}
      }
    });
  }
}