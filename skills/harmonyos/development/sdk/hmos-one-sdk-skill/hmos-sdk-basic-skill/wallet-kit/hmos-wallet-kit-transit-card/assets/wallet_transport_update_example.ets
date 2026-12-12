import { common } from '@kit.AbilityKit';
import { walletTransitCard } from '@kit.WalletKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct WalletTransportUpdateExample {
  // TransitCardClient实例，构造方法第二个入参callerId是接口调用方ID，需联系钱包运营申请获取
  private transitCardClient: walletTransitCard.TransitCardClient = 
    new walletTransitCard.TransitCardClient(
      this.getUIContext().getHostContext() as common.UIAbilityContext, 
      'callerId'
    );
  
  private cardMetadataList: walletTransitCard.CardMetadataInDevice[] = [];
  private selectedCard: walletTransitCard.CardMetadata | null = null;
  private selectedDeviceId: string = '';

  // 获取设备上可开卡和已开通的交通卡列表，返回空数组可能设备无eSE芯片或钱包环境未初始化
  async getCardMetadataInDevice(): Promise<void> {
    try {
      this.cardMetadataList = await this.transitCardClient.getCardMetadataInDevice(
        walletTransitCard.DeviceType.DEVICE_PHONE
      );
      
      if (this.cardMetadataList.length === 0) {
        console.info('当前设备上没有可访问的交通卡');
        return;
      }
      
      console.info(`成功获取交通卡列表，共${this.cardMetadataList.length}个设备`);
      
      for (const deviceInfo of this.cardMetadataList) {
        console.info(`设备: ${deviceInfo.displayName}, ID: ${deviceInfo.deviceId}`);
        
        for (const card of deviceInfo.cardMetadata) {
          console.info(`  卡片: issuerId=${card.issuerId}, logicalCardNumber=${card.logicalCardNumber}`);
          
          // logicalCardNumber存在表示已开通
          if (card.logicalCardNumber && card.balance) {
            console.info(`    已开通，余额: ${card.balance}分`);
            this.selectedCard = card;
            this.selectedDeviceId = deviceInfo.deviceId;
          } else {
            console.info(`    未开通`);
          }
        }
      }
    } catch (error) {
      const err = error as BusinessError;
      console.error(`获取交通卡列表失败，错误码:${err.code}, 错误信息:${err.message}`);
      await this.handleGetCardsError(err);
    }
  }

  // 更新流程：生成更新业务订单（开发者后台实现）-> 发起更新；适用于卡片有效期续期、卡内数据更新
  async updateTransitCard(): Promise<void> {
    if (!this.selectedCard || !this.selectedCard.logicalCardNumber) {
      console.error('请先选择一张已开通的交通卡');
      return;
    }

    const logicalCardNumber = this.selectedCard.logicalCardNumber;
    const specifiedDeviceId = this.selectedDeviceId;
    // 开发者后台生成serverOrderId
    const serverOrderId = await this.generateUpdateOrder(logicalCardNumber);

    if (!serverOrderId) {
      console.error('生成更新订单失败');
      return;
    }

    try {
      // 更新指定交通卡的卡内数据（如有效期）
      await this.transitCardClient.updateTransitCard(
        logicalCardNumber,
        specifiedDeviceId,
        serverOrderId
      );
      
      console.info('交通卡更新成功');
      
      await this.getCardMetadataInDevice();
      
    } catch (error) {
      const err = error as BusinessError;
      console.error(`交通卡更新失败，错误码:${err.code}, 错误信息:${err.message}`);
      await this.handleUpdateError(err, logicalCardNumber, specifiedDeviceId, serverOrderId);
    }
  }

  async generateUpdateOrder(cardNumber: string): Promise<string> {
    console.info(`为卡片${cardNumber}生成更新订单...`);
    
    const serverOrderId = 'ORDER_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9);
    
    console.info(`订单ID生成成功: ${serverOrderId}`);
    
    return serverOrderId;
  }

  async handleGetCardsError(error: BusinessError): Promise<void> {
    switch (error.code) {
      case 1010200001:
        console.error('没有权限访问钱包应用');
        console.info('请联系钱包运营申请交通卡服务并获取callerId');
        break;
        
      case 1010200002:
        console.error('钱包应用未安装');
        console.info('请在应用市场下载并安装钱包应用');
        break;
        
      case 1010200003:
        console.error('钱包环境未准备就绪');
        console.info('尝试初始化钱包环境...');
        try {
          await this.transitCardClient.setupWalletEnvironment();
          console.info('钱包环境初始化成功，重新获取交通卡列表');
          await this.getCardMetadataInDevice();
        } catch (setupError) {
          console.error('钱包环境初始化失败');
        }
        break;
        
      case 1010200006:
        console.error('设备远端匹配的手表无法连接');
        console.info('请检查手表设备的连接状态');
        break;
        
      case 1010210701:
        console.error('Caller Token校验失败');
        console.info('请检查传入的token是否正确');
        break;
        
      case 1010210702:
        console.error('无法获取卡的元数据');
        console.info('请重新调用接口重试');
        break;
        
      default:
        console.error(`未知错误: ${error.code}, ${error.message}`);
    }
  }

  // 更新错误处理：1010210501卡不存在, 1010210502卡状态不正确, 1010210503订单确认失败, 1010210519卡更新失败
  async handleUpdateError(
    error: BusinessError,
    logicalCardNumber: string,
    specifiedDeviceId: string,
    serverOrderId: string
  ): Promise<void> {
    switch (error.code) {
      case 1010200001:
        console.error('没有权限访问钱包应用');
        break;
        
      case 1010200002:
        console.error('钱包应用未安装');
        break;
        
      case 1010200003:
        // 钱包环境未初始化，降级处理：初始化后重新更新
        console.error('钱包环境未准备就绪');
        console.info('尝试初始化钱包环境并重新更新...');
        try {
          await this.transitCardClient.setupWalletEnvironment();
          await this.transitCardClient.updateTransitCard(
            logicalCardNumber,
            specifiedDeviceId,
            serverOrderId
          );
          console.info('降级处理后更新成功');
        } catch (retryError) {
          console.error('降级处理后仍失败');
        }
        break;
        
      case 1010200006:
        // 配对的手表无法连接
        console.error('设备远端匹配的手表无法连接');
        break;
        
      case 1010200010:
        console.error('网络连接失败');
        console.info('请检查网络连接并重试');
        break;
        
      case 1010210501:
        // 指定的卡不存在
        console.error('指定的卡不存在');
        console.info('请检查cardNumber是否正确，或重新获取交通卡列表');
        break;
        
      case 1010210502:
        // 卡状态不正确
        console.error('卡状态不正确');
        console.info('请重新调用updateTransitCard接口');
        break;
        
      case 1010210503:
        // 确认订单失败
        console.error('确认订单失败');
        console.info('请检查serverOrderId是否正确，订单状态是否正确');
        break;
        
      case 1010210519:
        // 卡更新失败
        console.error('卡更新失败');
        console.info('请重新调用updateTransitCard接口');
        break;
        
      case 1010200014:
        // 非机主用户
        console.error('非机主用户');
        console.info('请切换到机主用户');
        break;
        
      default:
        console.error(`未知错误: ${error.code}, ${error.message}`);
    }
  }

  build() {
    Column() {
      Text('交通卡更新示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });
      
      Button('获取交通卡列表')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.getCardMetadataInDevice();
        })
        .margin({ bottom: 10 });
      
      Button('更新交通卡')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.updateTransitCard();
        })
        .margin({ bottom: 10 });
      
      if (this.selectedCard) {
        Text(`已选择卡片: ${this.selectedCard.logicalCardNumber || '未开通'}`)
          .fontSize(16)
          .margin({ top: 10 });
        
        if (this.selectedCard.balance) {
          Text(`余额: ${this.selectedCard.balance}分`)
            .fontSize(16);
        }
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }
}