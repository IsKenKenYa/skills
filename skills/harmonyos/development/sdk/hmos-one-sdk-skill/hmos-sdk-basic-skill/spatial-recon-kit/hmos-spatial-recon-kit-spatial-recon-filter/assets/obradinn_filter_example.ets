import { Scene, RenderContext, Effect } from '@kit.ArkGraphics3D';
import { spatialRender } from '@kit.SpatialReconKit';
import { RenderingPipelineType } from '@ohos.graphics.scene';

export async function addObraDinnFilter(): Promise<void> {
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

    // 创建黑白bit效果滤镜
    let obraDinnEffect: Effect =
      await rf.createEffect({ effectId: spatialRender.GSPlugin.OBRA_DINN_EFFECT_ID });

    // 自定义黑白bit滤镜参数
    obraDinnEffect.setPropertyValue(spatialRender.ObraDinnEffectParams.NOISE_STRENGTH, 0.3); // 噪声强度
    obraDinnEffect.setPropertyValue(spatialRender.ObraDinnEffectParams.THRESHOLD, 0.4); // 前景背景分界阈值
    obraDinnEffect.setPropertyValue(spatialRender.ObraDinnEffectParams.FOREGROUND_COLOR, { r: 255, g: 255, b: 255, a: 255 }); // 前景颜色（白色）
    obraDinnEffect.setPropertyValue(spatialRender.ObraDinnEffectParams.BACKGROUND_COLOR, { r: 0, g: 0, b: 0, a: 255 }); // 背景颜色（黑色）

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 步骤6：附加滤镜效果到相机
    camera.effects.append(obraDinnEffect);

    console.info('Obra Dinn filter effect added successfully');

  } catch (error) {
    console.error('Failed to add obra dinn filter effect:', error);
  }
}

export async function addObraDinnFilterWithCustomParams(
  noiseStrength: number = 0.3,
  threshold: number = 0.4,
  foregroundColorR: number = 255,
  foregroundColorG: number = 255,
  foregroundColorB: number = 255,
  backgroundColorR: number = 0,
  backgroundColorG: number = 0,
  backgroundColorB: number = 0
): Promise<void> {
  if (noiseStrength < 0 || noiseStrength > 1) {
    console.warn('noiseStrength must be in range [0, 1], using default value 0.3');
    noiseStrength = 0.3;
  }

  if (threshold < 0 || threshold > 1) {
    console.warn('threshold must be in range [0, 1], using default value 0.4');
    threshold = 0.4;
  }

  if (foregroundColorR < 0 || foregroundColorR > 255 ||
      foregroundColorG < 0 || foregroundColorG > 255 ||
      foregroundColorB < 0 || foregroundColorB > 255) {
    console.warn('foregroundColor values must be in range [0, 255], using default white');
    foregroundColorR = 255;
    foregroundColorG = 255;
    foregroundColorB = 255;
  }

  if (backgroundColorR < 0 || backgroundColorR > 255 ||
      backgroundColorG < 0 || backgroundColorG > 255 ||
      backgroundColorB < 0 || backgroundColorB > 255) {
    console.warn('backgroundColor values must be in range [0, 255], using default black');
    backgroundColorR = 0;
    backgroundColorG = 0;
    backgroundColorB = 0;
  }

  try {
    let renderContext: RenderContext | null = Scene.getDefaultRenderContext();
    if (renderContext == null) return;

    // 步骤2：加载3DGS插件
    renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
    // 步骤3：加载场景
    let scene: Scene = await Scene.load();
    let rf = scene.getResourceFactory();

    // 创建黑白bit效果滤镜
    let obraDinnEffect: Effect = await rf.createEffect({
      effectId: spatialRender.GSPlugin.OBRA_DINN_EFFECT_ID
    });

    // 自定义黑白bit滤镜参数
    obraDinnEffect.setPropertyValue(spatialRender.ObraDinnEffectParams.NOISE_STRENGTH, noiseStrength); // 噪声强度
    obraDinnEffect.setPropertyValue(spatialRender.ObraDinnEffectParams.THRESHOLD, threshold); // 前景背景分界阈值
    obraDinnEffect.setPropertyValue(spatialRender.ObraDinnEffectParams.FOREGROUND_COLOR, { // 前景颜色
      r: foregroundColorR,
      g: foregroundColorG,
      b: foregroundColorB,
      a: 255
    });
    obraDinnEffect.setPropertyValue(spatialRender.ObraDinnEffectParams.BACKGROUND_COLOR, { // 背景颜色
      r: backgroundColorR,
      g: backgroundColorG,
      b: backgroundColorB,
      a: 255
    });

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 步骤6：附加滤镜效果到相机
    camera.effects.append(obraDinnEffect);

    console.info(`Obra Dinn filter added with threshold=${threshold}`);

  } catch (error) {
    console.error('Failed to add custom obra dinn filter:', error);
  }
}
