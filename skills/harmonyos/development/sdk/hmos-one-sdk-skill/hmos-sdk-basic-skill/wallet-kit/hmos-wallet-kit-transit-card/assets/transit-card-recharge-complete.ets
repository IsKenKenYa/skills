import { common } from '@kit.AbilityKit';
import { walletTransitCard } from '@kit.WalletKit';
import { BusinessError } from '@kit.BasicServicesKit';

interface CardData {
  balance: number;
  expireDate: string;
  metroStatus?: number;
  records?: TransactionRecord[];
}

interface TransactionRecord {
  type: number;
  amount: number;
  transDate: string;
  transactionNo: string;
}

interface RechargeResult {
  status: string;
  cardNumber: string;
  deviceId: string;
  orderId: string;
  amount: number;
  newBalance: number;
  timestamp: number;
}

@Entry
@Component
struct TransitCardRechargePage {
  // callerId需向钱包运营申请，不可硬编码，应从配置或服务端获取
  private callerId: string = 'YOUR_CALLER_ID_FROM_WALLET_OPERATOR';
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  // TransitCardClient实例，构造方法第二个入参callerId是接口调用方ID
  private transitCardClient: walletTransitCard.TransitCardClient = 
    new walletTransitCard.TransitCardClient(this.context, this.callerId);
  
  @State deviceCards: walletTransitCard.CardMetadataInDevice[] = [];
  @State selectedCard: walletTransitCard.CardMetadata | null = null;
  @State selectedDeviceId: string = '';
  @State selectedLogicalCardNumber: string = '';
  @State cardInfo: walletTransitCard.TransitCardInfo | null = null;
  @State currentBalance: number = 0;
  @State rechargeAmount: number = 10000;
  @State isRecharging: boolean = false;
  @State errorMessage: string = '';
  @State successMessage: string = '';

  aboutToAppear(): void {
    this.loadCardList();
  }

  // 获取设备上可开卡和已开通的交通卡列表，返回空数组可能设备无eSE芯片或钱包环境未初始化
  async loadCardList(): Promise<void> {
    try {
      this.errorMessage = '';
      const result: walletTransitCard.CardMetadataInDevice[] = 
        await this.transitCardClient.getCardMetadataInDevice(
          walletTransitCard.DeviceType.DEVICE_PHONE
        );
      
      this.deviceCards = result;
      
      if (result.length === 0) {
        this.errorMessage = '设备上没有可访问的交通卡';
      } else {
        for (const device of result) {
          console.info(`设备: ${device.displayName} (ID: ${device.deviceId})`);
          for (const card of device.cardMetadata) {
            // logicalCardNumber存在表示已开通
            if (card.logicalCardNumber && card.balance !== undefined) {
              console.info(`已开通卡片: ${card.cardNumber}, 余额: ${card.balance}分`);
            }
          }
        }
      }
    } catch (err) {
      const error = err as BusinessError;
      this.handleGetCardError(error);
    }
  }

  // 查询交通卡详情，customCardData含余额、过期时间等
  async selectCard(card: walletTransitCard.CardMetadata, deviceId: string): Promise<void> {
    try {
      this.errorMessage = '';
      this.selectedCard = card;
      this.selectedDeviceId = deviceId;
      this.selectedLogicalCardNumber = card.logicalCardNumber || '';
      
      if (!this.selectedLogicalCardNumber) {
        this.errorMessage = '该交通卡尚未开通';
        return;
      }
      
      const cardInfoResult = await this.transitCardClient.getTransitCardInfo(
        this.selectedLogicalCardNumber,
        this.selectedDeviceId
      );
      
      this.cardInfo = cardInfoResult;
      
      if (cardInfoResult.customCardData) {
        const cardData: CardData = JSON.parse(cardInfoResult.customCardData);
        this.currentBalance = cardData.balance;
      }
      
      console.info(`已选择卡片: ${cardInfoResult.cardNumber}, 当前余额: ${this.currentBalance}分`);
    } catch (err) {
      const error = err as BusinessError;
      this.handleQueryError(error);
    }
  }

  // 充值流程：后台生成订单 -> 支付 -> 发起充值；失败时钱包会自动发起退款
  async performRecharge(): Promise<void> {
    if (!this.selectedLogicalCardNumber || !this.selectedDeviceId) {
      this.errorMessage = '请先选择交通卡';
      return;
    }
    
    if (this.rechargeAmount <= 0) {
      this.errorMessage = '充值金额必须大于0';
      return;
    }
    
    this.isRecharging = true;
    this.errorMessage = '';
    this.successMessage = '';
    
    try {
      // 开发者后台生成serverOrderId
      const serverOrderId = await this.createRechargeOrder(this.rechargeAmount);
      
      const paymentSuccess = await this.startPayment(serverOrderId, this.rechargeAmount);
      
      if (!paymentSuccess) {
        this.errorMessage = '支付失败，充值已取消';
        this.isRecharging = false;
        return;
      }
      
      // 发起充值，成功返回充值后新余额
      const newBalance = await this.transitCardClient.rechargeTransitCard(
        this.selectedLogicalCardNumber,
        this.selectedDeviceId,
        serverOrderId
      );
      
      this.currentBalance = newBalance;
      this.successMessage = `充值成功！新余额: ${newBalance}分`;
      
      const result: RechargeResult = {
        status: 'success',
        cardNumber: this.selectedCard?.cardNumber || '',
        deviceId: this.selectedDeviceId,
        orderId: serverOrderId,
        amount: this.rechargeAmount,
        newBalance: newBalance,
        timestamp: Date.now()
      };
      
      console.info(`充值结果: ${JSON.stringify(result)}`);
      
    } catch (err) {
      const error = err as BusinessError;
      this.handleRechargeError(error);
    } finally {
      this.isRecharging = false;
    }
  }

  // 向开发者后台服务器创建充值订单并获取serverOrderId
  private async createRechargeOrder(amount: number): Promise<string> {
    const response = await fetch('https://your-server.com/api/createRechargeOrder', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        logicalCardNumber: this.selectedLogicalCardNumber,
        deviceId: this.selectedDeviceId,
        amount: amount,
        timestamp: Date.now(),
      }),
    });
    
    const data = await response.json();
    
    if (data.code === 0 && data.orderId) {
      return data.orderId;
    } else {
      throw new Error(data.message || '创建订单失败');
    }
  }

  private async startPayment(orderId: string, amount: number): Promise<boolean> {
    console.info(`开始支付: 订单ID=${orderId}, 金额=${amount}分`);
    
    await new Promise(resolve => setTimeout(resolve, 2000));
    
    return true;
  }

  private handleGetCardError(error: BusinessError): void {
    switch (error.code) {
      case 1010200001:
        this.errorMessage = '无权限访问钱包API，请联系钱包运营申请权限';
        break;
      case 1010200002:
        this.errorMessage = '钱包应用未安装，请先安装钱包应用';
        break;
      case 1010200003:
        this.errorMessage = '钱包环境未初始化，正在尝试初始化...';
        this.initWalletEnvironment();
        break;
      case 1010200010:
        this.errorMessage = '网络连接失败，请检查网络设置';
        break;
      case 1010200014:
        this.errorMessage = '请在机主用户下使用此功能';
        break;
      default:
        this.errorMessage = `获取交通卡列表失败: ${error.message}`;
    }
    console.error(`错误码: ${error.code}, 错误信息: ${error.message}`);
  }

  private handleQueryError(error: BusinessError): void {
    switch (error.code) {
      case 1010210101:
        this.errorMessage = '卡片状态不正确，请检查卡片是否正常';
        break;
      case 1010210119:
        this.errorMessage = '读取卡片数据失败，请重试';
        break;
      default:
        this.errorMessage = `查询卡片详情失败: ${error.message}`;
    }
    console.error(`错误码: ${error.code}, 错误信息: ${error.message}`);
  }

  // 充值错误处理：订单确认失败时钱包会自动发起退款
  private handleRechargeError(error: BusinessError): void {
    switch (error.code) {
      case 1010210401:
        // 指定的卡不存在，可能已被删除
        this.errorMessage = '交通卡不存在，可能已被删除';
        break;
      case 1010210402:
        // 卡状态不正确
        this.errorMessage = '卡片状态不正确，无法充值';
        break;
      case 1010210403:
        // 订单确认失败，系统自动退款
        this.errorMessage = '订单确认失败，系统已自动发起退款';
        break;
      case 1010210419:
        // 余额充值失败
        this.errorMessage = '充值失败，请稍后重试';
        break;
      case 1010200010:
        this.errorMessage = '网络连接失败，请检查网络并重试';
        break;
      default:
        this.errorMessage = `充值失败: ${error.message}`;
    }
    console.error(`错误码: ${error.code}, 错误信息: ${error.message}`);
  }

  // 初始化钱包环境，引导用户打开钱包应用同意协议并登录华为账号
  private async initWalletEnvironment(): Promise<void> {
    try {
      await this.transitCardClient.setupWalletEnvironment();
      this.errorMessage = '';
      this.loadCardList();
    } catch (err) {
      const error = err as BusinessError;
      this.errorMessage = '钱包环境初始化失败，请打开钱包应用并同意协议';
      console.error(`初始化失败: ${error.message}`);
    }
  }

  build() {
    Column() {
      Text('交通卡充值')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(14)
          .fontColor(Color.Red)
          .margin({ bottom: 10 });
      }

      if (this.successMessage) {
        Text(this.successMessage)
          .fontSize(14)
          .fontColor(Color.Green)
          .margin({ bottom: 10 });
      }

      if (this.deviceCards.length > 0) {
        Text('已开通的交通卡:')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 10 });

        ForEach(this.deviceCards, (device: walletTransitCard.CardMetadataInDevice) => {
          Column() {
            Text(`设备: ${device.displayName}`)
              .fontSize(16)
              .margin({ bottom: 5 });

            ForEach(device.cardMetadata, (card: walletTransitCard.CardMetadata) => {
              if (card.logicalCardNumber && card.balance !== undefined) {
                Row() {
                  Text(`${card.cardNumber || '交通卡'}`)
                    .fontSize(14)
                    .width('40%');
                  
                  Text(`余额: ${card.balance}分`)
                    .fontSize(14)
                    .width('30%');
                  
                  Button('选择')
                    .fontSize(12)
                    .onClick(() => {
                      this.selectCard(card, device.deviceId);
                    });
                }
                .margin({ bottom: 5 });
              }
            });
          }
          .margin({ bottom: 15 });
        });

        if (this.selectedCard) {
          Divider().margin({ top: 10, bottom: 10 });

          Text(`已选择: ${this.selectedCard.cardNumber || '交通卡'}`)
            .fontSize(16)
            .fontWeight(FontWeight.Medium);

          Text(`当前余额: ${this.currentBalance}分`)
            .fontSize(14)
            .margin({ bottom: 10 });

          Row() {
            Text('充值金额(分):')
              .fontSize(14);

            TextInput({ placeholder: '10000', text: this.rechargeAmount.toString() })
              .type(InputType.Number)
              .width('60%')
              .onChange((value: string) => {
                this.rechargeAmount = parseInt(value) || 0;
              });
          }
          .margin({ bottom: 10 });

          Button(this.isRecharging ? '充值中...' : '立即充值')
            .width('100%')
            .enabled(!this.isRecharging)
            .onClick(() => {
              this.performRecharge();
            });
        }
      } else if (!this.errorMessage) {
        Text('正在加载交通卡列表...')
          .fontSize(14)
          .fontColor(Color.Gray);
      }

      Button('刷新列表')
        .fontSize(14)
        .margin({ top: 20 })
        .onClick(() => {
          this.loadCardList();
        });
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}