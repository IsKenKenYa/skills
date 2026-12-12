import { healthStore } from '@kit.HealthServiceKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct AuthorizationExample {
  private context: common.UIAbilityContext | undefined;

  aboutToAppear() {
    // context必须为UIAbilityContext类型，通过this.getUIContext().getHostContext()获取
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  // 拉起华为账号登录和授权界面，由用户自主授权数据访问权限；授权参数中的权限必须在申请运动健康服务时已勾选
  async requestAuthorization() {
    if (!this.context) {
      hilog.error(0x0000, 'AuthorizationExample', 'Context is not available');
      return;
    }

    let authorizationParameter: healthStore.AuthorizationRequest = {
      readDataTypes: [
        healthStore.exerciseSequenceHelper.DATA_TYPE,
        healthStore.samplePointHelper.heartRate.DATA_TYPE
      ],
      writeDataTypes: [
        healthStore.exerciseSequenceHelper.DATA_TYPE,
        healthStore.samplePointHelper.heartRate.DATA_TYPE
      ]
    };

    try {
      // 返回授权成功的读写数据类型列表；应用所能操作的用户数据是用户授权和运动健康服务审批通过的数据权限的交集
      let authorizationResponse = await healthStore.requestAuthorizations(
        this.context,
        authorizationParameter
      );

      hilog.info(0x0000, 'AuthorizationExample', 'Succeeded in requesting authorization.');

      authorizationResponse.writeDataTypes.forEach(dataType => {
        hilog.info(0x0000, 'AuthorizationExample', `Granted write data type: ${dataType.name}`);
      });

      authorizationResponse.readDataTypes.forEach(dataType => {
        hilog.info(0x0000, 'AuthorizationExample', `Granted read data type: ${dataType.name}`);
      });

      AlertDialog.show({
        title: '授权成功',
        message: `已授权读取${authorizationResponse.readDataTypes.length}种数据类型，写入${authorizationResponse.writeDataTypes.length}种数据类型`
      });

    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(0x0000, 'AuthorizationExample', `Failed to request authorization. Code: ${error.code}, message: ${error.message}`);

      this.handleAuthorizationError(error);
    }
  }

  // 错误码：201权限验证失败；401参数错误；1002701001网络错误；1002702001账号未登录华为账号；1001502012用户取消授权；1002703001用户隐私未同意
  private handleAuthorizationError(error: BusinessError) {
    let errorMessage = '';

    switch (error.code) {
      case 201:
        errorMessage = '权限验证失败，请检查应用配置和授权状态';
        break;
      case 401:
        errorMessage = '参数错误，请检查授权参数配置';
        break;
      case 1002701001:
        errorMessage = '网络错误，请检查网络连接';
        break;
      case 1002702001:
        errorMessage = '账号未登录，请先登录华为账号';
        break;
      case 1001502012:
        errorMessage = '用户取消了授权';
        break;
      case 1002703001:
        errorMessage = '用户隐私未同意，请先启动运动健康App';
        break;
      default:
        errorMessage = `授权失败: ${error.message}`;
        break;
    }

    AlertDialog.show({
      title: '授权失败',
      message: errorMessage
    });
  }

  build() {
    Column() {
      Text('运动健康服务授权示例')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 50, bottom: 30 });

      Button('请求用户授权')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.requestAuthorization();
        });

      Text('点击按钮将拉起华为账号授权界面')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ top: 20 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }
}