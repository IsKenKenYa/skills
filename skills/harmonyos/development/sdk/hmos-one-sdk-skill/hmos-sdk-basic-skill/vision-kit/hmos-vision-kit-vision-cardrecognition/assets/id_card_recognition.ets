// 身份证识别完整示例
import { CardRecognition, CardRecognitionResult, CardType, CardSide, 
         CardRecognitionConfig, ShootingMode } from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'IdCardRecognition';
const DOMAIN: number = 0x0001;

@Entry
@Component
struct IdCardRecognition {
  @State cardDataSource: Record<string, string>[] = [];
  @State message: string = '';
  @State isRecognizing: boolean = false;

  build() {
    Navigation() {
      Stack({ alignContent: Alignment.Top }) {
        Column() {
          Text('身份证识别')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 20, bottom: 20 });

          if (this.cardDataSource.length > 0) {
            this.CardDataDisplay()
          }

          if (this.message !== '') {
            Text(this.message)
              .fontSize(16)
              .fontColor(Color.Red)
              .margin({ top: 10 });
          }
        }
        .width('100%')
        .height('80%')
        .justifyContent(FlexAlign.Start)
        .alignItems(HorizontalAlign.Center)

        CardRecognition({
          supportType: CardType.CARD_ID,
          cardSide: CardSide.DEFAULT,
          // 配置卡证识别参数
          cardRecognitionConfig: {
            defaultShootingMode: ShootingMode.MANUAL,
            isPhotoSelectionSupported: true,
            cardContentConfig: {
              idCard: {
                isPhotoNeeded: true,
                isQualityDetectionNeeded: true
              }
            }
          },
          onResult: ((params: CardRecognitionResult) => {
            this.isRecognizing = false;
            hilog.info(DOMAIN, TAG, `Result code: ${params.code}`);
            hilog.info(DOMAIN, TAG, `Card type: ${params.cardType}`);

            // cardInfo 类型为 Record<string, Record<string, string>>，front/back（双面卡证）、main（单面卡证）均为 Record<string, string>
            if (params.code === 200) {
              this.message = '识别成功！';
              
              if (params.cardInfo?.front) {
                hilog.info(DOMAIN, TAG, `Front info: ${JSON.stringify(params.cardInfo.front)}`);
                this.cardDataSource.push(params.cardInfo.front);
              }

              if (params.cardInfo?.back) {
                hilog.info(DOMAIN, TAG, `Back info: ${JSON.stringify(params.cardInfo.back)}`);
                this.cardDataSource.push(params.cardInfo.back);
              }
            } else {
              this.handleRecognitionError(params.code);
            }
          })
        })
      }
      .width('100%')
      .height('100%')
    }
    .title('身份证识别Demo')
    .mode(NavigationMode.Stack)
  }

  @Builder
  CardDataDisplay() {
    List() {
      ForEach(this.cardDataSource, (cardData: Record<string, string>, index: number) => {
        ListItem() {
          Column() {
            if (cardData.cardImageUri) {
              Image(cardData.cardImageUri)
                .objectFit(ImageFit.Contain)
                .width(300)
                .height(200)
                .margin({ top: 10, bottom: 10 });
            }

            if (index === 0 && cardData.name) {
              this.CardInfoFront(cardData)
            } else if (index === 1 && cardData.authority) {
              this.CardInfoBack(cardData)
            }

            Divider().margin({ top: 10, bottom: 10 });
          }
          .width('90%')
          .alignItems(HorizontalAlign.Start);
        }
      }, (cardData: Record<string, string>) => JSON.stringify(cardData))
    }
    .listDirection(Axis.Vertical)
    .alignListItem(ListItemAlign.Center)
    .width('100%')
    .height('100%')
  }

  @Builder
  CardInfoFront(cardData: Record<string, string>) {
    Column() {
      Text(`姓名: ${cardData.name || ''}`).fontSize(14);
      Text(`性别: ${cardData.sex || ''}`).fontSize(14);
      Text(`民族: ${cardData.nationality || ''}`).fontSize(14);
      Text(`出生日期: ${cardData.birth || ''}`).fontSize(14);
      Text(`住址: ${cardData.address || ''}`).fontSize(14);
      Text(`公民身份号码: ${cardData.idNumber || ''}`).fontSize(14);
      
      if (cardData.photoUri) {
        Text('人像照片:').fontSize(14).margin({ top: 10 });
        Image(cardData.photoUri)
          .width(80)
          .height(100)
          .objectFit(ImageFit.Contain);
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start);
  }

  @Builder
  CardInfoBack(cardData: Record<string, string>) {
    Column() {
      Text(`签发机关: ${cardData.authority || ''}`).fontSize(14);
      Text(`有效期限: ${cardData.validPeriod || ''}`).fontSize(14);
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start);
  }

  private handleRecognitionError(code: number): void {
    const errorMessages: Record<number, string> = {
      1008701001: '未识别到身份证，请确保身份证在拍摄框内且清晰可见',
      1008701002: '识别失败，请检查身份证是否损坏或模糊',
      1008701003: '部分识别失败，请确保身份证完整无遮挡',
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