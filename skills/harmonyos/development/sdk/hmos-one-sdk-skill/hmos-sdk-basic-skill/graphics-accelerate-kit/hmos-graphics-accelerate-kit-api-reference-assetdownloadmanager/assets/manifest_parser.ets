import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { assetDownloadManager, AssetAccelerationExtensionAbility, 
         AssetAccelerationExtensionInfo, ContentRequestType } from '@kit.GraphicsAccelerateKit';
import { http } from '@kit.NetworkKit';

// 解析manifestUrl指向的资源清单文件，生成资源包下载任务配置
export class ManifestParser {
  // 解析manifestUrl，获取资源清单数据
  async parseManifestUrl(manifestUrl: string): Promise<any> {
    try {
      const httpRequest = http.createHttp();
      
      const response = await httpRequest.request(manifestUrl, {
        method: http.RequestMethod.GET,
        header: {
          'Content-Type': 'application/json'
        },
        connectTimeout: 60000,
        readTimeout: 60000
      });
      
      if (response.responseCode === 200) {
        const manifestData = JSON.parse(response.result as string);
        return this.validateManifest(manifestData);
      } else {
        throw new Error(`HTTP request failed with code: ${response.responseCode}`);
      }
    } catch (error) {
      console.error('ManifestParser', `parse manifest failed: ${error.message}`);
      throw error;
    }
  }
  
  private validateManifest(manifestData: any): any {
    if (!manifestData) {
      throw new Error('manifest data is null');
    }
    
    if (!manifestData.resources || !Array.isArray(manifestData.resources)) {
      console.warn('ManifestParser', 'resources field is missing or invalid');
      manifestData.resources = [];
    }
    
    for (const resource of manifestData.resources) {
      if (!resource.url) {
        console.warn('ManifestParser', `resource ${resource.id} missing url field`);
        continue;
      }
      
      if (!resource.url.startsWith('http://') && !resource.url.startsWith('https://')) {
        console.warn('ManifestParser', `invalid url format: ${resource.url}`);
      }
      
      if (!resource.id) {
        resource.id = `resource_${Date.now()}_${Math.random()}`;
      }
      
      if (!resource.isEssential) {
        resource.isEssential = false;
      }
      
      if (!resource.version) {
        resource.version = 'default';
      }
      
      if (!resource.fileName) {
        resource.fileName = this.extractFileName(resource.url);
      }
    }
    
    return manifestData;
  }
  
  // 将清单数据转换为下载任务配置列表，最多200条
  convertToDownloadConfigs(manifestData: any, maxTasks: number = 200): 
    assetDownloadManager.AssetDownloadConfig[] {
    const configs: assetDownloadManager.AssetDownloadConfig[] = [];
    
    if (!manifestData.resources) {
      return configs;
    }
    
    const resources = manifestData.resources.slice(0, maxTasks);
    
    for (const resource of resources) {
      const config: assetDownloadManager.AssetDownloadConfig = {
        identifier: resource.id,
        url: resource.url,
        isEssential: resource.isEssential,
        groupId: resource.version,
        fileName: resource.fileName,
        userData: resource.metadata || JSON.stringify({
          size: resource.size,
          checksum: resource.checksum,
          description: resource.description
        })
      };
      configs.push(config);
    }
    
    return configs;
  }
  
  private extractFileName(url: string): string {
    try {
      const urlObj = new URL(url);
      const pathParts = urlObj.pathname.split('/');
      return pathParts[pathParts.length - 1] || 'unknown';
    } catch (error) {
      const parts = url.split('/');
      return parts[parts.length - 1] || 'unknown';
    }
  }
}

export class DownloadConfigGenerator {
  generateFromLocalConfig(configPath: string, maxTasks: number = 200): 
    assetDownloadManager.AssetDownloadConfig[] {
    const configs: assetDownloadManager.AssetDownloadConfig[] = [];
    
    try {
      const configData = this.readLocalConfig(configPath);
      
      if (configData && configData.downloadTasks) {
        const tasks = configData.downloadTasks.slice(0, maxTasks);
        
        for (const task of tasks) {
          const config: assetDownloadManager.AssetDownloadConfig = {
            identifier: task.identifier || `task_${Date.now()}`,
            url: task.url,
            isEssential: task.isEssential || false,
            groupId: task.groupId || 'default',
            fileName: task.fileName || this.extractFileName(task.url),
            userData: task.userData || ''
          };
          configs.push(config);
        }
      }
    } catch (error) {
      console.error('DownloadConfigGenerator', `generate from local config failed: ${error.message}`);
    }
    
    return configs;
  }
  
  private readLocalConfig(configPath: string): any {
    try {
      const file = fs.openSync(configPath, fs.OpenMode.READ_ONLY);
      const stat = fs.statSync(configPath);
      const buffer = new ArrayBuffer(stat.size);
      fs.readSync(file.fd, buffer);
      fs.closeSync(file);
      
      const configString = String.fromCharCode(...new Uint8Array(buffer));
      return JSON.parse(configString);
    } catch (error) {
      console.error('DownloadConfigGenerator', `read local config failed: ${error.message}`);
      return null;
    }
  }
  
  private extractFileName(url: string): string {
    const parts = url.split('/');
    return parts[parts.length - 1] || 'unknown';
  }
}