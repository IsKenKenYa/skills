import { Scene, RenderContext, Effect } from '@kit.ArkGraphics3D';
import { spatialRender } from '@kit.SpatialReconKit';
import { RenderingPipelineType } from '@ohos.graphics.scene';

export async function addColorEditingFilter(): Promise<void> {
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

    // 创建颜色编辑滤镜效果
    let colorEditingEffect: Effect =
      await rf.createEffect({ effectId: spatialRender.GSPlugin.COLOR_EDITING_EFFECT_ID });

    // 自定义颜色编辑参数
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.EXPOSURE, 0.0); // 曝光度
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.CONTRAST, 1.0); // 对比度
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.TEMPERATURE, 0.0); // 色温
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.TINT, 0.0); // 色调
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.SATURATION, 1.0); // 饱和度
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.VIBRANCE, 0.0); // 自然饱和度

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 步骤6：附加滤镜效果到相机
    camera.effects.append(colorEditingEffect);

    console.info('Color editing filter effect added successfully');

  } catch (error) {
    console.error('Failed to add color editing filter effect:', error);
  }
}

export async function addColorEditingFilterWithCustomParams(
  exposure: number = 0.0,
  contrast: number = 1.0,
  temperature: number = 0.0,
  tint: number = 0.0,
  saturation: number = 1.0,
  vibrance: number = 0.0
): Promise<void> {
  if (exposure < -5 || exposure > 5) {
    console.warn('exposure recommended range is [-5, 5], using default value 0.0');
    exposure = 0.0;
  }

  if (contrast < 0 || contrast > 2) {
    console.warn('contrast recommended range is [0, 2], using default value 1.0');
    contrast = 1.0;
  }

  if (temperature < -2 || temperature > 2) {
    console.warn('temperature recommended range is [-2, 2], using default value 0.0');
    temperature = 0.0;
  }

  if (tint < -1 || tint > 1) {
    console.warn('tint recommended range is [-1, 1], using default value 0.0');
    tint = 0.0;
  }

  if (saturation < 0 || saturation > 2) {
    console.warn('saturation recommended range is [0, 2], using default value 1.0');
    saturation = 1.0;
  }

  if (vibrance < -1 || vibrance > 1) {
    console.warn('vibrance recommended range is [-1, 1], using default value 0.0');
    vibrance = 0.0;
  }

  try {
    let renderContext: RenderContext | null = Scene.getDefaultRenderContext();
    if (renderContext == null) return;

    // 步骤2：加载3DGS插件
    renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
    // 步骤3：加载场景
    let scene: Scene = await Scene.load();
    let rf = scene.getResourceFactory();

    // 创建颜色编辑滤镜效果
    let colorEditingEffect: Effect = await rf.createEffect({
      effectId: spatialRender.GSPlugin.COLOR_EDITING_EFFECT_ID
    });

    // 自定义颜色编辑参数
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.EXPOSURE, exposure); // 曝光度
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.CONTRAST, contrast); // 对比度
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.TEMPERATURE, temperature); // 色温
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.TINT, tint); // 色调
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.SATURATION, saturation); // 饱和度
    colorEditingEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.VIBRANCE, vibrance); // 自然饱和度

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 步骤6：附加滤镜效果到相机
    camera.effects.append(colorEditingEffect);

    console.info(`Color editing filter added with custom params`);

  } catch (error) {
    console.error('Failed to add custom color editing filter:', error);
  }
}

export async function createWarmToneFilter(): Promise<void> {
  await addColorEditingFilterWithCustomParams(0.5, 1.2, 1.0, 0.0, 1.3, 0.2);
}

export async function createCoolToneFilter(): Promise<void> {
  await addColorEditingFilterWithCustomParams(0.0, 1.1, -1.0, 0.0, 1.0, 0.1);
}

export async function createHighContrastFilter(): Promise<void> {
  await addColorEditingFilterWithCustomParams(0.2, 1.8, 0.0, 0.0, 1.5, 0.5);
}
