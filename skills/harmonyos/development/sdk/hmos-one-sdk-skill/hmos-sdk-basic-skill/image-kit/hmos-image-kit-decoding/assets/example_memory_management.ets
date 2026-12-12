import { image } from '@kit.ImageKit';
import { common } from '@kit.AbilityKit';
import { AbilityConstant } from '@kit.AbilityKit';

class PixelMapManager {
  private pixelMaps: Map<string, image.PixelMap> = new Map();
  
  async addPixelMap(key: string, pixelmap: image.PixelMap): Promise<void> {
    if (this.pixelMaps.has(key)) {
      await this.releasePixelMap(key);
    }
    this.pixelMaps.set(key, pixelmap);
  }
  
  getPixelMap(key: string): image.PixelMap | undefined {
    return this.pixelMaps.get(key);
  }
  
  async releasePixelMap(key: string): Promise<void> {
    const pixelmap = this.pixelMaps.get(key);
    if (pixelmap !== undefined) {
      try {
        await pixelmap.release();
        console.info('PixelMap ' + key + ' released successfully');
      } catch (err) {
        console.error('Failed to release PixelMap ' + key + ': ' + err);
      }
      this.pixelMaps.delete(key);
    }
  }
  
  async releaseAll(): Promise<void> {
    for (const [key, pixelmap] of this.pixelMaps) {
      try {
        await pixelmap.release();
        console.info('PixelMap ' + key + ' released successfully');
      } catch (err) {
        console.error('Failed to release PixelMap ' + key + ': ' + err);
      }
    }
    this.pixelMaps.clear();
  }
  
  // 内存资源紧张时推荐释放除当前页面外其他不可见页面的PixelMap
  async releaseNonCritical(): Promise<void> {
    const criticalKeys = ['main_image', 'thumbnail'];
    
    for (const [key, pixelmap] of this.pixelMaps) {
      if (!criticalKeys.includes(key)) {
        try {
          await pixelmap.release();
          console.info('Non-critical PixelMap ' + key + ' released');
        } catch (err) {
          console.error('Failed to release PixelMap ' + key + ': ' + err);
        }
        this.pixelMaps.delete(key);
      }
    }
  }
  
  getMemoryInfo(): string {
    let totalMemory = 0;
    for (const pixelmap of this.pixelMaps.values()) {
      pixelmap.getImageInfo().then((info) => {
        // 像素内存大小 = stride(图片像素存储宽度) * height(图片像素高度)
        totalMemory += info.stride * info.size.height;
      });
    }
    return 'Total memory: ' + (totalMemory / 1024 / 1024).toFixed(2) + ' MB';
  }
}

// 应用可使用onMemoryLevel监听系统内存变化情况，低内存时主动释放非关键PixelMap
function OnMemoryLevelCallback(manager: PixelMapManager, level: AbilityConstant.MemoryLevel): void {
  switch (level) {
    case AbilityConstant.MemoryLevel.MEMORY_LEVEL_MODERATE:
      console.warn('System memory is moderate');
      manager.releaseNonCritical();
      break;
    case AbilityConstant.MemoryLevel.MEMORY_LEVEL_LOW:
      console.error('System memory is low');
      manager.releaseAll();
      break;
    case AbilityConstant.MemoryLevel.MEMORY_LEVEL_CRITICAL:
      console.error('System memory is critical');
      manager.releaseAll();
      break;
  }
}

export { PixelMapManager, OnMemoryLevelCallback };