/**
 * DriverExtAbility完整实现示例
 * 功能：实现无UI界面的基础驱动，支持IPC通信
 * 适用场景：鼠标、键盘等简单设备驱动
 */

import { DriverExtensionAbility } from '@kit.DriverDevelopmentKit';
import { Want } from '@kit.AbilityKit';
import { rpc } from '@kit.IPCKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 常量定义
const REQUEST_CODE = 99; // 与客户端约定的请求码
const LOG_TAG = 'DriverExtAbility';
const LOG_DOMAIN = 0xFF00;

/**
 * Stub类：处理IPC通信请求
 * 继承rpc.RemoteObject，实现onRemoteMessageRequest方法
 */
class DriverStub extends rpc.RemoteObject {
  constructor(descriptor: string) {
    super(descriptor);
    hilog.info(LOG_DOMAIN, LOG_TAG, `DriverStub created with descriptor: ${descriptor}`);
  }

  /**
   * 处理客户端的IPC请求
   * @param code 请求码，用于区分不同的请求类型
   * @param data 客户端发送的数据
   * @param reply 返回给客户端的响应数据
   * @param option 请求选项
   * @returns 是否成功处理请求
   */
  onRemoteMessageRequest(code: number, data: rpc.MessageSequence, reply: rpc.MessageSequence,
    option: rpc.MessageOption): boolean {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, `Received IPC request, code: ${code}`);

      // 校验请求码
      if (code === REQUEST_CODE) {
        // 读取客户端发送的字符串数据
        let requestData: string = '';
        try {
          requestData = data.readString();
          hilog.info(LOG_DOMAIN, LOG_TAG, `Received data from client: ${requestData}`);
        } catch (error) {
          let e: BusinessError = error as BusinessError;
          hilog.error(LOG_DOMAIN, LOG_TAG, `Failed to read data: ${e.code}, ${e.message}`);
          return false;
        }

        // 处理数据（示例：添加"World"后缀）
        let responseData = `${requestData} World`;
        hilog.info(LOG_DOMAIN, LOG_TAG, `Processed data: ${responseData}`);

        // 将处理结果写入reply
        try {
          reply.writeString(responseData);
          hilog.info(LOG_DOMAIN, LOG_TAG, 'Successfully wrote response to reply');
          return true;
        } catch (error) {
          let e: BusinessError = error as BusinessError;
          hilog.error(LOG_DOMAIN, LOG_TAG, `Failed to write response: ${e.code}, ${e.message}`);
          return false;
        }
      } else {
        // 无效的请求码
        hilog.warn(LOG_DOMAIN, LOG_TAG, `Invalid request code: ${code}, expected: ${REQUEST_CODE}`);
        return false;
      }
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `IPC communication error: ${e.code}, ${e.message}`);
      return false;
    }
  }
}

/**
 * DriverExtensionAbility实现
 * 提供驱动的生命周期管理
 */
export default class DriverExtAbility extends DriverExtensionAbility {
  private stubInstance: DriverStub | null = null;

  /**
   * 驱动初始化回调
   * 在驱动创建时调用，用于执行初始化业务逻辑
   * @param want 包含驱动信息的Want对象
   */
  onInit(want: Want): void {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, '=== Driver Extension Ability Initializing ===');
      hilog.info(LOG_DOMAIN, LOG_TAG, `Ability name: ${want.abilityName}`);
      hilog.info(LOG_DOMAIN, LOG_TAG, `Bundle name: ${want.bundleName}`);

      // 初始化资源
      this.stubInstance = null;
      
      // 执行其他初始化操作（如加载配置、准备资源等）
      hilog.info(LOG_DOMAIN, LOG_TAG, 'Driver initialization completed successfully');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `onInit failed: ${e.code}, ${e.message}`);
      this.handleError('onInit', error);
    }
  }

  /**
   * 驱动释放回调
   * 在驱动销毁时调用，用于执行资源清理操作
   */
  onRelease(): void {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, '=== Driver Extension Ability Releasing ===');

      // 清理资源
      if (this.stubInstance) {
        hilog.info(LOG_DOMAIN, LOG_TAG, 'Releasing stub instance');
        this.stubInstance = null;
      }

      // 执行其他清理操作（如关闭连接、释放内存等）
      hilog.info(LOG_DOMAIN, LOG_TAG, 'Driver release completed successfully');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `onRelease failed: ${e.code}, ${e.message}`);
      this.handleError('onRelease', error);
    }
  }

  /**
   * 驱动连接回调
   * 在客户端绑定时调用，返回用于IPC通信的RemoteObject
   * @param want 包含客户端信息的Want对象
   * @returns 用于IPC通信的RemoteObject对象
   */
  onConnect(want: Want): rpc.RemoteObject {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, '=== Client Connecting to Driver ===');
      hilog.info(LOG_DOMAIN, LOG_TAG, `Client ability: ${want.abilityName}`);

      // 创建或返回Stub实例
      if (!this.stubInstance) {
        this.stubInstance = new DriverStub('DriverExtensionStub');
        hilog.info(LOG_DOMAIN, LOG_TAG, 'Created new stub instance');
      } else {
        hilog.info(LOG_DOMAIN, LOG_TAG, 'Using existing stub instance');
      }

      hilog.info(LOG_DOMAIN, LOG_TAG, 'Driver connection established successfully');
      return this.stubInstance;
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `onConnect failed: ${e.code}, ${e.message}`);
      this.handleError('onConnect', error);
      
      // 即使出错也必须返回有效的RemoteObject
      return new DriverStub('ErrorStub');
    }
  }

  /**
   * 驱动断开连接回调
   * 在客户端断开绑定时调用，用于执行断开后的清理操作
   * @param want 包含客户端信息的Want对象
   */
  onDisconnect(want: Want): void {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, '=== Client Disconnecting from Driver ===');
      hilog.info(LOG_DOMAIN, LOG_TAG, `Client ability: ${want.abilityName}`);

      // 执行断开连接后的清理操作
      // 注意：不要在这里释放stubInstance，因为可能有其他客户端正在使用
      
      hilog.info(LOG_DOMAIN, LOG_TAG, 'Driver disconnection handled successfully');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `onDisconnect failed: ${e.code}, ${e.message}`);
      this.handleError('onDisconnect', error);
    }
  }

  /**
   * 转储客户端信息回调
   * 用于调试和诊断，建议不要转储敏感信息
   * @param params 命令形式的参数
   * @returns 包含诊断信息的字符串数组
   */
  onDump(params: Array<string>): Array<string> {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, '=== Dumping Driver Information ===');
      hilog.info(LOG_DOMAIN, LOG_TAG, `Dump params: ${JSON.stringify(params)}`);

      // 返回诊断信息
      let dumpInfo: Array<string> = [
        'Driver Extension Ability Status:',
        '  - State: Active',
        '  - Stub Instance: ' + (this.stubInstance ? 'Created' : 'Not Created'),
        '  - Request Code: ' + REQUEST_CODE,
        '  - Log Domain: ' + LOG_DOMAIN,
        '  - Log Tag: ' + LOG_TAG,
        'Configuration:',
        '  - Bus Type: USB',
        '  - Vendor ID: 0x12D1',
        '  - Product ID: 0x10A2',
        'Statistics:',
        '  - Total Connections: 0',
        '  - Active Connections: 0',
        '  - IPC Requests: 0'
      ];

      hilog.info(LOG_DOMAIN, LOG_TAG, 'Dump completed successfully');
      return dumpInfo;
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `onDump failed: ${e.code}, ${e.message}`);
      return ['Error occurred during dump operation'];
    }
  }

  /**
   * 统一错误处理方法
   * @param methodName 发生错误的方法名
   * @param error 错误对象
   */
  private handleError(methodName: string, error: Error): void {
    hilog.error(LOG_DOMAIN, LOG_TAG, `Error in ${methodName}: ${error.message}`);
    
    // 根据错误类型提供具体的解决建议
    if (error.message.includes('permission')) {
      hilog.error(LOG_DOMAIN, LOG_TAG, 'Permission error detected. Please check module.json5 configuration.');
    } else if (error.message.includes('IPC') || error.message.includes('rpc')) {
      hilog.error(LOG_DOMAIN, LOG_TAG, 'IPC communication error. Check RemoteObject and MessageSequence usage.');
    } else if (error.message.includes('null') || error.message.includes('undefined')) {
      hilog.error(LOG_DOMAIN, LOG_TAG, 'Null reference error. Verify object initialization.');
    }
  }
}