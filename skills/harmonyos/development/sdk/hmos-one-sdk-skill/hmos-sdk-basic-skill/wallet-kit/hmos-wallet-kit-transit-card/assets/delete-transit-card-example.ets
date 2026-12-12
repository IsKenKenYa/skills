import { common } from '@kit.AbilityKit';
import { walletTransitCard } from '@kit.WalletKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct DeleteTransitCardExample {
  private transitCardClient: walletTransitCard.TransitCardClient | null = null;
  @State cardList: walletTransitCard.CardMetadataInDevice[] = [];
  @State selectedCard: walletTransitCard.CardMetadata | null = null;
  @State selectedDevice: walletTransitCard.CardMetadataInDevice | null = null;
  @State isLoading: boolean = false;
  @State message: string = '';
  
  aboutToAppear() {
    this.initTransitCardClient();
  }
  
  // 初始化TransitCardClient，构造方法第二个入参callerId需联系钱包运营申请获取
  initTransitCardClient() {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.transitCardClient = new walletTransitCard.TransitCardClient(context, 'your_callerId');
      console.info('TransitCardClient初始化成功');
    } catch (error) {
      console.error('TransitCardClient初始化失败', error);
      this.message = '初始化失败，请检查callerId配置';
    }
  }
  
  // 获取设备上可开卡和已开通的交通卡列表，返回空数组可能设备无eSE芯片或钱包环境未初始化
  async loadCardList() {
    if (!this.transitCardClient) {
      this.message = 'TransitCardClient未初始化';
      return;
    }
    
    this.isLoading = true;
    this.message = '正在加载交通卡列表...';
    
    try {
      const result = await this.transitCardClient.getCardMetadataInDevice(
        walletTransitCard.DeviceType.DEVICE_PHONE
      );
      
      this.cardList = result;
      
      if (result.length === 0) {
        this.message = '当前设备没有已开通的交通卡';
      } else {
        this.message = `找到 ${result.length} 个设备有交通卡`;
      }
      
      console.info('成功获取交通卡信息');
      
    } catch (err) {
      const error = err as BusinessError;
      this.handleGetCardError(error);
    } finally {
      this.isLoading = false;
    }
  }
  
  // 初始化钱包环境，引导用户打开钱包应用同意协议并登录华为账号
  async setupWalletEnvironment() {
    if (!this.transitCardClient) {
      return;
    }
    
    try {
      await this.transitCardClient.setupWalletEnvironment();
      console.info('钱包环境初始化成功');
      this.message = '钱包环境已初始化，请重新加载交通卡列表';
    } catch (err) {
      const error = err as BusinessError;
      
      if (error.code === 1010200002) {
        this.message = '钱包应用未安装，请在应用市场安装';
      } else if (error.code === 1010200011) {
        this.message = '钱包环境初始化失败，请打开钱包应用并登录华为账号';
      } else {
        this.message = `钱包环境初始化失败：${error.message}`;
      }
    }
  }
  
  // 删卡流程：生成删卡业务订单（开发者后台实现）-> 执行删除；删除不可逆，会清除芯片中的卡片数据
  async deleteCard() {
    if (!this.transitCardClient) {
      this.message = 'TransitCardClient未初始化';
      return;
    }
    
    if (!this.selectedCard || !this.selectedDevice) {
      this.message = '请先选择要删除的交通卡';
      return;
    }
    
    this.isLoading = true;
    this.message = '正在删除交通卡...';
    
    try {
      const logicalCardNumber = this.selectedCard.logicalCardNumber || '';
      const specifiedDeviceId = this.selectedDevice.deviceId;
      
      if (!logicalCardNumber) {
        this.message = '所选卡片没有卡号信息，无法删除';
        return;
      }
      
      // 开发者后台生成删卡订单serverOrderId
      const serverOrderId = await this.generateDeleteOrder(logicalCardNumber, specifiedDeviceId);
      
      // 执行删除操作，成功后卡片数据将从设备芯片中清除
      await this.transitCardClient.deleteTransitCard(
        logicalCardNumber,
        specifiedDeviceId,
        serverOrderId
      );
      
      this.message = '交通卡删除成功';
      console.info('交通卡删除成功');
      
      await this.loadCardList();
      
      this.selectedCard = null;
      this.selectedDevice = null;
      
    } catch (err) {
      const error = err as BusinessError;
      this.handleDeleteError(error);
    } finally {
      this.isLoading = false;
    }
  }
  
  async generateDeleteOrder(logicalCardNumber: string, specifiedDeviceId: string): Promise<string> {
    try {
      const response = await fetch('https://your-server.com/api/transit-card/delete-order', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          logicalCardNumber: logicalCardNumber,
          deviceId: specifiedDeviceId,
          timestamp: Date.now()
        })
      });
      
      if (!response.ok) {
        throw new Error('生成删卡订单失败');
      }
      
      const data = await response.json();
      return data.serverOrderId;
      
    } catch (error) {
      console.error('生成删卡订单失败', error);
      throw new Error('生成删卡订单失败，请检查网络连接');
    }
  }
  
  handleGetCardError(error: BusinessError) {
    switch (error.code) {
      case 1010200001:
        this.message = '没有权限访问钱包API，请检查callerId是否正确';
        break;
      case 1010200002:
        this.message = '钱包应用未安装，请在应用市场安装';
        break;
      case 1010200003:
        this.message = '钱包环境未准备好，正在尝试初始化...';
        this.setupWalletEnvironment();
        break;
      case 1010200010:
        this.message = '网络连接失败，请检查网络设置';
        break;
      case 1010210701:
        this.message = 'Caller Token校验失败，请检查token是否正确';
        break;
      case 1010210702:
        this.message = '无法获取卡的元数据，请重试';
        break;
      default:
        this.message = `获取交通卡列表失败：${error.message}`;
    }
    
    console.error(`获取交通卡信息失败，code:${error.code}, message:${error.message}`);
  }
  
  // 删除错误处理：1010210601订单确认失败, 1010210619删除卡失败, 1010200014非机主用户, 1010200006手表无法连接
  handleDeleteError(error: BusinessError) {
    switch (error.code) {
      case 401:
        this.message = '参数错误，请检查卡号和设备ID是否正确';
        break;
      case 1010200001:
        this.message = '权限不足：请检查callerId是否正确';
        break;
      case 1010200002:
        this.message = '钱包应用未安装：请在应用市场安装';
        break;
      case 1010200003:
        this.message = '钱包环境未准备好：请打开钱包应用并登录华为账号';
        break;
      case 1010200006:
        // 配对的手表无法连接
        this.message = '设备连接失败：无法连接到配对的手表';
        break;
      case 1010200010:
        this.message = '网络错误：请检查网络连接';
        break;
      case 1010200013:
        this.message = '钱包应用内部异常，请稍后重试';
        break;
      case 1010200014:
        // 非机主用户，仅机主用户可以删除交通卡
        this.message = '权限错误：仅机主用户可以删除交通卡';
        break;
      case 1010210601:
        // 订单确认失败
        this.message = '订单确认失败：请检查serverOrderId是否正确';
        break;
      case 1010210619:
        // 删除卡失败
        this.message = '删除失败：请重试或联系客服';
        break;
      default:
        this.message = `删除失败：${error.message}`;
    }
    
    console.error(`删除交通卡失败，code:${error.code}, message:${error.message}`);
  }
  
  build() {
    Column() {
      Text('交通卡删卡示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 })
      
      if (this.isLoading) {
        LoadingProgress()
          .width(50)
          .height(50)
          .margin({ bottom: 20 })
      }
      
      Text(this.message)
        .fontSize(16)
        .margin({ bottom: 20 })
      
      Button('加载交通卡列表')
        .width('100%')
        .onClick(() => this.loadCardList())
        .margin({ bottom: 10 })
      
      if (this.cardList.length > 0) {
        ForEach(this.cardList, (device: walletTransitCard.CardMetadataInDevice) => {
          Column() {
            Text(`设备：${device.displayName}`)
              .fontSize(18)
              .fontWeight(FontWeight.Medium)
              .margin({ top: 10, bottom: 5 })
            
            ForEach(device.cardMetadata, (card: walletTransitCard.CardMetadata) => {
              if (card.logicalCardNumber) {
                Row() {
                  Column() {
                    Text(`卡号：${card.cardNumber || '未显示'}`)
                      .fontSize(14)
                    Text(`余额：${card.balance ? `${card.balance}分` : '未显示'}`)
                      .fontSize(14)
                  }
                  .layoutWeight(1)
                  
                  Radio({ value: card.logicalCardNumber, group: 'cardGroup' })
                    .onChange((isSelected: boolean) => {
                      if (isSelected) {
                        this.selectedCard = card;
                        this.selectedDevice = device;
                      }
                    })
                }
                .width('100%')
                .padding(10)
                .backgroundColor('#F0F0F0')
                .margin({ bottom: 5 })
              }
            })
          }
          .width('100%')
          .margin({ bottom: 10 })
        })
        
        Button('删除选中的交通卡')
          .width('100%')
          .onClick(() => this.deleteCard())
          .enabled(!this.isLoading && this.selectedCard !== null)
          .margin({ top: 20 })
      }
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
}