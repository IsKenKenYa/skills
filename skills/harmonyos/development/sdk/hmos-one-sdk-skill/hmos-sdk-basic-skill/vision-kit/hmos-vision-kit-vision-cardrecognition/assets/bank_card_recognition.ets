// 银行卡识别完整示例
import { CardRecognition, CardRecognitionResult, CardType, CardSide,
         CardRecognitionConfig, ShootingMode, CardContentConfig,
         BankCardConfig } from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'BankCardRecognition';
const DOMAIN: number = 0x0001;

@Entry
@Component
struct BankCardRecognition {
  @State bankNumber: string = '';
  @State validPeriod: string = '';
  @State cardImageUri: string = '';
  @State message: string = '';
  @State isRecognized: boolean = false;

  build() {
    Navigation() {
      Column() {
        Text('银行卡识别')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20, bottom: 20 });

        if (this.isRecognized) {
          this.BankCardInfoDisplay()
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
    .title('银行卡识别Demo')
    .mode(NavigationMode.Stack)
  }

  @Builder
  BankCardInfoDisplay() {
    Column() {
      if (this.cardImageUri !== '') {
        Image(this.cardImageUri)
          .objectFit(ImageFit.Contain)
          .width(300)
          .height(200)
          .margin({ top: 10, bottom: 20 });
      }

      Text(`银行卡号: ${this.bankNumber}`)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 10, bottom: 10 });

      Text(`有效期限: ${this.validPeriod}`)
        .fontSize(16)
        .margin({ bottom: 20 });

      Button('重新识别')
        .width('50%')
        .height(40)
        .onClick(() => {
          this.isRecognized = false;
          this.bankNumber = '';
          this.validPeriod = '';
          this.cardImageUri = '';
          this.message = '';
        });
    }
    .width('90%')
    .alignItems(HorizontalAlign.Center);
  }

  @Builder
  RecognitionComponent() {
    Stack() {
      CardRecognition({
        supportType: CardType.CARD_BANK,
        cardSide: CardSide.FRONT,
        // 配置卡证识别参数
        cardRecognitionConfig: {
          defaultShootingMode: ShootingMode.MANUAL,
          isPhotoSelectionSupported: true,
          cardContentConfig: {
            bankCard: {
              isBankNumberDialogShown: true
            }
          }
        },
        onResult: ((params: CardRecognitionResult) => {
          hilog.info(DOMAIN, TAG, `Result code: ${params.code}`);
          hilog.info(DOMAIN, TAG, `Card type: ${params.cardType}`);

          // cardInfo 类型为 Record<string, Record<string, string>>，front/back（双面卡证）、main（单面卡证）均为 Record<string, string>
          if (params.code === 200 && params.cardInfo?.main) {
            const bankCardInfo = params.cardInfo.main;
            
            this.bankNumber = bankCardInfo.bankNum || '';
            this.validPeriod = bankCardInfo.validPeriod || '';
            this.cardImageUri = bankCardInfo.cardImageUri || '';
            this.isRecognized = true;
            this.message = '识别成功！';

            hilog.info(DOMAIN, TAG, `Bank number: ${this.bankNumber}`);
            hilog.info(DOMAIN, TAG, `Valid period: ${this.validPeriod}`);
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
      1008701001: '未识别到银行卡，请确保银行卡在拍摄框内且清晰可见',
      1008701002: '识别失败，请检查银行卡是否损坏或模糊',
      1008701003: '部分识别失败，请确保银行卡完整无遮挡',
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