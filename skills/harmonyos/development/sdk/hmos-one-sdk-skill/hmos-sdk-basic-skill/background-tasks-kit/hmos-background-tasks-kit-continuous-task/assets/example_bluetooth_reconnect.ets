/**
 * 示例：蓝牙重新保活机制
 * 功能：蓝牙断连后主动发起扫描并恢复连接，实现重新保活
 * API版本：API 9+
 */

import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { wantAgent, WantAgent } from '@kit.AbilityKit';
import { ble } from '@kit.ConnectivityKit';

@Entry
@Component
struct BluetoothReconnectExample {
  @State message: string = 'Bluetooth Reconnect Example';
  private context: Context | undefined = this.getUIContext().getHostContext();
  private isReconnecting: boolean = false;

  // 设置蓝牙重新保活机制
  setupBluetoothReconnection(): void {
    // 1. 注册长时任务暂停监听
    try {
      backgroundTaskManager.on('continuousTaskSuspend', (info: backgroundTaskManager.ContinuousTaskSuspendInfo) => {
        console.info(`ContinuousTaskSuspend id: ${info.id}`);
        console.info(`ContinuousTaskSuspend reason: ${info.reason}`);
        
        // 检查是否为蓝牙断连导致的暂停
        if (info.reason === backgroundTaskManager.ContinuousTaskSuspendReason.BLUETOOTH_DISCONNECTED) {
          console.info('Bluetooth disconnected, initiating reconnection...');
          this.isReconnecting = true;
          
          // 2. 主动发起BLE扫描
          this.startBLEScan();
        }
      });
      
      console.info('Succeeded in registering continuousTaskSuspend callback');
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to register callback. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
    
    // 3. 订阅BLE扫描结果上报事件
    try {
      ble.on('BLEDeviceFind', (data: Array<ble.ScanResult>) => {
        console.info('BLE device found');
        
        // 4. 检测设备是否重回连接范围
        for (const scanResult of data) {
          if (this.isTargetDevice(scanResult)) {
            console.info(`Target device found: ${scanResult.deviceId}`);
            
            // 5. 主动恢复蓝牙连接
            this.connectToDevice(scanResult.deviceId);
          }
        }
      });
      
      console.info('Succeeded in subscribing BLEDeviceFind event');
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to subscribe BLEDeviceFind. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  // 申请蓝牙长时任务
  async startBluetoothContinuousTask(): Promise<void> {
    if (!this.context) {
      console.error('Context is undefined');
      return;
    }

    let wantAgentInfo: wantAgent.WantAgentInfo = {
      wants: [
        {
          bundleName: 'com.example.bluetoothapp',
          abilityName: 'EntryAbility'
        }
      ],
      actionType: wantAgent.OperationType.START_ABILITY,
      requestCode: 0,
      actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    };

    try {
      const wantAgentObj: WantAgent = await wantAgent.getWantAgent(wantAgentInfo);

      try {
        // 申请蓝牙相关业务长时任务
        await backgroundTaskManager.startBackgroundRunning(
          this.context,
          backgroundTaskManager.BackgroundMode.BLUETOOTH_INTERACTION,
          wantAgentObj
        );
        
        console.info('Bluetooth continuous task started');
        
        // 设置重新保活机制
        this.setupBluetoothReconnection();
        
      } catch (error) {
        const businessError = error as BusinessError;
        console.error(`Failed to startBackgroundRunning. Code: ${businessError.code}, Message: ${businessError.message}`);
      }
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to getWantAgent. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  // 发起BLE扫描
  private startBLEScan(): void {
    console.info('Starting BLE scan...');
    
    // 实际应用中：
    // 1. 配置扫描参数（扫描模式、扫描窗口等）
    // 2. 调用ble.startScan()发起扫描
    // 3. 扫描到目标设备后停止扫描
    
    try {
      ble.startScan();
      console.info('BLE scan started');
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to start BLE scan. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  // 检测是否为目标设备
  private isTargetDevice(scanResult: ble.ScanResult): boolean {
    // 实际应用中：
    // 1. 根据设备MAC地址、设备名称或广播数据判断
    // 2. 返回是否为目标设备
    
    // 示例：假设目标设备的MAC地址已知
    const targetDeviceId = 'XX:XX:XX:XX:XX:XX';
    return scanResult.deviceId === targetDeviceId;
  }

  // 连接到目标设备
  private connectToDevice(deviceId: string): void {
    console.info(`Connecting to device: ${deviceId}`);
    
    // 实际应用中：
    // 1. 调用ble.connect()发起连接
    // 2. 系统检测到蓝牙恢复连接后重新激活暂停的长时任务
    
    try {
      ble.connect(deviceId);
      console.info('Connection initiated');
      
      // 连接成功后，停止扫描
      ble.stopScan();
      this.isReconnecting = false;
      
      console.info('BLE scan stopped, reconnection completed');
      
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to connect. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  // 取消监听
  cleanup(): void {
    try {
      // 取消暂停监听
      backgroundTaskManager.off('continuousTaskSuspend');
      
      // 取消BLE扫描结果监听
      ble.off('BLEDeviceFind');
      
      console.info('Callbacks unregistered');
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to unregister callbacks. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  build() {
    Row() {
      Column() {
        Text(this.message)
          .fontSize(50)
          .fontWeight(FontWeight.Bold)

        Button() {
          Text('申请蓝牙长时任务')
            .fontSize(25)
            .fontWeight(FontWeight.Bold)
        }
        .type(ButtonType.Capsule)
        .margin({ top: 20 })
        .backgroundColor('#0D9FFB')
        .width(250)
        .height(40)
        .onClick(() => {
          this.startBluetoothContinuousTask();
        })

        if (this.isReconnecting) {
          Text('正在重新连接...')
            .fontSize(20)
            .margin({ top: 20 })
            .fontColor('#FF5733')
        } else {
          Text('蓝牙长时任务运行中')
            .fontSize(20)
            .margin({ top: 20 })
            .fontColor('#0D9FFB')
        }
      }
      .width('100%')
    }
    .height('100%')
  }
}