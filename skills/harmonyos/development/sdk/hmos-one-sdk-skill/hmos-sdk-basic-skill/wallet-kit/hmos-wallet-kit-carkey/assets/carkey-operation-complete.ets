import { common } from '@kit.AbilityKit';
import { walletPass } from '@kit.WalletKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct CarKeyOperation {
  // WalletPassClient实例，需在UIAbilityContext可用时创建
  private walletPassClient: walletPass.WalletPassClient = 
    new walletPass.WalletPassClient(this.getUIContext().getHostContext() as common.UIAbilityContext);
  
  // 服务号：hwpass.stdcarkey.xxx.xxx，总长度不超过32个英文小写字符
  private passType: string = 'hwpass.stdcarkey.xxx.xxx';
  // 卡券唯一标识：长度16字节，只能是字母和数字（全大写）
  private serialNumber: string = 'XXXXXXXXXXXXXXXX';
  // 目标设备类型：phone/wear/all
  private targetDeviceType: string = 'phone';
  // 开卡签名数据包，必须由车主服务器生成，格式为JWE字符串
  private jweContent: string = '';
  
  private passStatus: string = '未查询';
  private deviceSupport: number = -1;
  private passDeviceId: string = '';
  private cardStatus: number = -1;

  // 查询车钥匙开通情况：cardStatus 0=已开通且可用, 1=不可用；根据错误码路由到后续步骤
  async queryPassStatus(): Promise<void> {
    try {
      let passStr = JSON.stringify({
        passType: this.passType,
        serialNumber: this.serialNumber
      });
      
      const result: string = await this.walletPassClient.queryPass(passStr);
      console.info(`Succeeded in querying pass, result: ${result}`);
      
      const passInfo = JSON.parse(result);
      this.passDeviceId = passInfo.passDeviceId || '';
      this.cardStatus = passInfo.cardStatus || -1;
      
      if (this.cardStatus === 0) {
        this.passStatus = '车钥匙已开通且可用';
        console.info('车钥匙已开通且可用');
      } else if (this.cardStatus === 1) {
        this.passStatus = '车钥匙不可用';
        console.info('车钥匙不可用');
      }
    } catch (err) {
      const error = err as BusinessError;
      console.error(`Failed to query pass, code:${error.code}, message:${error.message}`);
      
      if (error.code === 1010220501) {
        // 查询卡券不存在，需检查设备支持能力
        this.passStatus = '车钥匙未开通';
        console.info('查询卡券不存在，需检查设备支持能力');
        await this.checkDeviceSupport();
      } else if (error.code === 1010200003) {
        // 访问钱包的前置环境没有准备好，需初始化环境
        this.passStatus = '钱包环境未准备';
        console.error('访问钱包的前置环境没有准备好');
        await this.initWalletEnvironment();
        await this.queryPassStatus();
      } else if (error.code === 1010200001) {
        this.passStatus = '权限不足';
        console.error('没有权限访问Wallet APIs');
      } else if (error.code === 1010200010) {
        this.passStatus = '网络错误';
        console.error('网络连接错误');
      } else {
        this.passStatus = `查询失败: ${error.message}`;
      }
    }
  }

  // 检查设备是否支持添加车钥匙：result 0=支持, 1=ROM过低, 2=钱包过低, 3=均过低
  async checkDeviceSupport(): Promise<void> {
    try {
      let passStr = JSON.stringify({
        passType: this.passType,
        targetDeviceType: this.targetDeviceType
      });
      
      const result: string = await this.walletPassClient.canAddPass(passStr);
      console.info(`Succeeded in checking addPass, result:${result}`);
      
      const checkInfo = JSON.parse(result);
      this.deviceSupport = checkInfo.result;
      
      switch (this.deviceSupport) {
        case 0:
          console.info('当前设备支持添加车钥匙');
          await this.queryDeviceInfo();
          break;
        case 1:
          console.error('ROM版本过低，需升级系统');
          break;
        case 2:
          console.error('钱包版本过低，需升级钱包App');
          break;
        case 3:
          console.error('ROM版本和钱包版本均过低');
          break;
      }
    } catch (err) {
      const error = err as BusinessError;
      console.error(`Failed to check addPass, code:${error.code}, message:${error.message}`);
      
      if (error.code === 1010200003) {
        console.error('访问钱包的前置环境没有准备好');
        await this.initWalletEnvironment();
        await this.checkDeviceSupport();
      } else if (error.code === 1010200004) {
        console.error('设备不支持此卡片');
      } else if (error.code === 1010200009) {
        console.error('芯片空间已满，无法添加更多卡片');
      }
    }
  }

  // 初始化钱包开通环境，引导用户跳转钱包App完成应用初始化
  async initWalletEnvironment(): Promise<void> {
    try {
      let passStr = JSON.stringify({
        targetDeviceType: this.targetDeviceType
      });
      
      await this.walletPassClient.initWalletEnvironment(passStr);
      console.info('Succeeded in initiating walletEnvironment');
      this.passStatus = '钱包环境已初始化';
    } catch (err) {
      const error = err as BusinessError;
      console.error(`Failed to initiate walletEnvironment, code:${error.code}, message:${error.message}`);
      
      if (error.code === 1010200005) {
        this.passStatus = '用户取消了初始化';
        console.error('用户取消了操作');
      } else if (error.code === 1010200011) {
        this.passStatus = '初始化环境失败';
        console.error('初始化环境失败');
      } else if (error.code === 1010200017) {
        this.passStatus = '钱包应用被关闭';
        console.error('钱包应用被用户关闭');
      }
    }
  }

  // 查询设备信息获取设备唯一标识passDeviceId等，用于关联云侧卡券提升安全性
  async queryDeviceInfo(): Promise<void> {
    try {
      let passStr = JSON.stringify({
        passType: this.passType,
        targetDeviceType: this.targetDeviceType
      });
      
      const result: string = await this.walletPassClient.queryPassDeviceInfo(passStr);
      console.info(`Succeeded in querying passDeviceInfo, result:${result}`);
      
      const deviceInfo = JSON.parse(result);
      console.info(`设备类型: ${deviceInfo.deviceType}`);
      console.info(`设备标识: ${deviceInfo.passDeviceId}`);
      console.info(`设备型号: ${deviceInfo.deviceModel}`);
      console.info(`能力版本: ${deviceInfo.passCapabilityVersion}`);
      console.info(`设备能力集: ${deviceInfo.deviceCapabilities}`);
      
      this.passDeviceId = deviceInfo.passDeviceId || '';
    } catch (err) {
      const error = err as BusinessError;
      console.error(`Failed to query passDeviceInfo, code:${error.code}, message:${error.message}`);
    }
  }

  // 添加车钥匙到钱包应用并激活，jweContent必须由车主服务器生成
  async addCarKey(jweData: string): Promise<void> {
    try {
      if (!jweData) {
        console.error('JWE数据为空，无法添加车钥匙');
        return;
      }
      
      let passStr = JSON.stringify({
        jweContent: jweData
      });
      
      const result: string = await this.walletPassClient.addPass(passStr);
      console.info(`Succeeded in adding pass, result:${result}`);
      
      const passInfo = JSON.parse(result);
      this.passType = passInfo.passType || this.passType;
      this.serialNumber = passInfo.serialNumber || this.serialNumber;
      this.passDeviceId = passInfo.passDeviceId || '';
      this.passStatus = '车钥匙已成功开通';
      
      console.info(`开通的服务号: ${this.passType}`);
      console.info(`卡券唯一标识: ${this.serialNumber}`);
      console.info(`开卡设备类型: ${passInfo.deviceType}`);
      console.info(`设备标识: ${this.passDeviceId}`);
      
      await this.viewCarKeyDetail();
    } catch (err) {
      const error = err as BusinessError;
      console.error(`Failed to add pass, code:${error.code}, message:${error.message}`);
      
      switch (error.code) {
        case 1010220401:
          this.passStatus = '签名验证失败';
          console.error('签名验证失败，检查JWE数据是否正确生成');
          break;
        case 1010220402:
          this.passStatus = '数据解密失败';
          console.error('数据解密失败，检查JWE数据格式是否正确');
          break;
        case 1010220403:
          this.passStatus = '实例ID不存在';
          console.error('实例ID不存在，检查serialNumber是否正确');
          break;
        case 1010220404:
          this.passStatus = '实例ID已使用';
          console.error('实例ID已使用，需使用新的serialNumber');
          break;
        case 1010220002:
          this.passStatus = '卡片已存在';
          console.error('卡片已存在于指定设备中');
          await this.viewCarKeyDetail();
          break;
        case 1010200009:
          this.passStatus = '芯片空间已满';
          console.error('芯片空间已满，无法添加更多卡片');
          break;
        case 1010200004:
          this.passStatus = '设备不支持';
          console.error('设备不支持此卡片');
          break;
        case 1010200005:
          this.passStatus = '用户取消操作';
          console.error('用户取消了操作');
          break;
        case 1010200015:
          this.passStatus = '儿童账号不可用';
          console.error('此卡片对儿童账号不可用');
          break;
        case 1010200016:
          this.passStatus = '地区不支持';
          console.error('此卡片对当前国家或地区不可用');
          break;
        default:
          this.passStatus = `开通失败: ${error.message}`;
          console.error(`其他错误: ${error.message}`);
      }
    }
  }

  // 跳转钱包查看车钥匙详情页
  async viewCarKeyDetail(): Promise<void> {
    try {
      let passStr = JSON.stringify({
        passType: this.passType,
        serialNumber: this.serialNumber
      });
      
      await this.walletPassClient.viewPass(passStr);
      console.info('Succeeded in viewing pass');
      this.passStatus = '已跳转钱包查看车钥匙详情';
    } catch (err) {
      const error = err as BusinessError;
      console.error(`Failed to view pass, code:${error.code}, message:${error.message}`);
      
      if (error.code === 1010200002) {
        this.passStatus = '钱包应用未找到';
        console.error('钱包应用未找到，请安装钱包应用');
      }
    }
  }

  // 完整开通流程：查询->检查->初始化->设备信息->添加->查看
  async startFullOperation(jweData: string): Promise<void> {
    console.info('=== 开始车钥匙开通流程 ===');
    
    await this.queryPassStatus();
    
    if (this.passStatus === '车钥匙已开通且可用' || this.passStatus === '卡片已存在') {
      console.info('车钥匙已开通，无需重复添加');
      await this.viewCarKeyDetail();
      return;
    }
    
    if (this.passStatus === '车钥匙未开通' && this.deviceSupport === 0) {
      console.info('设备支持，开始添加车钥匙');
      await this.addCarKey(jweData);
    }
    
    console.info('=== 车钥匙开通流程结束 ===');
    console.info(`最终状态: ${this.passStatus}`);
  }

  build() {
    Column() {
      Text('数字车钥匙开通示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });
      
      Text(`状态: ${this.passStatus}`)
        .fontSize(16)
        .margin({ bottom: 10 });
      
      Text(`设备支持: ${this.deviceSupport === 0 ? '支持' : '不支持'}`)
        .fontSize(16)
        .margin({ bottom: 10 });
      
      Button('查询车钥匙状态')
        .onClick(() => {
          this.queryPassStatus();
        })
        .width('80%')
        .margin({ bottom: 10 });
      
      Button('检查设备支持')
        .onClick(() => {
          this.checkDeviceSupport();
        })
        .width('80%')
        .margin({ bottom: 10 });
      
      Button('初始化钱包环境')
        .onClick(() => {
          this.initWalletEnvironment();
        })
        .width('80%')
        .margin({ bottom: 10 });
      
      Button('查询设备信息')
        .onClick(() => {
          this.queryDeviceInfo();
        })
        .width('80%')
        .margin({ bottom: 10 });
      
      Button('添加车钥匙')
        .onClick(() => {
          this.addCarKey(this.jweContent);
        })
        .width('80%')
        .margin({ bottom: 10 });
      
      Button('查看车钥匙详情')
        .onClick(() => {
          this.viewCarKeyDetail();
        })
        .width('80%')
        .margin({ bottom: 10 });
      
      Button('执行完整流程')
        .onClick(() => {
          this.startFullOperation(this.jweContent);
        })
        .width('80%')
        .margin({ bottom: 10 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Center);
  }
}