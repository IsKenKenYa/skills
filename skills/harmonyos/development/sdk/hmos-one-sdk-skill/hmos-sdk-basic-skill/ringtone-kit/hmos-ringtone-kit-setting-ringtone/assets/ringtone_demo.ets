import { common } from '@kit.AbilityKit';
import { ringtone } from '@kit.RingtoneKit';
import { uniformTypeDescriptor } from '@kit.ArkData';
import { JSON } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const APP_TAG = "Ringtone_Demo";
const DOMAIN = 0x0001;

@Entry
@Component
struct RingtoneDemo {
  // 需要 UIAbilityContext 上下文（起始版本5.0.0(12)）
  private context = this.getUIContext().getHostContext() as common.UIAbilityContext;
  @State ringtoneTypeList: Array<ringtone.RingtoneType> = [];
  @State dataTypeList: Array<string> = [];
  @State maxDuration: number = 0;
  @State message: string = '';

  build() {
    Stack() {
      Column({ space: 10 }) {
        Text('铃声设置示例')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20, bottom: 20 })

        Button('查询支持的铃声类型')
          .width('80%')
          .height(50)
          .onClick(() => {
            this.getSupportedRingtoneTypes();
          })

        Button('查询通知铃声支持的文件格式')
          .width('80%')
          .height(50)
          .onClick(() => {
            this.getSupportedDataTypes();
          })

        Button('查询短信铃声MP3最大时长')
          .width('80%')
          .height(50)
          .onClick(() => {
            this.getSupportedMaxDuration();
          })

        Button('设置铃声（Promise方式）')
          .width('80%')
          .height(50)
          .onClick(async () => {
            await this.setRingtonePromise();
          })

        Button('设置铃声（Callback方式）')
          .width('80%')
          .height(50)
          .onClick(() => {
            this.setRingtoneCallback();
          })

        Text(this.message)
          .fontSize(14)
          .fontColor(Color.Red)
          .margin({ top: 10 })
          .width('80%')

        if (this.ringtoneTypeList.length > 0) {
          Text('支持的铃声类型:')
            .fontSize(16)
            .margin({ top: 10 })
          ForEach(this.ringtoneTypeList, (type: ringtone.RingtoneType) => {
            Text(this.getRingtoneTypeName(type))
              .fontSize(14)
              .margin({ top: 5 })
          })
        }

        if (this.dataTypeList.length > 0) {
          Text('支持的文件格式:')
            .fontSize(16)
            .margin({ top: 10 })
          Text(this.dataTypeList.join(', '))
            .fontSize(14)
        }

        if (this.maxDuration > 0) {
          Text(`短信铃声MP3最大时长: ${this.maxDuration}秒`)
            .fontSize(16)
            .margin({ top: 10 })
        }
      }
      .width('100%')
      .height('100%')
      .padding(20)
    }
    .height('100%')
    .width('100%')
    .backgroundColor(Color.White)
  }

  getRingtoneTypeName(type: ringtone.RingtoneType): string {
    switch (type) {
      case ringtone.RingtoneType.CALL:
        return '来电铃声';
      case ringtone.RingtoneType.MESSAGE:
        return '短信铃声';
      case ringtone.RingtoneType.NOTIFICATION:
        return '通知铃声';
      case ringtone.RingtoneType.ALARM:
        return '闹钟铃声';
      default:
        return '未知类型';
    }
  }

  // 查询系统支持的铃声类型：来电/短信/通知/闹钟
  getSupportedRingtoneTypes(): void {
    try {
      this.ringtoneTypeList = ringtone.getSupportedRingtoneTypes();
      hilog.info(DOMAIN, APP_TAG, '支持的铃声类型: ' + JSON.stringify(this.ringtoneTypeList));
      this.message = '查询成功';
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, APP_TAG, '查询铃声类型失败: ' + err.message);
      this.message = '查询失败: ' + err.message;
    }
  }

  // 查询指定铃声类型支持的文件格式（仅支持MP3/OGG/FLAC/AAC/MP2/M4A）
  getSupportedDataTypes(): void {
    try {
      // getSupportedDataTypes查询通知铃声支持的文件格式
      let dataTypeList: Array<uniformTypeDescriptor.UniformDataType> =
        ringtone.getSupportedDataTypes(ringtone.RingtoneType.NOTIFICATION);
      this.dataTypeList = dataTypeList.map(type => type.toString());
      hilog.info(DOMAIN, APP_TAG, '支持的文件格式: ' + JSON.stringify(this.dataTypeList));
      this.message = '查询成功';
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, APP_TAG, '查询文件格式失败: ' + err.message);
      this.message = '查询失败: ' + err.message;
    }
  }

  // 查询指定铃声类型和文件格式的最大时长（闹钟300秒，来电60秒，短信和通知7秒）
  getSupportedMaxDuration(): void {
    try {
      // getSupportedMaxDuration查询短信铃声MP3格式的最大时长
      this.maxDuration = ringtone.getSupportedMaxDuration(
        ringtone.RingtoneType.MESSAGE,
        uniformTypeDescriptor.UniformDataType.MP3
      );
      hilog.info(DOMAIN, APP_TAG, '最大时长: ' + this.maxDuration);
      this.message = '查询成功';
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, APP_TAG, '查询最大时长失败: ' + err.message);
      this.message = '查询失败: ' + err.message;
    }
  }

  // 设置铃声（Promise方式）：拉起系统铃声设置弹窗让用户选择铃声类型并设置
  async setRingtonePromise(): Promise<void> {
    // 文件路径必须具有访问权限，文件名长度限制为1000字符
    let audioPath = this.context.filesDir + '/test.mp3';
    // 提取文件名
    let splitList = audioPath.split('/');
    let fileName = splitList[splitList.length - 1];

    hilog.info(DOMAIN, APP_TAG, '音频路径: ' + audioPath);
    hilog.info(DOMAIN, APP_TAG, '文件名: ' + fileName);

    try {
      // startRingtoneSetting拉起系统铃声设置弹窗（必须拉起弹窗让用户确认，不支持后台静默设置）
      await ringtone.startRingtoneSetting(this.context, audioPath, fileName).then(res => {
        hilog.info(DOMAIN, APP_TAG, '设置的铃声类型: ' + JSON.stringify(res));
        this.message = '设置成功: ' + this.getRingtoneTypeName(res);
      });
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      this.handleError(err);
    }
  }

  // 设置铃声（Callback方式）
  setRingtoneCallback(): void {
    let audioPath = this.context.filesDir + '/test.mp3';
    // 提取文件名
    let splitList = audioPath.split('/');
    let fileName = splitList[splitList.length - 1];

    hilog.info(DOMAIN, APP_TAG, '音频路径: ' + audioPath);
    hilog.info(DOMAIN, APP_TAG, '文件名: ' + fileName);

    try {
      // startRingtoneSetting拉起系统铃声设置弹窗（Callback方式）
      ringtone.startRingtoneSetting(this.context, audioPath, fileName, (err, res) => {
        if (err) {
          this.handleError(err);
        } else {
          hilog.info(DOMAIN, APP_TAG, '设置的铃声类型: ' + JSON.stringify(res));
          this.message = '设置成功: ' + this.getRingtoneTypeName(res);
        }
      });
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      this.handleError(err);
    }
  }

  // 错误处理：401参数错误、1011600001用户取消、1011600002文件不存在、1011600003弹出框错误、1011600004调用系统接口失败、1011699999系统内部错误
  handleError(err: BusinessError): void {
    hilog.error(DOMAIN, APP_TAG, '设置铃声失败: ' + err.message + ', 错误码: ' + err.code);

    switch (err.code) {
      // 401: 参数非法
      case 401:
        this.message = '参数错误，请检查参数是否正确';
        break;
      // 1011600001: 用户取消（正常情况，不做额外处理）
      case 1011600001:
        this.message = '用户取消设置铃声';
        break;
      // 1011600002: 文件不存在
      case 1011600002:
        this.message = '文件不存在，请检查文件路径';
        break;
      // 1011600003: 弹出框错误，稍后重试
      case 1011600003:
        this.message = '弹出框错误，请稍后重试';
        break;
      // 1011600004: 调用系统接口失败
      case 1011600004:
        this.message = '调用系统接口失败';
        break;
      // 1011699999: 系统内部错误
      case 1011699999:
        this.message = '系统内部错误';
        break;
      default:
        this.message = '未知错误: ' + err.message;
    }
  }
}