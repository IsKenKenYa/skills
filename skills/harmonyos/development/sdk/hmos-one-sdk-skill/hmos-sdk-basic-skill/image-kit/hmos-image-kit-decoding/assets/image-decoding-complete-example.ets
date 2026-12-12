// 导入相关模块
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { resourceManager } from '@kit.LocalizationKit';

async function completeImageDecoding(context: common.Context, fileName: string): Promise<void> {
  let imageSource: image.ImageSource | undefined = undefined;
  let pixelMap: image.PixelMap | undefined = undefined;
  
  console.info('=== Step 1: Check format support ===');
  // 部分图片格式的解码能力依赖于设备硬件，解码前可先查询设备支持的解码格式列表
  const supportedFormats = image.getImageSourceSupportedFormats();
  console.info(`Supported formats: ${supportedFormats.join(', ')}`);
  
  const ext = fileName.split('.').pop()?.toLowerCase();
  if (ext && !supportedFormats.includes(ext)) {
    console.error(`Format ${ext} is not supported.`);
    return;
  }
  console.info(`Format ${ext} is supported.`);
  
  console.info('=== Step 2: Import modules ===');
  console.info('Modules imported: @kit.ImageKit, @kit.BasicServicesKit, @kit.AbilityKit, @kit.CoreFileKit, @kit.LocalizationKit');
  
  console.info('=== Step 3: Get image data ===');
  const filePath: string = context.cacheDir + '/' + fileName;
  console.info(`File path: ${filePath}`);
  
  console.info('=== Step 4: Create ImageSource ===');
  // 方法一：通过沙箱路径创建ImageSource（沙箱路径仅适用于应用沙箱中的图片）
  try {
    imageSource = image.createImageSource(filePath);
    if (!imageSource) {
      console.error('Failed to create ImageSource.');
      return;
    }
    console.info('ImageSource created successfully.');
    
    console.info('=== Step 5: Get image info ===');
    const imageInfo = await imageSource.getImageInfo();
    console.info(`Original image size: ${imageInfo.size.width}x${imageInfo.size.height}`);
    
    console.info('=== Step 6: Configure decoding options ===');
    let decodingOptions: image.DecodingOptions = {
      editable: true,
      desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
      // 设置为AUTO会根据图片资源格式和设备支持情况进行解码，如果图片资源为HDR资源且设备支持HDR解码则会解码为HDR的pixelMap
      desiredDynamicRange: image.DecodingDynamicRange.AUTO,
    };
    console.info('Decoding options configured.');
    
    console.info('=== Step 7: Decode image ===');
    // 设置解码参数DecodingOptions，解码获取pixelMap图片对象
    pixelMap = await imageSource.createPixelMap(decodingOptions);
    if (!pixelMap) {
      console.error('Failed to create PixelMap.');
      await imageSource.release();
      return;
    }
    console.info('PixelMap created successfully.');
    
    console.info('=== Step 8: Get PixelMap info ===');
    const pixelMapInfo = await pixelMap.getImageInfo();
    console.info(`PixelMap size: ${pixelMapInfo.size.width}x${pixelMapInfo.size.height}`);
    console.info(`Is HDR: ${pixelMapInfo.isHdr}`);
    console.info(`Pixel format: ${pixelMapInfo.pixelFormat}`);
    
    console.info('=== Step 9: Release resources ===');
    // createPixelMap成功后，如不再使用imageSource的其他方法可立即释放；解码得到的pixelMap是独立实例，imageSource的释放不会导致pixelMap不可用
    await imageSource.release();
    imageSource = undefined;
    console.info('ImageSource released.');
    
    console.info('=== Image decoding complete ===');
    console.info('Note: PixelMap is still available for use. Release it when no longer needed.');
    
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Error occurred. Code: ${err.code}, Message: ${err.message}`);
    
    if (imageSource) {
      await imageSource.release();
      imageSource = undefined;
    }
  }
}

async function decodeFromMultipleSources(context: common.Context, fileName: string): Promise<void> {
  console.info('=== Method 1: From file path ===');
  let imageSource1 = image.createImageSource(context.cacheDir + '/' + fileName);
  let pixelMap1 = await imageSource1.createPixelMap();
  console.info('Decoded from file path successfully.');
  await imageSource1.release();
  
  console.info('=== Method 2: From file descriptor ===');
  // 方法二：通过沙箱路径获取图片的文件描述符fd，再由fd创建ImageSource
  const file = fileIo.openSync(context.cacheDir + '/' + fileName, fileIo.OpenMode.READ_ONLY);
  let imageSource2 = image.createImageSource(file.fd);
  let pixelMap2 = await imageSource2.createPixelMap();
  console.info('Decoded from file descriptor successfully.');
  await imageSource2.release();
  fileIo.closeSync(file);
  
  console.info('=== Method 3: From ArrayBuffer ===');
  // 方法三：通过资源管理器获取资源文件的ArrayBuffer，再由缓冲区数组创建ImageSource
  const resourceMgr = context.resourceManager;
  const fileData = await resourceMgr.getRawFileContent(fileName);
  const buffer = fileData.buffer.slice(0);
  let imageSource3 = image.createImageSource(buffer);
  let pixelMap3 = await imageSource3.createPixelMap();
  console.info('Decoded from ArrayBuffer successfully.');
  await imageSource3.release();
  
  console.info('=== Method 4: From RawFileDescriptor ===');
  // 方法四：通过资源管理器获取资源文件的RawFileDescriptor，再由RawFileDescriptor创建ImageSource
  const rawFd = await resourceMgr.getRawFd(fileName);
  let imageSource4 = image.createImageSource(rawFd);
  let pixelMap4 = await imageSource4.createPixelMap();
  console.info('Decoded from RawFileDescriptor successfully.');
  await imageSource4.release();
  
  console.info('All methods tested successfully.');
}

export { completeImageDecoding, decodeFromMultipleSources };