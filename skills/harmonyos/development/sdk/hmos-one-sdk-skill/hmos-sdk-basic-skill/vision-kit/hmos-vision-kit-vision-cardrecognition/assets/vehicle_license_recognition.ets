// 行驶证识别完整示例
import { CardRecognition, CardRecognitionResult, CardType, CardSide,
         CardRecognitionConfig, ShootingMode } from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'VehicleLicenseRecognition';
const DOMAIN: number = 0x0001;

@Entry
@Component
struct VehicleLicenseRecognition {
  @State frontInfo: Record<string, string> = {};
  @State backInfo: Record<string, string> = {};
  @State message: string = '';
  @State isRecognized: boolean = false;

  build() {
    Navigation() {
      Column() {
        Text('行驶证识别')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20, bottom: 20 });

        if (this.isRecognized) {
          this.VehicleLicenseInfoDisplay()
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
    .title('行驶证识别Demo')
    .mode(NavigationMode.Stack)
  }

  @Builder
  VehicleLicenseInfoDisplay() {
    Column() {
      Text('行驶证正面信息')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 10, bottom: 10 });

      Column() {
        this.InfoRow('号牌号码', this.frontInfo.licensePlateNumber || '');
        this.InfoRow('车辆类型', this.frontInfo.vehicleType || '');
        this.InfoRow('所有人', this.frontInfo.owner || '');
        this.InfoRow('住址', this.frontInfo.address || '');
        this.InfoRow('使用性质', this.frontInfo.useCharacter || '');
        this.InfoRow('品牌型号', this.frontInfo.model || '');
        this.InfoRow('车辆识别代码', this.frontInfo.vin || '');
        this.InfoRow('发动机号码', this.frontInfo.engineNum || '');
        this.InfoRow('注册日期', this.frontInfo.registerDate || '');
        this.InfoRow('发证日期', this.frontInfo.issueDate || '');
      }
      .width('90%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 20 });

      Divider();

      Text('行驶证反面信息')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 10, bottom: 10 });

      Column() {
        this.InfoRow('号牌号码', this.backInfo.cardNum || '');
        this.InfoRow('外廓尺寸', this.backInfo.size || '');
        this.InfoRow('备注', this.backInfo.remark || '');
        this.InfoRow('检验记录', this.backInfo.record || '');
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
        supportType: CardType.CARD_VEHICLE_LICENSE,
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
      1008701001: '未识别到行驶证，请确保行驶证在拍摄框内且清晰可见',
      1008701002: '识别失败，请检查行驶证是否损坏或模糊',
      1008701003: '部分识别失败，请确保行驶证完整无遮挡',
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