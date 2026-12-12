// 导入相关模块
import { image } from '@kit.ImageKit';
import { common } from '@kit.AbilityKit';

async function CreatePixelMapWithDMA_YUV(context: common.Context): Promise<image.PixelMap | undefined> {
  const resourceMgr = context.resourceManager;
  try {
    const rawFileDescriptor = await resourceMgr.getRawFd('test.jpeg');
    let imageSource: image.ImageSource = image.createImageSource(rawFileDescriptor);

    // 设置YUV像素格式和DMA内存分配，实现最优解码性能；NV21为YUV 4:2:0格式，每像素约1.5字节，相比RGBA_8888节省约62.5%内存（SVG/TIFF不支持YUV）
    let options: image.DecodingOptions = {
      desiredPixelFormat: image.PixelMapFormat.NV21
    };

    // 使用DMA_ALLOC内存分配，GPU/显示直接使用dmabuf无需纹理上传（零拷贝）；HDR/硬件解码必须使用DMA_ALLOC
    let pixelmap = await imageSource.createPixelMapUsingAllocator(options, image.AllocatorType.DMA);

    if (pixelmap != undefined) {
      let info = await pixelmap.getImageInfo();
      // stride描述图片在内存中每一行像素数据的存储宽度，DMA内存须满足硬件对齐要求
      console.info('YUV PixelMap created, stride = ' + info.stride + ', pixelFormat = ' + info.pixelFormat);

      // DMA内存占用按 stride × height 计算（不是 width × height）
      const memorySize = info.stride * info.size.height;
      console.info('Memory size: ' + (memorySize / 1024 / 1024).toFixed(2) + ' MB');
      console.info('Size: ' + info.size.width + ' x ' + info.size.height);
    }
    
    await imageSource.release();
    return pixelmap;
  } catch (err) {
    console.error('Create PixelMap with DMA_YUV failed: ' + err);
    return undefined;
  }
}

export { CreatePixelMapWithDMA_YUV };