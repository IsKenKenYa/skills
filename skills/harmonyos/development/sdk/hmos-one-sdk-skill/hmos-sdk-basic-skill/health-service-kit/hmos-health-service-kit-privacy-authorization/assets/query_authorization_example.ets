import { healthStore } from '@kit.HealthServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct QueryAuthorizationExample {
  private grantedReadTypes: string[] = [];
  private grantedWriteTypes: string[] = [];

  // 查询已授权的数据类型读写权限状态
  async queryAuthorization() {
    let queryAuthorizationRequest: healthStore.AuthorizationRequest = {
      readDataTypes: [
        healthStore.exerciseSequenceHelper.DATA_TYPE,
        healthStore.samplePointHelper.heartRate.DATA_TYPE,
        healthStore.samplePointHelper.stepCount.DATA_TYPE
      ],
      writeDataTypes: [
        healthStore.exerciseSequenceHelper.DATA_TYPE,
        healthStore.samplePointHelper.heartRate.DATA_TYPE
      ]
    };

    try {
      let queryAuthorizationResponse = await healthStore.getAuthorizations(queryAuthorizationRequest);

      hilog.info(0x0000, 'QueryAuthorizationExample', 'Succeeded in getting authorization.');

      this.grantedReadTypes = [];
      queryAuthorizationResponse.readDataTypes.forEach(dataType => {
        hilog.info(0x0000, 'QueryAuthorizationExample', `Granted read data type: ${dataType.name}`);
        this.grantedReadTypes.push(dataType.name);
      });

      this.grantedWriteTypes = [];
      queryAuthorizationResponse.writeDataTypes.forEach(dataType => {
        hilog.info(0x0000, 'QueryAuthorizationExample', `Granted write data type: ${dataType.name}`);
        this.grantedWriteTypes.push(dataType.name);
      });

      AlertDialog.show({
        title: '权限查询成功',
        message: `可读取数据类型: ${this.grantedReadTypes.join(', ')}\n可写入数据类型: ${this.grantedWriteTypes.join(', ')}`
      });

    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(0x0000, 'QueryAuthorizationExample', `Failed to get authorization. Code: ${error.code}, message: ${error.message}`);

      this.handleQueryError(error);
    }
  }

  // 错误码：201权限验证失败；401参数错误；1002701001网络错误；1002702001账号未登录；1002702002获取账号信息失败
  private handleQueryError(error: BusinessError) {
    let errorMessage = '';

    switch (error.code) {
      case 201:
        errorMessage = '权限验证失败，请检查应用配置';
        break;
      case 401:
        errorMessage = '参数错误，请检查查询参数';
        break;
      case 1002701001:
        errorMessage = '网络错误，请检查网络连接';
        break;
      case 1002702001:
        errorMessage = '账号未登录，请先登录华为账号';
        break;
      case 1002702002:
        errorMessage = '账号异常，获取账号信息失败';
        break;
      default:
        errorMessage = `查询失败: ${error.message}`;
        break;
    }

    AlertDialog.show({
      title: '查询失败',
      message: errorMessage
    });
  }

  build() {
    Column() {
      Text('查询健康权限示例')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 50, bottom: 30 });

      Button('查询已授权权限')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.queryAuthorization();
        });

      if (this.grantedReadTypes.length > 0 || this.grantedWriteTypes.length > 0) {
        Column() {
          Text('已授权权限列表:')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .margin({ top: 30 });

          if (this.grantedReadTypes.length > 0) {
            Text(`可读取: ${this.grantedReadTypes.join(', ')}`)
              .fontSize(14)
              .margin({ top: 10 });
          }

          if (this.grantedWriteTypes.length > 0) {
            Text(`可写入: ${this.grantedWriteTypes.join(', ')}`)
              .fontSize(14)
              .margin({ top: 10 });
          }
        }
        .width('80%')
        .padding(15)
        .backgroundColor('#F0F0F0')
        .borderRadius(10);
      }

      Text('点击按钮查询当前已授权的数据类型')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ top: 20 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }
}