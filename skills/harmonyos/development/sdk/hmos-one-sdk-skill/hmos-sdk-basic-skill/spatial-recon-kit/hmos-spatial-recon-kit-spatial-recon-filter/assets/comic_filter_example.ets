import { Scene, RenderContext, Effect } from '@kit.ArkGraphics3D';
import { spatialRender } from '@kit.SpatialReconKit';
import { RenderingPipelineType } from '@ohos.graphics.scene';

export async function addComicFilter(): Promise<void> {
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

    // 创建漫画风格滤镜效果
    let comicEffect: Effect =
      await rf.createEffect({ effectId: spatialRender.GSPlugin.COMIC_EFFECT_ID });

    // 自定义漫画滤镜参数
    comicEffect.setPropertyValue(spatialRender.ComicEffectParams.LINE_THRESHOLD, 0.2); // 轮廓线阈值
    comicEffect.setPropertyValue(spatialRender.ComicEffectParams.LINE_COLOR, { r: 0, g: 0, b: 0, a: 255 }); // 轮廓线颜色（黑色）

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 步骤6：附加滤镜效果到相机
    camera.effects.append(comicEffect);

    console.info('Comic filter effect added successfully');

  } catch (error) {
    console.error('Failed to add comic filter effect:', error);
  }
}

export async function addComicFilterWithCustomParams(
  lineThreshold: number = 0.2,
  lineColorR: number = 0,
  lineColorG: number = 0,
  lineColorB: number = 0,
  lineColorA: number = 255
): Promise<void> {
  if (lineThreshold < 0 || lineThreshold > 1) {
    console.warn('lineThreshold must be in range [0, 1], using default value 0.2');
    lineThreshold = 0.2;
  }

  if (lineColorR < 0 || lineColorR > 255 ||
      lineColorG < 0 || lineColorG > 255 ||
      lineColorB < 0 || lineColorB > 255 ||
      lineColorA < 0 || lineColorA > 255) {
    console.warn('lineColor values must be in range [0, 255], using default black color');
    lineColorR = 0;
    lineColorG = 0;
    lineColorB = 0;
    lineColorA = 255;
  }

  try {
    let renderContext: RenderContext | null = Scene.getDefaultRenderContext();
    if (renderContext == null) return;

    // 步骤2：加载3DGS插件
    renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
    // 步骤3：加载场景
    let scene: Scene = await Scene.load();
    let rf = scene.getResourceFactory();

    // 创建漫画风格滤镜效果
    let comicEffect: Effect = await rf.createEffect({
      effectId: spatialRender.GSPlugin.COMIC_EFFECT_ID
    });

    // 自定义漫画滤镜参数
    comicEffect.setPropertyValue(spatialRender.ComicEffectParams.LINE_THRESHOLD, lineThreshold); // 轮廓线阈值
    comicEffect.setPropertyValue(spatialRender.ComicEffectParams.LINE_COLOR, { // 轮廓线颜色
      r: lineColorR,
      g: lineColorG,
      b: lineColorB,
      a: lineColorA
    });

    // 步骤5：创建相机（必须使用FORWARD渲染管线）
    let camera = await rf.createCamera(
      { name: "gsCam", path: "//gsCam" },
      { renderingPipeline: RenderingPipelineType.FORWARD }
    );

    // 步骤6：附加滤镜效果到相机
    camera.effects.append(comicEffect);

    console.info(`Comic filter added with lineThreshold=${lineThreshold}`);

  } catch (error) {
    console.error('Failed to add custom comic filter:', error);
  }
}
