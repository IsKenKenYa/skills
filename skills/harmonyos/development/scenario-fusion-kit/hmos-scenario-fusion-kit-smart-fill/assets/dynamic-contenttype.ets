import { hilog } from '@kit.PerformanceAnalysisKit';
import { autoFillManager } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'DynamicContentType';
const DOMAIN = 0x0000;

/**
 * 动态修改 ContentType 值示例。
 * 多种证件号共用一个输入框，根据证件类型动态配置 ContentType，
 * 仅在身份证输入场景下使用 ContentType.ID_CARD_NUMBER。
 */
@Entry
@Component
struct SmartFill {
  @State type: ContentType | undefined = ContentType.ID_CARD_NUMBER;
  @State isClicked: boolean = false;
  @State enableAutoFill: boolean = true;

  build() {
    Column({ space: 5 }) {
      Row() {
        Text('证件类型：').textAlign(TextAlign.End).width('25%')
        Select([{ value: '身份证' }, { value: '护照' }, { value: '港澳通行证' }])
          .width('75%')
          .selected(0)
          .value('身份证')
          .onSelect((index: number, value: string) => {
            hilog.info(DOMAIN, TAG, 'Select item changed, value: ' + value + ', index: ' + index);
            if (value === '身份证') {
              this.type = ContentType.ID_CARD_NUMBER;
              this.enableAutoFill = true;
            } else if (value === '护照') {
              this.type = ContentType.PASSPORT_NUMBER;
              this.enableAutoFill = true;
            } else if (value === '港澳通行证') {
              this.type = undefined;
              this.enableAutoFill = false;
            }
            hilog.info(DOMAIN, TAG, 'ContentType changed, current type: ' + this.type);
          })
      }
      Row() {
        Text('姓名：').textAlign(TextAlign.End).width('25%')
        TextInput().width('75%').contentType(ContentType.PERSON_FULL_NAME)
      }
      Row() {
        Text('手机号码：').textAlign(TextAlign.End).width('25%')
        TextInput().width('75%').contentType(ContentType.PHONE_NUMBER)
      }
      Row() {
        Text('证件号码').textAlign(TextAlign.End).width('25%')
        TextInput().width('75%').contentType(this.type).enableAutoFill(this.enableAutoFill)
      }
      Button('保存')
        .width('50%')
        .onClick(() => {
          if (!this.isClicked) {
            this.isClicked = true;
            try {
              autoFillManager.requestAutoSave(this.getUIContext());
            } catch (err) {
              const e: BusinessError = err as BusinessError;
              hilog.error(DOMAIN, TAG, 'error: %{public}d %{public}s', e.code, e.message);
            }
            setTimeout(() => {
              this.isClicked = false;
            }, 1000);
            this.getUIContext().getRouter().pushUrl({ url: 'xxx' });
          }
        })
    }
    .alignItems(HorizontalAlign.Center)
    .height('100%')
    .width('100%')
  }
}
