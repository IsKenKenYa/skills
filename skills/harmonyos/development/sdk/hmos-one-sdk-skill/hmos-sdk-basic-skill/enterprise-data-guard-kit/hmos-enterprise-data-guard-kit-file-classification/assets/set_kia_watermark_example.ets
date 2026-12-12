import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { fileIo } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function setKiaWatermarkImage(): Promise<void> {
  try {
    const guard: fileGuard.FileGuard = new fileGuard.FileGuard();
    const imagePath: string = '/data/service/el2/{account_id}/hmdfs/account/files/Docs/Documents/watermark.png';
    
    const fd: number = await guard.openFile(imagePath);
    const stat: fileIo.Stat = fileIo.statSync(fd);
    const buffer: ArrayBuffer = new ArrayBuffer(stat.size);
    fileIo.readSync(fd, buffer);
    const image: Uint8Array = new Uint8Array(buffer);
    
    const info: string = new Date().toLocaleString();
    
    // 设置KIA文件水印图片和附加信息，实现数据泄露溯源，需ohos.permission.SET_FILE_GUARD_POLICY权限
    await guard.setKiaWatermarkImage(image, info);
    console.info(`Succeeded in setting the watermark image for KIA file.`);
  } catch (e) {
    const err: BusinessError = e as BusinessError;
    console.error(`Failed to set watermark image. Code: ${err.code}, message: ${err.message}`);
  }
}

async function setKiaWatermarkWithValidation(): Promise<void> {
  try {
    const guard: fileGuard.FileGuard = new fileGuard.FileGuard();
    const imagePath: string = '/data/service/el2/{account_id}/hmdfs/account/files/Docs/Documents/watermark.png';
    
    if (!imagePath || imagePath.length === 0) {
      console.error('Image path is empty or invalid');
      return;
    }
    
    const fd: number = await guard.openFile(imagePath);
    if (fd < 0) {
      console.error('Failed to open image file, invalid file descriptor');
      return;
    }
    
    const stat: fileIo.Stat = fileIo.statSync(fd);
    if (stat.size <= 0) {
      console.error('Image file is empty or invalid');
      return;
    }
    
    if (stat.size > 10 * 1024 * 1024) {
      console.warn('Image file is too large, recommended size should be less than 10MB');
    }
    
    const buffer: ArrayBuffer = new ArrayBuffer(stat.size);
    const bytesRead: number = fileIo.readSync(fd, buffer);
    if (bytesRead !== stat.size) {
      console.error('Failed to read complete image data');
      return;
    }
    
    const image: Uint8Array = new Uint8Array(buffer);
    const info: string = new Date().toLocaleString();
    
    if (info.length > 65536) {
      console.error('Watermark info is too long, max length is 65536 bytes');
      return;
    }
    
    await guard.setKiaWatermarkImage(image, info);
    console.info(`Succeeded in setting watermark image. Image size: ${stat.size} bytes, Info: ${info}`);
  } catch (e) {
    const err: BusinessError = e as BusinessError;
    handleWatermarkError(err);
  }
}

function handleWatermarkError(err: BusinessError): void {
  switch (err.code) {
    case 201:
      console.error('Permission denied. Please apply for ohos.permission.SET_FILE_GUARD_POLICY permission');
      break;
    case 401:
      console.error('Parameter check failed. Please verify image data format and watermark info');
      break;
    default:
      console.error(`Unknown error: Code ${err.code}, message: ${err.message}`);
      break;
  }
}

async function setKiaWatermarkBatch(imagePaths: string[]): Promise<void> {
  const guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  
  for (const imagePath of imagePaths) {
    try {
      const fd: number = await guard.openFile(imagePath);
      const stat: fileIo.Stat = fileIo.statSync(fd);
      const buffer: ArrayBuffer = new ArrayBuffer(stat.size);
      fileIo.readSync(fd, buffer);
      const image: Uint8Array = new Uint8Array(buffer);
      const info: string = `Batch watermark - ${new Date().toLocaleString()}`;
      
      await guard.setKiaWatermarkImage(image, info);
      console.info(`Succeeded in setting watermark for: ${imagePath}`);
    } catch (e) {
      const err: BusinessError = e as BusinessError;
      console.error(`Failed to set watermark for ${imagePath}. Code: ${err.code}, message: ${err.message}`);
    }
  }
}

export { setKiaWatermarkImage, setKiaWatermarkWithValidation, setKiaWatermarkBatch };