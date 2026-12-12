// 驾驶证识别完整示例
import { CardRecognition, CardRecognitionResult, CardType, CardSide,
         CardRecognitionConfig, ShootingMode } from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'DriverLicenseRecognition';
const DOMAIN: number = 0x0001;

@Entry
@Component
struct DriverLicenseRecognition {
  @State frontInfo: Record<string, string> = {};
  @State backInfo: Record<string, string> = {};
  @State message: string = '';
  @State isRecognized: boolean = false;

  build() {
    Navigation() {
      Column() {
        Text('驾驶证识别')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20, bottom: 20 });

        if (this.isRecognized) {
          this.DriverLicenseInfoDisplay()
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
    .title('驾驶证识别Demo')
    .mode(NavigationMode.Stack)
  }

  @Builder
  DriverLicenseInfoDisplay() {
    Column() {
      Text('驾驶证正面信息')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 10, bottom: 10 });

      Column() {
        this.InfoRow('证号', this.frontInfo.cardNum || '');
        this.InfoRow('姓名', this.frontInfo.name || '');
        this.InfoRow('性别', this.frontInfo.sex || '');
        this.InfoRow('国籍', this.frontInfo.nationality || '');
        this.InfoRow('出生日期', this.frontInfo.birth || '');
        this.InfoRow('住址', this.frontInfo.address || '');
        this.InfoRow('初次领证日期', this.frontInfo.dateOfFirstIssue || '');
        this.InfoRow('准驾车型', this.frontInfo.carClass || '');
        this.InfoRow('有效期限-起始', this.frontInfo.validPeriodStart || '');
        this.InfoRow('有效期限-终止', this.frontInfo.validPeriodEnd || '');
      }
      .width('90%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 20 });

      Divider();

      Text('驾驶证反面信息')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 10, bottom: 10 });

      Column() {
        this.InfoRow('证号', this.backInfo.cardNum || '');
        this.InfoRow('姓名', this.backInfo.name || '');
        this.InfoRow('档案编号', this.backInfo.archivesNum || '');
        this.InfoRow('记录', this.backInfo.record || '');
      }
      .width('90%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 20 });

      Button('重新识别')
        .width('50%')
        .height(40)
        .onClick(() => {
          this.isRecognized = false;
          this.frontInfo = {};
          this.backInfo = {};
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
        supportType: CardType.CARD_DRIVER_LICENSE,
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
              this.frontInfo = params.cardInfo.front;
              hilog.info(DOMAIN, TAG, `Front info: ${JSON.stringify(this.frontInfo)}`);
            }

            if (params.cardInfo?.back) {
              this.backInfo = params.cardInfo.back;
              hilog.info(DOMAIN, TAG, `Back info: ${JSON.stringify(this.backInfo)}`);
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
      1008701001: '未识别到驾驶证，请确保驾驶证在拍摄框内且清晰可见',
      1008701002: '识别失败，请检查驾驶证是否损坏或模糊',
      1008701003: '部分识别失败，请确保驾驶证完整无遮挡',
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