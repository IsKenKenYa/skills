import { Scene, RenderContext, Effect } from '@kit.ArkGraphics3D';
import { spatialRender } from '@kit.SpatialReconKit';
import { RenderingPipelineType } from '@ohos.graphics.scene';

export async function addMultipleFilters(): Promise<void> {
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

    // 创建颜色编辑滤镜
    let colorEffect: Effect =
      await rf.createEffect({ effectId: spatialRender.GSPlugin.COLOR_EDITING_EFFECT_ID });

    colorEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.SATURATION, 1.5); // 饱和度
    colorEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.CONTRAST, 1.2); // 对比度

    // 创建漫画滤镜
    let comicEffect: Effect =
      await rf.createEffect({ effectId: spatialRender.GSPlugin.COMIC_EFFECT_ID });

    comicEffect.setPropertyValue(spatialRender.ComicEffectParams.LINE_THRESHOLD, 0.15); // 轮廓线阈值
    comicEffect.setPropertyValue(spatialRender.ComicEffectParams.LINE_COLOR, { r: 50, g: 50, b: 50, a: 255 }); // 轮廓线颜色

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 附加多个滤镜（按顺序叠加）
    camera.effects.append(colorEffect);
    camera.effects.append(comicEffect);

    console.info('Multiple filters added successfully');

  } catch (error) {
    console.error('Failed to add multiple filters:', error);
  }
}

export async function addThreeFilters(): Promise<void> {
  try {
    let renderContext: RenderContext | null = Scene.getDefaultRenderContext();
    if (renderContext == null) return;

    renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
    let scene: Scene = await Scene.load();
    let rf = scene.getResourceFactory();

    // 创建颜色编辑滤镜
    let colorEffect: Effect = await rf.createEffect({
      effectId: spatialRender.GSPlugin.COLOR_EDITING_EFFECT_ID
    });
    colorEffect.setPropertyValue(spatialRender.ColorEditingEffectParams.SATURATION, 1.3); // 饱和度

    // 创建漫画滤镜
    let comicEffect: Effect = await rf.createEffect({
      effectId: spatialRender.GSPlugin.COMIC_EFFECT_ID
    });
    comicEffect.setPropertyValue(spatialRender.ComicEffectParams.LINE_THRESHOLD, 0.2); // 轮廓线阈值

    // 创建复古滤镜
    let retroEffect: Effect = await rf.createEffect({
      effectId: spatialRender.GSPlugin.RETRO_EFFECT_ID
    });
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.PIXEL_SIZE, 2); // 下采样程度
    retroEffect.setPropertyValue(spatialRender.RetroEffectParams.BLEND_ENABLED, true); // 启用融合以维持亮度色彩

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 附加多个滤镜（按顺序叠加，建议不超过3个滤镜叠加）
    camera.effects.append(colorEffect);
    camera.effects.append(comicEffect);
    camera.effects.append(retroEffect);

    console.info('Three filters added successfully');

  } catch (error) {
    console.error('Failed to add three filters:', error);
  }
}

export async function clearAllFilters(): Promise<void> {
  try {
    let renderContext: RenderContext | null = Scene.getDefaultRenderContext();
    if (renderContext == null) return;

    renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
    let scene: Scene = await Scene.load();
    let rf = scene.getResourceFactory();

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 使用clear()方法清除所有滤镜效果
    camera.effects.clear();

    console.info('All filters cleared');

  } catch (error) {
    console.error('Failed to clear filters:', error);
  }
}
