import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { UIAbility } from '@kit.AbilityKit';

class KiaEventMonitor {
  private guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  private isMonitoring: boolean = false;
  
  private onKiaCopyCallback = (eventData: string) => {
    console.info(`[KIA Copy Event] ${eventData}`);
    this.handleKiaEvent('COPY', eventData);
  };
  
  private onKiaRenameCallback = (eventData: string) => {
    console.info(`[KIA Rename Event] ${eventData}`);
    this.handleKiaEvent('RENAME', eventData);
  };
  
  private onKiaCompressCallback = (eventData: string) => {
    console.info(`[KIA Compress Event] ${eventData}`);
    this.handleKiaEvent('COMPRESS', eventData);
  };
  
  private handleKiaEvent(type: string, eventData: string) {
    try {
      const eventInfo = JSON.parse(eventData);
      this.logAudit(type, eventInfo);
      this.checkSecurityPolicy(type, eventInfo);
    } catch (error) {
      console.error(`Failed to handle KIA event. Error: ${error}`);
    }
  }
  
  private logAudit(type: string, eventInfo: any) {
    console.info(`[Audit] Type: ${type}, Info: ${JSON.stringify(eventInfo)}`);
  }
  
  private checkSecurityPolicy(type: string, eventInfo: any) {
    console.info(`[Security Check] Checking policy for ${type} event`);
  }
  
  startMonitoring(): boolean {
    if (this.isMonitoring) {
      console.warn('KIA event monitoring is already running.');
      return true;
    }
    
    try {
      // 订阅KIA文件拷贝/重命名/压缩变种事件，实时监控关键文件流转
      this.guard.on('kiaCopy', this.onKiaCopyCallback);
      this.guard.on('kiaRename', this.onKiaRenameCallback);
      this.guard.on('kiaCompress', this.onKiaCompressCallback);
      
      this.isMonitoring = true;
      console.info('KIA event monitoring started successfully.');
      return true;
    } catch (error) {
      const e = error as BusinessError;
      console.error(`Failed to start KIA event monitoring. Code: ${e.code}, message: ${e.message}.`);
      return false;
    }
  }
  
  stopMonitoring(): boolean {
    if (!this.isMonitoring) {
      console.warn('KIA event monitoring is not running.');
      return true;
    }
    
    try {
      // 取消订阅KIA事件，需传递与注册时相同的回调函数引用
      this.guard.off('kiaCopy', this.onKiaCopyCallback);
      this.guard.off('kiaRename', this.onKiaRenameCallback);
      this.guard.off('kiaCompress', this.onKiaCompressCallback);
      
      this.isMonitoring = false;
      console.info('KIA event monitoring stopped successfully.');
      return true;
    } catch (error) {
      const e = error as BusinessError;
      console.error(`Failed to stop KIA event monitoring. Code: ${e.code}, message: ${e.message}.`);
      return false;
    }
  }
  
  getMonitoringStatus(): boolean {
    return this.isMonitoring;
  }
}

export default class MainAbility extends UIAbility {
  private kiaMonitor: KiaEventMonitor = new KiaEventMonitor();
  
  onCreate() {
    console.info('MainAbility onCreate');
    if (this.kiaMonitor.startMonitoring()) {
      console.info('KIA event monitoring initialized successfully.');
    } else {
      console.error('Failed to initialize KIA event monitoring.');
    }
  }
  
  onDestroy() {
    console.info('MainAbility onDestroy');
    if (this.kiaMonitor.stopMonitoring()) {
      console.info('KIA event monitoring stopped successfully.');
    } else {
      console.error('Failed to stop KIA event monitoring.');
    }
  }
  
  onForeground() {
    console.info('MainAbility onForeground');
  }
  
  onBackground() {
    console.info('MainAbility onBackground');
  }
}

export { KiaEventMonitor };