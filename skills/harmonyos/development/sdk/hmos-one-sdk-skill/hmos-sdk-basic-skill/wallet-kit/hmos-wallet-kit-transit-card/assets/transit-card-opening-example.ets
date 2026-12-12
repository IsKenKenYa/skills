import { common } from '@kit.AbilityKit';
import { walletTransitCard } from '@kit.WalletKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct TransitCardOpeningExample {
  // TransitCardClient实例，构造方法第二个入参callerId是接口调用方ID，需联系钱包运营申请获取
  private transitCardClient: walletTransitCard.TransitCardClient = 
    new walletTransitCard.TransitCardClient(
      this.getUIContext().getHostContext() as common.UIAbilityContext, 
      'callerId'
    );
  
  @State cardList: walletTransitCard.CardMetadataInDevice[] = [];
  @State selectedCard: walletTransitCard.CardMetadata | null = null;
  @State selectedDeviceId: string = '';
  @State statusMessage: string = '准备开通交通卡';
  @State isLoading: boolean = false;

  aboutToAppear() {
    this.loadCardList();
  }

  // 获取设备上可开卡和已开通的交通卡列表，返回空数组可能设备无eSE芯片或钱包环境未初始化
  async loadCardList(): Promise<void> {
    this.isLoading = true;
    this.statusMessage = '正在获取交通卡列表...';
    
    try {
      const result = await this.transitCardClient.getCardMetadataInDevice(
        walletTransitCard.DeviceType.DEVICE_PHONE
      );
      
      this.cardList = result;
      
      if (result.length === 0) {
        this.statusMessage = '当前设备不支持开通交通卡';
      } else {
        this.statusMessage = '获取成功，请选择要开通的交通卡';
      }
    } catch (err) {
      const error = err as BusinessError;
      this.statusMessage = `获取失败: ${error.message}`;
      this.handleError(error);
    } finally {
      this.isLoading = false;
    }
  }

  // 开通流程：检查开卡条件获取凭证 -> 后台生成订单 -> 完成开卡
  async openSelectedCard(): Promise<void> {
    if (!this.selectedCard || !this.selectedDeviceId) {
      this.statusMessage = '请先选择要开通的交通卡';
      return;
    }

    // logicalCardNumber存在表示已开通，无需重复开通
    if (this.selectedCard.logicalCardNumber) {
      this.statusMessage = '此交通卡已开通';
      return;
    }

    this.isLoading = true;
    this.statusMessage = '正在检查开卡条件...';

    try {
      const issuerId = this.selectedCard.issuerId;
      // 检查开卡条件并获取开卡凭证addCardOpaqueData，凭证有时效限制，获取后应尽快使用
      const addCardOpaqueData = await this.transitCardClient.canAddTransitCard(
        issuerId,
        this.selectedDeviceId
      );

      this.statusMessage = '开卡条件检查通过，正在提交订单...';

      // 开发者后台生成serverOrderId（需提交addCardOpaqueData和订单信息到后台、完成支付、下发到SP TSM服务器）
      const serverOrderId = await this.submitOrderToServer(
        addCardOpaqueData,
        issuerId
      );

      this.statusMessage = '订单已提交，正在开通交通卡...';

      // 完成开卡流程，开卡过程会跳转钱包应用页面，成功后返回卡片基本数据
      const cardMetadata = await this.transitCardClient.addTransitCard(
        addCardOpaqueData,
        serverOrderId
      );

      this.statusMessage = `交通卡开通成功！卡号: ${cardMetadata.cardNumber}`;
      
      if (cardMetadata.balance !== undefined) {
        this.statusMessage += `，余额: ${cardMetadata.balance}分`;
      }

      await this.loadCardList();

    } catch (err) {
      const error = err as BusinessError;
      this.statusMessage = `开卡失败: ${error.message}`;
      this.handleAddCardError(error);
    } finally {
      this.isLoading = false;
    }
  }

  // 向开发者后台服务器提交订单并获取serverOrderId，需完成支付后下发到SP TSM服务器
  async submitOrderToServer(
    addCardOpaqueData: string,
    issuerId: string
  ): Promise<string> {
    try {
      const response = await fetch('https://your-server.com/api/transit-card/order', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          addCardOpaqueData: addCardOpaqueData,
          issuerId: issuerId,
          userId: 'user-id',
          amount: 100,
        }),
      });

      if (!response.ok) {
        throw new Error('订单提交失败');
      }

      const data = await response.json();
      return data.serverOrderId;
    } catch (error) {
      throw new Error(`订单提交失败: ${error.message}`);
    }
  }

  // 通用错误处理：覆盖各操作常见错误码，钱包环境未初始化时自动降级重试
  handleError(error: BusinessError): void {
    switch (error.code) {
      case 1010200001:
        // 无权限访问钱包API，需联系钱包运营申请权限
        AlertDialog.show({
          message: '没有权限访问钱包API，请联系运营申请权限',
        });
        break;
      case 1010200002:
        // 钱包应用未安装，引导用户在应用市场下载
        AlertDialog.show({
          message: '钱包应用未安装，请在应用市场下载',
        });
        break;
      case 1010200003:
        // 钱包环境未初始化，调用setupWalletEnvironment初始化环境
        this.initWalletEnvironment();
        break;
      case 1010200010:
        // 网络连接失败
        AlertDialog.show({
          message: '网络连接失败，请检查网络设置',
        });
        break;
      default:
        AlertDialog.show({
          message: `未知错误: ${error.message}`,
        });
    }
  }

  // 开卡专属错误处理：凭证过期需重新获取，订单确认失败将自动退款
  handleAddCardError(error: BusinessError): void {
    switch (error.code) {
      case 1010210301:
        // 开卡凭证已过期，需重新调用canAddTransitCard获取新凭证
        AlertDialog.show({
          message: '开卡凭证已过期，请重新获取',
        });
        break;
      case 1010210302:
        // 订单确认失败，钱包会自动发起退款
        AlertDialog.show({
          message: '订单确认失败，订单将自动退款',
        });
        break;
      case 1010210319:
        // 添加卡失败
        AlertDialog.show({
          message: '添加卡失败，芯片可能空间不足',
        });
        break;
      case 1010200009:
        // 芯片空间已满，需删除不用的卡片释放空间
        AlertDialog.show({
          message: '芯片空间已满，无法添加新卡，请删除不用的卡片',
        });
        break;
      default:
        AlertDialog.show({
          message: `开卡失败: ${error.message}`,
        });
    }
  }

  // 初始化钱包环境，引导用户打开钱包应用同意协议并登录华为账号
  async initWalletEnvironment(): Promise<void> {
    try {
      await this.transitCardClient.setupWalletEnvironment();
      this.statusMessage = '钱包环境初始化成功，请重试';
      await this.loadCardList();
    } catch (err) {
      const error = err as BusinessError;
      this.statusMessage = `钱包环境初始化失败: ${error.message}`;
    }
  }

  selectCard(card: walletTransitCard.CardMetadata, deviceId: string): void {
    this.selectedCard = card;
    this.selectedDeviceId = deviceId;
    
    if (card.logicalCardNumber) {
      this.statusMessage = `已选择已开通的交通卡 ${card.cardNumber}`;
    } else {
      this.statusMessage = `已选择未开通的交通卡 ${card.issuerId}`;
    }
  }

  build() {
    Column() {
      Text('交通卡开通示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Text(this.statusMessage)
        .fontSize(16)
        .margin({ bottom: 20 });

      if (this.isLoading) {
        LoadingProgress()
          .size(50)
          .margin({ bottom: 20 });
      }

      if (this.cardList.length > 0) {
        List() {
          ForEach(this.cardList, (device: walletTransitCard.CardMetadataInDevice) => {
            ListItemGroup() {
              Text(`设备: ${device.displayName}`)
                .fontSize(18)
                .fontWeight(FontWeight.Medium)
                .margin({ top: 10, bottom: 10 });

              ForEach(device.cardMetadata, (card: walletTransitCard.CardMetadata) => {
                ListItem() {
                  Row() {
                    Column() {
                      Text(`交通卡ID: ${card.issuerId}`)
                        .fontSize(14);
                      
                      if (card.logicalCardNumber) {
                        Text(`卡号: ${card.cardNumber}`)
                          .fontSize(12);
                        Text(`余额: ${card.balance !== undefined ? card.balance + '分' : '未知'}`)
                          .fontSize(12);
                        Text('状态: 已开通')
                          .fontSize(12)
                          .fontColor(Color.Green);
                      } else {
                        Text('状态: 未开通')
                          .fontSize(12)
                          .fontColor(Color.Orange);
                      }
                    }
                    .width('80%');

                    Button('选择')
                      .size({ width: 80, height: 40 })
                      .onClick(() => this.selectCard(card, device.deviceId));
                  }
                  .width('100%')
                  .padding(10)
                  .backgroundColor(
                    this.selectedCard?.issuerId === card.issuerId 
                      ? '#E3F2FD' 
                      : '#FFFFFF'
                  );
                }
                .margin({ bottom: 5 });
              });
            }
          });
        }
        .width('100%')
        .height('50%');
      }

      Row() {
        Button('刷新列表')
          .size({ width: 120, height: 50 })
          .onClick(() => this.loadCardList())
          .enabled(!this.isLoading);

        Button('开通交通卡')
          .size({ width: 120, height: 50 })
          .onClick(() => this.openSelectedCard())
          .enabled(!this.isLoading && this.selectedCard !== null);
      }
      .margin({ top: 20 });
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}