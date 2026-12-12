import { Scene, RenderContext, Effect } from '@kit.ArkGraphics3D';
import { spatialRender } from '@kit.SpatialReconKit';
import { RenderingPipelineType } from '@ohos.graphics.scene';

export async function addRetroFilter(): Promise<void> {
  try {
    // 步骤1：获取渲染上下文
    let renderContext: RenderContext | null = Scene.getDefaultRenderContext();
    if (renderContext == null) {
      console.error('Failed to get render context');
      return;
    }

    // 步骤2：加载3DGS插件
    renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);

    // 步骤3：加载场景
    let scene: Scene = await Scene.load();
    let rf = scene.getResourceFactory();

    // 步骤4：创建复古滤镜效果（createEffect返回Effect基类）
    let retroEffect: Effect =
      await rf.createEffect({ effectId: spatialRender.GSPlugin.RETRO_EFFECT_ID });

    // 配置复古滤镜参数（通过setPropertyValue + RetroEffectParams枚举）
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.COLOR_NUM, 8); // 颜色数量，影响图像质量
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.PIXEL_SIZE, 4); // 下采样程度，越大复古感越强
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.BLEND_ENABLED, true); // 启用融合以维持亮度色彩
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.CURVE, 0.25); // 显像管曲率，模拟电视屏幕

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 步骤6：附加滤镜效果到相机
    camera.effects.append(retroEffect);

    console.info('Retro filter effect added successfully');

  } catch (error) {
    console.error('Failed to add retro filter effect:', error);
  }
}

export async function addRetroFilterWithCustomParams(
  colorNum: number = 8,
  pixelSize: number = 4,
  blendEnabled: boolean = true,
  curve: number = 0.25
): Promise<void> {
  if (colorNum <= 0) {
    console.warn('colorNum must be greater than 0, using default value 8');
    colorNum = 8;
  }

  if (pixelSize < 1) {
    console.warn('pixelSize must be greater than or equal to 1, using default value 4');
    pixelSize = 4;
  }

  if (curve < 0 || curve > 1) {
    console.warn('curve must be in range [0, 1], using default value 0.25');
    curve = 0.25;
  }

  try {
    let renderContext: RenderContext | null = Scene.getDefaultRenderContext();
    if (renderContext == null) return;

    // 步骤2：加载3DGS插件
    renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
    // 步骤3：加载场景
    let scene: Scene = await Scene.load();
    let rf = scene.getResourceFactory();

    // 创建复古滤镜效果（返回Effect基类，通过setPropertyValue设置参数）
    let retroEffect: Effect = await rf.createEffect({
      effectId: spatialRender.GSPlugin.RETRO_EFFECT_ID
    });

    // 自定义复古滤镜参数（使用RetroEffectParams枚举作为参数名）
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.COLOR_NUM, colorNum); // 颜色数量，影响图像质量
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.PIXEL_SIZE, pixelSize); // 下采样程度，越大复古感越强
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.BLEND_ENABLED, blendEnabled); // 启用融合以维持亮度色彩
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.CURVE, curve); // 显像管曲率，模拟电视屏幕

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 步骤6：附加滤镜效果到相机
    camera.effects.append(retroEffect);

    console.info(`Retro filter added with params: colorNum=${colorNum}, pixelSize=${pixelSize}, curve=${curve}`);

  } catch (error) {
    console.error('Failed to add custom retro filter:', error);
  }
}
