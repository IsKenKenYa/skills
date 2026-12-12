/**
 * 自定义振动文件示例
 * 功能：演示如何通过JSON配置文件触发自定义振动效果
 * 适用场景：游戏交互、复杂振动波形
 */

import { vibrator } from '@kit.SensorServiceKit';
import { resourceManager } from '@kit.LocalizationKit';
import { BusinessError } from '@kit.BasicServicesKit';

const fileName: string = 'vibrator.json';

@Entry
@Component
struct VibratorFileExample {
  uiContext = this.getUIContext();
  
  build() {
    Column({ space: 20 }) {
      Text('自定义振动文件示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
      
      Button('启动自定义振动')
        .width('80%')
        .onClick(() => {
          this.startFileVibration();
        })
      
      Button('停止振动')
        .width('80%')
        .onClick(() => {
          this.stopAllVibration();
        })
    }
    .width('100%')
    .padding(20)
  }
  
  /**
   * 启动自定义振动文件振动
   */
  startFileVibration(): void {
    try {
      // 获取文件资源描述符
      let rawFd: resourceManager.RawFileDescriptor | undefined = 
        this.uiContext.getHostContext()?.resourceManager.getRawFdSync(fileName);
      
      if (rawFd != undefined) {
        console.info(`成功获取振动配置文件: ${fileName}`);
        
        try {
          vibrator.startVibration({
            type: "file",
            hapticFd: { 
              fd: rawFd.fd, 
              offset: rawFd.offset, 
              length: rawFd.length 
            }
          }, {
            id: 0,
            usage: 'alarm'
          }, (error: BusinessError) => {
            if (error) {
              console.error(`启动振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
              return;
            }
            console.info('自定义振动启动成功');
          });
        } catch (error) {
          let e: BusinessError = error as BusinessError;
          console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
        } finally {
          // 注意：不要立即关闭文件，振动需要使用文件描述符
          // 在振动结束后再关闭文件
        }
      } else {
        console.error(`无法获取振动配置文件: ${fileName}`);
      }
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
  
  /**
   * 停止所有振动并关闭文件
   */
  stopAllVibration(): void {
    try {
      // 停止所有模式的振动（包括自定义振动）
      vibrator.stopVibration((error: BusinessError) => {
        if (error) {
          console.error(`停止振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
          return;
        }
        console.info('所有振动已停止');
        
        // 关闭文件资源
        try {
          this.uiContext.getHostContext()?.resourceManager.closeRawFdSync(fileName);
          console.info('振动配置文件已关闭');
        } catch (error) {
          let e: BusinessError = error as BusinessError;
          console.error(`关闭文件失败。错误码: ${e.code}, 错误信息: ${e.message}`);
        }
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
}