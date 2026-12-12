// 护照识别完整示例
import { CardRecognition, CardRecognitionResult, CardType, CardSide,
         CardRecognitionConfig, ShootingMode } from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'PassportRecognition';
const DOMAIN: number = 0x0001;

@Entry
@Component
struct PassportRecognition {
  @State passportInfo: Record<string, string> = {};
  @State cardImageUri: string = '';
  @State message: string = '';
  @State isRecognized: boolean = false;

  build() {
    Navigation() {
      Column() {
        Text('护照识别')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20, bottom: 20 });

        if (this.isRecognized) {
          this.PassportInfoDisplay()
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
    .title('护照识别Demo')
    .mode(NavigationMode.Stack)
  }

  @Builder
  PassportInfoDisplay() {
    Column() {
      if (this.cardImageUri !== '') {
        Image(this.cardImageUri)
          .objectFit(ImageFit.Contain)
          .width(300)
          .height(200)
          .margin({ top: 10, bottom: 20 });
      }

      Text('护照信息')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 10, bottom: 10 });

      Column() {
        this.InfoRow('护照号码', this.passportInfo.cardNum || '');
        this.InfoRow('姓名', this.passportInfo.name || '');
        this.InfoRow('性别', this.passportInfo.sex || '');
        this.InfoRow('国籍', this.passportInfo.nationality || '');
        this.InfoRow('出生日期', this.passportInfo.birth || '');
        this.InfoRow('出生地点', this.passportInfo.address || '');
        this.InfoRow('签发日期', this.passportInfo.issueDate || '');
        this.InfoRow('签发地点', this.passportInfo.issuePlace || '');
        this.InfoRow('有效期至', this.passportInfo.expiryDate || '');
        this.InfoRow('签发机关', this.passportInfo.authority || '');
      }
      .width('90%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 20 });

      Button('重新识别')
        .width('50%')
        .height(40)
        .onClick(() => {
          this.isRecognized = false;
          this.passportInfo = {};
          this.cardImageUri = '';
          this.message = '';
        });
    }
    .width('90%')
    .alignItems(HorizontalAlign.Center);
  }

  @Builder
  InfoRow(label: string, value: string) {
    Row() {
      Text(`${label}:`)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .width('30%');
      Text(value)
        .fontSize(14)
        .width('70%');
    }
    .width('100%')
    .margin({ top: 5, bottom: 5 });
  }

  @Builder
  RecognitionComponent() {
    Stack() {
      CardRecognition({
        supportType: CardType.CARD_PASSPORT,
        cardSide: CardSide.FRONT,
        // 配置卡证识别参数
        cardRecognitionConfig: {
          defaultShootingMode: ShootingMode.MANUAL,
          isPhotoSelectionSupported: true
        },
        onResult: ((params: CardRecognitionResult) => {
          hilog.info(DOMAIN, TAG, `Result code: ${params.code}`);
          hilog.info(DOMAIN, TAG, `Card type: ${params.cardType}`);

          // cardInfo 类型为 Record<string, Record<string, string>>，front/back（双面卡证）、main（单面卡证）均为 Record<string, string>
          if (params.code === 200 && params.cardInfo?.main) {
            this.passportInfo = params.cardInfo.main;
            this.cardImageUri = params.cardInfo.main.cardImageUri || '';
            this.isRecognized = true;
            this.message = '识别成功！';

            hilog.info(DOMAIN, TAG, `Passport info: ${JSON.stringify(this.passportInfo)}`);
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
      1008701001: '未识别到护照，请确保护照在拍摄框内且清晰可见',
      1008701002: '识别失败，请检查护照是否损坏或模糊',
      1008701003: '部分识别失败，请确保护照完整无遮挡',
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