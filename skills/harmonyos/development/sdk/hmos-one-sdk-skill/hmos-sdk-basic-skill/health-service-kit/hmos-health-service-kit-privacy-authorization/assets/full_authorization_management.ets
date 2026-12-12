import { healthStore } from '@kit.HealthServiceKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct FullAuthorizationManagement {
  private context: common.UIAbilityContext | undefined;
  @State private authorizationStatus: string = '未授权';
  @State private grantedReadTypes: string[] = [];
  @State private grantedWriteTypes: string[] = [];
  @State private isInitialized: boolean = false;

  aboutToAppear() {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.initHealthService();
  }

  // 首次调用授权API前需先调用healthStore.init()初始化，仅首次调用需要
  async initHealthService() {
    if (!this.context) {
      hilog.error(0x0000, 'FullAuthorizationManagement', 'Context is not available');
      return;
    }

    try {
      await healthStore.init(this.context);
      this.isInitialized = true;
      hilog.info(0x0000, 'FullAuthorizationManagement', 'Health service initialized successfully');
      this.authorizationStatus = '已初始化';

      await this.checkCurrentAuthorization();
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(0x0000, 'FullAuthorizationManagement', `Failed to init. Code: ${error.code}, message: ${error.message}`);
      this.authorizationStatus = '初始化失败';
    }
  }

  // 查询当前已授权的数据类型读写权限状态
  async checkCurrentAuthorization() {
    let queryRequest: healthStore.AuthorizationRequest = {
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
      let response = await healthStore.getAuthorizations(queryRequest);
      
      this.grantedReadTypes = response.readDataTypes.map(dt => dt.name);
      this.grantedWriteTypes = response.writeDataTypes.map(dt => dt.name);

      if (this.grantedReadTypes.length > 0 || this.grantedWriteTypes.length > 0) {
        this.authorizationStatus = '已授权';
      } else {
        this.authorizationStatus = '未授权';
      }

      hilog.info(0x0000, 'FullAuthorizationManagement', 'Current authorization status checked');
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(0x0000, 'FullAuthorizationManagement', `Failed to check authorization. Code: ${error.code}`);
    }
  }

  // 拉起华为账号登录和授权界面，由用户自主授权数据访问权限
  async requestAuthorization() {
    if (!this.context) {
      hilog.error(0x0000, 'FullAuthorizationManagement', 'Context is not available');
      return;
    }

    let authorizationParameter: healthStore.AuthorizationRequest = {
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
      let authorizationResponse = await healthStore.requestAuthorizations(
        this.context,
        authorizationParameter
      );

      hilog.info(0x0000, 'FullAuthorizationManagement', 'Authorization succeeded');

      this.grantedReadTypes = authorizationResponse.readDataTypes.map(dt => dt.name);
      this.grantedWriteTypes = authorizationResponse.writeDataTypes.map(dt => dt.name);

      if (this.grantedReadTypes.length > 0 || this.grantedWriteTypes.length > 0) {
        this.authorizationStatus = '已授权';
      } else {
        this.authorizationStatus = '部分授权或未授权';
      }

      AlertDialog.show({
        title: '授权成功',
        message: `读取权限: ${this.grantedReadTypes.length}种\n写入权限: ${this.grantedWriteTypes.length}种`
      });

    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(0x0000, 'FullAuthorizationManagement', `Authorization failed. Code: ${error.code}, message: ${error.message}`);
      this.handleAuthorizationError(error);
    }
  }

  async cancelAuthorization() {
    AlertDialog.show({
      title: '确认取消授权',
      message: '取消授权后，应用将无法访问您的运动健康数据。是否继续？',
      primaryButton: {
        value: '取消授权',
        action: async () => {
          try {
            await healthStore.cancelAuthorizations();
            
            hilog.info(0x0000, 'FullAuthorizationManagement', 'Authorization canceled');

            this.grantedReadTypes = [];
            this.grantedWriteTypes = [];
            this.authorizationStatus = '未授权';

            AlertDialog.show({
              title: '取消成功',
              message: '已取消所有授权'
            });

          } catch (err) {
            const error: BusinessError = err as BusinessError;
            hilog.error(0x0000, 'FullAuthorizationManagement', `Cancel failed. Code: ${error.code}`);
            this.handleAuthorizationError(error);
          }
        }
      },
      secondaryButton: {
        value: '暂不取消',
        action: () => {
          hilog.info(0x0000, 'FullAuthorizationManagement', 'User cancelled cancellation');
        }
      }
    });
  }

  // 错误码：201权限验证失败；401参数错误；1002701001网络错误；1002702001账号未登录；1002703001用户隐私未同意；1001502012用户取消授权
  private handleAuthorizationError(error: BusinessError) {
    let errorMessage = '';

    switch (error.code) {
      case 201:
        errorMessage = '权限验证失败，请检查应用配置';
        break;
      case 401:
        errorMessage = '参数错误，请检查参数配置';
        break;
      case 1002701001:
        errorMessage = '网络错误，请检查网络连接';
        break;
      case 1002702001:
        errorMessage = '账号未登录，请先登录华为账号';
        break;
      case 1002703001:
        errorMessage = '用户隐私未同意，请启动运动健康App';
        break;
      case 1001502012:
        errorMessage = '用户取消了授权';
        break;
      default:
        errorMessage = `操作失败: ${error.message}`;
        break;
    }

    AlertDialog.show({
      title: '操作失败',
      message: errorMessage
    });
  }

  build() {
    Column() {
      Text('运动健康授权管理')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 50, bottom: 20 });

      Row() {
        Text('当前状态: ')
          .fontSize(16);
        Text(this.authorizationStatus)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.authorizationStatus === '已授权' ? '#00AA00' : '#AA0000');
      }
      .margin({ bottom: 20 });

      if (this.authorizationStatus === '已授权') {
        Column() {
          Text('已授权权限:')
            .fontSize(16)
            .fontWeight(FontWeight.Medium);

          if (this.grantedReadTypes.length > 0) {
            Text(`可读取: ${this.grantedReadTypes.join(', ')}`)
              .fontSize(14)
              .margin({ top: 10 });
          }

          if (this.grantedWriteTypes.length > 0) {
            Text(`可写入: ${this.grantedWriteTypes.join(', ')}`)
              .fontSize(14)
              .margin({ top: 5 });
          }
        }
        .width('80%')
        .padding(15)
        .backgroundColor('#F0F0F0')
        .borderRadius(10)
        .margin({ bottom: 20 });
      }

      Button('请求授权')
        .width('80%')
        .height(50)
        .margin({ bottom: 15 })
        .onClick(() => {
          this.requestAuthorization();
        });

      Button('查询权限')
        .width('80%')
        .height(50)
        .margin({ bottom: 15 })
        .onClick(() => {
          this.checkCurrentAuthorization();
        });

      Button('取消授权')
        .width('80%')
        .height(50)
        .backgroundColor('#FF0000')
        .enabled(this.authorizationStatus === '已授权')
        .onClick(() => {
          this.cancelAuthorization();
        });

      Text('完整授权管理示例')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ top: 20 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start);
  }
}