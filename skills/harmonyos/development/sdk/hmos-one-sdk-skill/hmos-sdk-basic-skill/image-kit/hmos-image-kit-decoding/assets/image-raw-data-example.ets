// 导入相关模块
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { resourceManager } from '@kit.LocalizationKit';

export class ImageRawDataHelper {
  private context: common.Context;
  
  constructor(context: common.Context) {
    this.context = context;
  }
  
  async getImageRawDataByPath(fileName: string): Promise<image.ImageRawData | undefined> {
    try {
      const filePath = this.getFilePath(fileName);
      const imageSource = image.createImageSource(filePath);
      return await this.createImageRawData(imageSource);
    } catch (error) {
      console.error(`Failed to get RAW data by path: ${error}`);
      return undefined;
    }
  }
  
  async getImageRawDataByFd(fileName: string): Promise<image.ImageRawData | undefined> {
    try {
      const fd = this.getFileFd(fileName);
      if (fd === undefined) {
        console.error('Failed to get file descriptor.');
        return undefined;
      }
      const imageSource = image.createImageSource(fd);
      return await this.createImageRawData(imageSource);
    } catch (error) {
      console.error(`Failed to get RAW data by fd: ${error}`);
      return undefined;
    }
  }
  
  async getImageRawDataByBuffer(fileName: string): Promise<image.ImageRawData | undefined> {
    try {
      const buffer = await this.getFileBuffer(fileName);
      if (buffer === undefined) {
        console.error('Failed to get file buffer.');
        return undefined;
      }
      const imageSource = image.createImageSource(buffer);
      return await this.createImageRawData(imageSource);
    } catch (error) {
      console.error(`Failed to get RAW data by buffer: ${error}`);
      return undefined;
    }
  }
  
  async getImageRawDataByRawFd(fileName: string): Promise<image.ImageRawData | undefined> {
    try {
      const rawFd = await this.getRawFd(fileName);
      if (rawFd === undefined) {
        console.error('Failed to get raw file descriptor.');
        return undefined;
      }
      const imageSource = image.createImageSource(rawFd);
      return await this.createImageRawData(imageSource);
    } catch (error) {
      console.error(`Failed to get RAW data by raw fd: ${error}`);
      return undefined;
    }
  }
  
  getFilePath(fileName: string): string {
    return this.context.cacheDir + '/' + fileName;
  }
  
  getFileFd(fileName: string): number | undefined {
    try {
      const filePath = this.getFilePath(fileName);
      const file = fileIo.openSync(filePath, fileIo.OpenMode.READ_ONLY);
      return file?.fd;
    } catch (err) {
      console.error(`Failed to get file fd: ${err}`);
      return undefined;
    }
  }
  
  async getFileBuffer(fileName: string): Promise<ArrayBuffer | undefined> {
    try {
      const resourceMgr = this.context.resourceManager;
      const fileData = await resourceMgr.getRawFileContent(fileName);
      console.info('Successfully got RawFileContent.');
      return fileData.buffer.slice(0);
    } catch (error) {
      console.error(`Failed to get file buffer: ${error}`);
      return undefined;
    }
  }
  
  async getRawFd(fileName: string): Promise<resourceManager.RawFileDescriptor | undefined> {
    try {
      const resourceMgr = this.context.resourceManager;
      const rawFileDescriptor = await resourceMgr.getRawFd(fileName);
      console.info('Successfully got RawFileDescriptor.');
      return rawFileDescriptor;
    } catch (error) {
      console.error(`Failed to get raw fd: ${error}`);
      return undefined;
    }
  }
  
  // 获取ImageRawData图片对象并打印像素值；RAW数据包含图像缓冲区和像素位数，当前仅支持DNG格式
  async createImageRawData(imageSource: image.ImageSource | undefined): Promise<image.ImageRawData | undefined> {
    if (!imageSource) {
      console.error('imageSource is undefined.');
      return undefined;
    }
    
    try {
      const data = await imageSource.createImageRawData();
      
      // bitsPerPixel为16时使用Uint16Array读取数据
      if (data.bitsPerPixel === 16 && data.buffer) {
        const array = new Uint16Array(data.buffer);
        const length = array.byteLength;
        console.info(`Uint16Array length: ${length}`);
        
        let value = '';
        for (let i = 0; i < array.length && i < 10; i++) {
          value += array[i] + ', ';
        }
        console.info(`Sample RAW data values: ${value}`);
        
        return data;
      } else {
        console.warn(`Unexpected bitsPerPixel: ${data.bitsPerPixel}`);
        return data;
      }
    } catch (err) {
      const error = err as BusinessError;
      console.error(`Failed to create ImageRawData: code ${error.code}, message ${error.message}`);
      return undefined;
    }
  }
  
  async releaseImageSource(imageSource: image.ImageSource | undefined): Promise<void> {
    if (!imageSource) {
      return;
    }
    
    try {
      await imageSource.release();
      console.info('Successfully released ImageSource.');
    } catch (error) {
      console.error(`Failed to release ImageSource: ${error}`);
    }
  }
}

export async function processDngFile(context: common.Context, fileName: string): Promise<void> {
  const helper = new ImageRawDataHelper(context);
  
  const rawData = await helper.getImageRawDataByPath(fileName);
  
  if (rawData) {
    console.info(`Successfully processed DNG file: ${fileName}`);
    console.info(`Bits per pixel: ${rawData.bitsPerPixel}`);
    console.info(`Buffer size: ${rawData.buffer?.byteLength}`);
  } else {
    console.error(`Failed to process DNG file: ${fileName}`);
  }
}