// 导入模块：inputDevice 提供输入设备管理能力
import { inputDevice } from '@kit.InputKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0x0000;
const TAG = 'VirtualKeyboardDetection';

@Entry
@Component
struct VirtualKeyboardDetection {
  @State isPhysicalKeyboardExist: boolean = false;
  @State message: string = "点击开始检测物理键盘";
  @State deviceIdList: Array<number> = [];
  keyboards: Map<number, inputDevice.KeyboardType> = new Map();
  private deviceListener?: (data: inputDevice.DeviceListener) => void;

  aboutToAppear(): void {
    this.initDeviceListener();
  }

  aboutToDisappear(): void {
    this.cleanup();
  }

  private initDeviceListener(): void {
    this.deviceListener = (data: inputDevice.DeviceListener) => {
      hilog.info(DOMAIN, TAG, 
        `Device event: type=${data.type}, deviceId=${data.deviceId}`);
      
      if (data.type === 'add') {
        this.handleDeviceAdded(data.deviceId);
      } else if (data.type === 'remove') {
        this.handleDeviceRemoved(data.deviceId);
      }
    };
  }

  private async handleDeviceAdded(deviceId: number): Promise<void> {
    try {
      // 获取输入设备的键盘类型，判断是否为物理键盘
      const keyboardType = await inputDevice.getKeyboardType(deviceId);
      hilog.info(DOMAIN, TAG, `Device ${deviceId} keyboard type: ${keyboardType}`);

      // ALPHABETIC_KEYBOARD（值=2）表示全键盘，即物理键盘
      if (keyboardType === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
        this.isPhysicalKeyboardExist = true;
        this.keyboards.set(deviceId, keyboardType);
        this.message = "检测到物理键盘插入";
        hilog.info(DOMAIN, TAG, 'Physical keyboard inserted');
      }
    } catch (error) {
      hilog.error(DOMAIN, TAG, 
        `Failed to handle device added: ${JSON.stringify(error)}`);
    }
  }

  private handleDeviceRemoved(deviceId: number): void {
    const keyboardType = this.keyboards.get(deviceId);
    
    if (keyboardType === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
      this.isPhysicalKeyboardExist = false;
      this.keyboards.delete(deviceId);
      this.message = "物理键盘已拔出";
      hilog.info(DOMAIN, TAG, 'Physical keyboard removed');
    }
  }

  private async startDetection(): Promise<void> {
    try {
      // 获取输入设备列表；监听热插拔前建议先查询当前设备列表以获取初始状态
      const deviceIds = await inputDevice.getDeviceList();
      hilog.info(DOMAIN, TAG, `Device list: ${JSON.stringify(deviceIds)}`);
      this.deviceIdList = deviceIds;

      for (const deviceId of deviceIds) {
        // 遍历所有连接的设备，判断是否有物理键盘
        const keyboardType = await inputDevice.getKeyboardType(deviceId);
        if (keyboardType === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
          this.isPhysicalKeyboardExist = true;
          this.keyboards.set(deviceId, keyboardType);
          hilog.info(DOMAIN, TAG, 
            `Physical keyboard found, deviceId: ${deviceId}`);
        }
      }
      
      if (this.deviceListener) {
        // 监听输入设备的热插拔事件
        inputDevice.on("change", this.deviceListener);
      }
      
      this.message = this.isPhysicalKeyboardExist 
        ? "物理键盘已连接，无需显示虚拟键盘" 
        : "无物理键盘，可显示虚拟键盘";
      
      hilog.info(DOMAIN, TAG, 'Detection started successfully');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `Failed to start detection: code=${err.code}, message=${err.message}`);
      this.message = `检测失败: ${err.message}`;
    }
  }

  private cleanup(): void {
    try {
      // 取消监听输入设备的热插拔事件
      inputDevice.off("change");
      hilog.info(DOMAIN, TAG, 'Device listeners unregistered');
    } catch (error) {
      hilog.error(DOMAIN, TAG, 
        `Failed to cleanup: ${JSON.stringify(error)}`);
    }
  }

  build() {
    RelativeContainer() {
      Column({ space: 20 }) {
        Text(this.message)
          .fontSize(16)
          .textAlign(TextAlign.Center)
          .padding(20)
        
        Text(`物理键盘状态: ${this.isPhysicalKeyboardExist ? '已连接' : '未连接'}`)
          .fontSize(14)
          .fontColor(this.isPhysicalKeyboardExist ? '#00AA00' : '#AA0000')
        
        Text(`设备数量: ${this.deviceIdList.length}`)
          .fontSize(14)
        
        Button('开始检测')
          .width('60%')
          .onClick(() => this.startDetection())
        
        Button('停止监听')
          .width('60%')
          .onClick(() => this.cleanup())
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
  }
}