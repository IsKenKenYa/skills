import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { assetDownloadManager, AssetAccelerationExtensionAbility, 
         AssetAccelerationExtensionInfo, ContentRequestType } from '@kit.GraphicsAccelerateKit';
import { fs } from '@kit.CoreFileKit';

// 资源加速ExtensionAbility，为轻量、独立的子进程，不允许唤醒主进程
export default class AssetAccelExtAbility extends AssetAccelerationExtensionAbility {
  // 安装应用、更新应用、设备闲时执行该方法，获取资源包下载任务列表，返回任务量不超过200条
  async onDownloadContentRequest(requestType: ContentRequestType, manifestUrl: string,
    assetAccelerationExtensionInfo: AssetAccelerationExtensionInfo): Promise<assetDownloadManager.AssetDownloadConfig[]> {
    try {
      // 若接口需要使用common.Context类型的上下文，可以从this.context中获取类型为common.ExtensionContext的上下文对象
      const context = this.context as common.ExtensionContext;
      console.info('AssetAccelDemo', `application file directory = ${context.filesDir}`);
      console.info('AssetAccelDemo', `onDownloadContentRequest enter, requestType: ${requestType}, manifestUrl: ${manifestUrl}`);
      
      let downloadConfigArr: Array<assetDownloadManager.AssetDownloadConfig> = [];
      
      // manifestUrl不为空，解析资源清单生成华为CDN资源下载任务列表；manifestUrl为空，生成三方CDN资源下载任务列表
      if (manifestUrl && manifestUrl.length > 0) {
        downloadConfigArr = await this.parseHuaweiCdnManifest(manifestUrl, assetAccelerationExtensionInfo);
      } else {
        downloadConfigArr = await this.generateThirdCdnTasks(assetAccelerationExtensionInfo);
      }
      
      // 返回的资源包下载任务配置信息列表最多200条
      if (downloadConfigArr.length > 200) {
        console.warn('AssetAccelDemo', `download tasks exceed 200, truncating to 200`);
        downloadConfigArr = downloadConfigArr.slice(0, 200);
      }
      
      this.validateDownloadConfigs(downloadConfigArr, assetAccelerationExtensionInfo);
      
      console.info('AssetAccelDemo', `return ${downloadConfigArr.length} download tasks`);
      return downloadConfigArr;
    } catch (error) {
      console.error('AssetAccelDemo', `onDownloadContentRequest error: ${error.message}`);
      return [];
    }
  }
  
  // 在系统后台下载任务成功时执行该方法，通知资源加速ExtensionAbility下载成功；filePath为下载文件的本地沙箱地址，位于应用程序缓存(cache)目录下
  async onBackgroundDownloadSucceeded(downloadTask: assetDownloadManager.AssetDownloadTask,
    filePath: string): Promise<void> {
    try {
      console.info('AssetAccelDemo', `onBackgroundDownloadSucceeded, taskId: ${downloadTask.taskId}, filePath: ${filePath}`);
      
      const config = downloadTask.config;
      const context = this.context as common.ExtensionContext;
      
      const targetPath = `${context.filesDir}/resources/${config.groupId}/${config.fileName}`;
      
      // 添加已下载资源包转移、解压等处理逻辑
      await this.transferFile(filePath, targetPath);
      
      if (config.fileName.endsWith('.zip') || config.fileName.endsWith('.bin')) {
        await this.decompressFile(targetPath, `${context.filesDir}/resources/${config.groupId}`);
      }
      
      console.info('AssetAccelDemo', `resource ${config.identifier} processed successfully`);
    } catch (error) {
      console.error('AssetAccelDemo', `process downloaded file failed: ${error.message}`);
    }
  }
  
  // 在系统后台下载任务失败时执行该方法，通知资源加速ExtensionAbility下载失败，根据失败原因DownloadFault自行实现处理逻辑
  async onBackgroundDownloadFailed(downloadTask: assetDownloadManager.AssetDownloadTask,
    fault: assetDownloadManager.DownloadFault): Promise<void> {
    console.error('AssetAccelDemo', `onBackgroundDownloadFailed, url: ${downloadTask.config.url}, fault: ${fault}`);
    
    // 下载失败原因枚举DownloadFault：0资源包已存在；1文件操作失败；2内存空间不足；3链接丢失或断开；4下载超时；5HTTP协议错误；6DNS域名解析错误；7SSL/TLS证书错误；8重定向错误；9未知错误
    const faultMessages: Record<number, string> = {
      0: 'File already exists',
      1: 'File operation error',
      2: 'Insufficient storage space',
      3: 'Network disconnected',
      4: 'Download timeout',
      5: 'HTTP protocol error',
      6: 'DNS resolution failed',
      7: 'SSL certificate error',
      8: 'Redirect error',
      9: 'Unknown error'
    };
    
    const faultMessage = faultMessages[fault] || 'Unknown fault';
    console.error('AssetAccelDemo', `download fault: ${faultMessage} (${fault})`);
    
    await this.handleDownloadFault(downloadTask.config.identifier, fault);
  }
  
  // 资源加速ExtensionAbility生命周期即将结束、调度异常退出后执行该方法，通知关闭资源包后台下载功能；建议执行资源清理，请避免耗时操作
  async onExtensionWillTerminate(error?: BusinessError<void>): Promise<void> {
    if (error) {
      console.error('AssetAccelDemo', `onExtensionWillTerminate, error: ${error.code}, message: ${error.message}`);
      
      // 错误码：401参数错误；1016600005方法执行超时；1016600006生命周期方法出现异常；1016600094服务异常
      if (error.code === 1016600005) {
        console.error('AssetAccelDemo', 'ExtensionAbility method execution timeout');
      } else if (error.code === 1016600006) {
        console.error('AssetAccelDemo', 'ExtensionAbility lifecycle method exception');
      } else if (error.code === 1016600094) {
        console.error('AssetAccelDemo', 'Service error');
      } else if (error.code === 401) {
        console.error('AssetAccelDemo', 'Parameter error');
      }
      return;
    }
    
    console.info('AssetAccelDemo', 'ExtensionAbility will terminate normally');
  }
  
  // manifestUrl不为空时解析其指向的资源清单文件，生成托管在华为CDN的资源下载任务列表
  private async parseHuaweiCdnManifest(manifestUrl: string, 
    info: AssetAccelerationExtensionInfo): Promise<assetDownloadManager.AssetDownloadConfig[]> {
    console.info('AssetAccelDemo', `parse Huawei CDN manifest from: ${manifestUrl}`);
    
    let downloadConfigs: Array<assetDownloadManager.AssetDownloadConfig> = [];
    
    try {
      const manifestData = await this.fetchManifestData(manifestUrl);
      
      if (manifestData && manifestData.resources) {
        for (const resource of manifestData.resources) {
          // AssetDownloadConfig：identifier任务ID唯一标识最大64字节；url以http/https开头最大512字节且域名需在白名单；isEssential必需资源优先级更高；groupId组ID版本信息最大32字节；fileName文件名最大128字节；userData自定义扩展最大1024字节
          const config: assetDownloadManager.AssetDownloadConfig = {
            identifier: resource.id || `resource_${Date.now()}`,
            url: resource.url,
            isEssential: resource.isEssential || false,
            groupId: resource.version || 'default',
            fileName: resource.fileName || this.extractFileName(resource.url),
            userData: resource.metadata || ''
          };
          downloadConfigs.push(config);
        }
      }
    } catch (error) {
      console.error('AssetAccelDemo', `parse manifest failed: ${error.message}`);
    }
    
    return downloadConfigs;
  }
  
  // manifestUrl为空时生成托管在三方CDN的资源下载任务列表
  private async generateThirdCdnTasks(info: AssetAccelerationExtensionInfo): 
    Promise<assetDownloadManager.AssetDownloadConfig[]> {
    console.info('AssetAccelDemo', 'generate third CDN download tasks');
    
    let downloadConfigs: Array<assetDownloadManager.AssetDownloadConfig> = [];
    
    const context = this.context as common.ExtensionContext;
    const configFile = `${context.filesDir}/download_config.json`;
    
    try {
      if (fs.accessSync(configFile)) {
        const configData = fs.readTextSync(configFile);
        const configObj = JSON.parse(configData);
        
        if (configObj.downloadTasks && Array.isArray(configObj.downloadTasks)) {
          for (const task of configObj.downloadTasks) {
            const config: assetDownloadManager.AssetDownloadConfig = {
              identifier: task.identifier,
              url: task.url,
              isEssential: task.isEssential || false,
              groupId: task.groupId || 'default',
              fileName: task.fileName || this.extractFileName(task.url),
              userData: task.userData || ''
            };
            downloadConfigs.push(config);
          }
        }
      }
    } catch (error) {
      console.error('AssetAccelDemo', `read config file failed: ${error.message}`);
    }
    
    return downloadConfigs;
  }
  
  // 校验下载任务配置：identifier最大64字节；url以http/https开头最大512字节；groupId最大32字节；fileName最大128字节；userData最大1024字节；domainList为域名白名单，域名不在其中的下载任务将直接失败
  private validateDownloadConfigs(configs: assetDownloadManager.AssetDownloadConfig[], 
    info: AssetAccelerationExtensionInfo): void {
    for (const config of configs) {
      if (config.identifier.length > 64) {
        console.warn('AssetAccelDemo', `identifier ${config.identifier} exceeds 64 bytes`);
      }
      
      if (config.url.length > 512) {
        console.warn('AssetAccelDemo', `url exceeds 512 bytes`);
      }
      
      if (!config.url.startsWith('http://') && !config.url.startsWith('https://')) {
        console.error('AssetAccelDemo', `invalid url format: ${config.url}`);
      }
      
      const domain = this.extractDomain(config.url);
      if (!info.domainList.includes(domain)) {
        console.warn('AssetAccelDemo', `domain ${domain} not in whitelist`);
      }
      
      if (config.groupId && config.groupId.length > 32) {
        console.warn('AssetAccelDemo', `groupId exceeds 32 bytes`);
      }
      
      if (config.fileName && config.fileName.length > 128) {
        console.warn('AssetAccelDemo', `fileName exceeds 128 bytes`);
      }
      
      if (config.userData && config.userData.length > 1024) {
        console.warn('AssetAccelDemo', `userData exceeds 1024 bytes`);
      }
    }
  }
  
  private async fetchManifestData(url: string): Promise<any> {
    return {
      resources: [
        {
          id: 'pack_001',
          url: 'https://cdn.example.com/game/pack001.bin',
          isEssential: true,
          version: '1.0.0',
          fileName: 'pack001.bin',
          metadata: 'essential resource pack'
        }
      ]
    };
  }
  
  private async transferFile(sourcePath: string, targetPath: string): Promise<void> {
    console.info('AssetAccelDemo', `transfer file from ${sourcePath} to ${targetPath}`);
    
    try {
      const sourceFile = fs.openSync(sourcePath, fs.OpenMode.READ_ONLY);
      const targetFile = fs.openSync(targetPath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
      
      const stat = fs.statSync(sourcePath);
      const bufferSize = 4096;
      let offset = 0;
      
      while (offset < stat.size) {
        const buffer = new ArrayBuffer(bufferSize);
        const readSize = fs.readSync(sourceFile.fd, buffer, { offset: offset });
        
        if (readSize > 0) {
          fs.writeSync(targetFile.fd, buffer, { offset: 0, length: readSize });
          offset += readSize;
        } else {
          break;
        }
      }
      
      fs.closeSync(sourceFile);
      fs.closeSync(targetFile);
      
      console.info('AssetAccelDemo', `file transfer completed`);
    } catch (error) {
      console.error('AssetAccelDemo', `transfer file failed: ${error.message}`);
      throw error;
    }
  }
  
  private async decompressFile(filePath: string, targetDir: string): Promise<void> {
    console.info('AssetAccelDemo', `decompress file: ${filePath} to ${targetDir}`);
    
  }
  
  private async handleDownloadFault(identifier: string, fault: assetDownloadManager.DownloadFault): Promise<void> {
    console.info('AssetAccelDemo', `handle download fault for ${identifier}, fault: ${fault}`);
    
  }
  
  private extractFileName(url: string): string {
    const parts = url.split('/');
    return parts[parts.length - 1] || 'unknown';
  }
  
  private extractDomain(url: string): string {
    try {
      const urlObj = new URL(url);
      return urlObj.hostname;
    } catch (error) {
      console.error('AssetAccelDemo', `extract domain failed: ${error.message}`);
      return '';
    }
  }
}