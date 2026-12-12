/*
 * assets/WaveWheel.ets —— 页面接入 + 菜单项响应示例（步骤 4e 必读模板）
 *
 * 使用方式：这是【增量合并】模板。把标注 [WAVEWHEEL] 的成员、生命周期调用、调试按钮
 *   合并进用户确认的目标页面（步骤 2.2），页面原有 UI 与逻辑一律保留、不重排。
 *   完整结构参考上游仓库 entry/src/main/ets/pages/Index.ets。
 *
 * 前置：
 *   - EntryAbility 已按 assets/EntryAbility.ets 完成 init(windowStage)（否则 squeeze 到达后无法弹窗）；
 *   - 菜单配置常量类已按 assets/WaveWheelConstants.ets 落地；
 *   - 图标资源已落地（assets/media/ 示例或 sys.symbol）。
 */

import { WaveWheelController, WaveWheelOption } from 'wavewheel';
import WaveWheelConstants from '../common/constants/WaveWheelConstants'; // [WAVEWHEEL] 路径按工程实际常量目录调整（常见有 common/、common/constants/、constant/ 等，与常量类实际落位一致即可）
import type { WaveWheelCallback } from 'wavewheel';

@Entry
@Component
struct WaveWheelDemoPage {
  // [WAVEWHEEL] 控制器单例（全局唯一，勿 new）
  private controller: WaveWheelController = WaveWheelController.getInstance();

  // [WAVEWHEEL] 方式一（推荐）：配置与回调分离，选项来自常量类
  private initWaveWheel(): void {
    const id2callback: Map<string, WaveWheelCallback> = new Map();
    id2callback.set('option1', (id: string, x: number, y: number) => {
      // TODO: 按应用需求实现业务逻辑（写入完成报告人工清单）
      this.getUIContext().getPromptAction().showToast({ message: `clicked ${id} at (${x}, ${y})` });
    });
    id2callback.set('option2', (id: string, x: number, y: number) => {
      // TODO: 业务逻辑
    });
    id2callback.set('option3', (id: string, x: number, y: number) => {
      // TODO: 业务逻辑
    });
    const total = this.controller.setWaveWheelOptionsBySimple(WaveWheelConstants.waveWheelOptions, id2callback);
    console.info(`[WaveWheel] effective options = ${total}`); // 应等于选项数，不等说明有 id 缺回调
  }

  /* [WAVEWHEEL] 方式二（备选）：就地定义完整选项（含 callback），适合选项固定的简单页面
  @State options: WaveWheelOption[] = [
    {
      id: 'PicInPic',
      title: '画中画',                       // 或 $r('app.string.pic_in_pic')
      icon: $r('app.media.1'),               // 宿主 media 资源
      useSysImg: false,
      callback: (id: string, x: number, y: number) => {
        this.getUIContext().getPromptAction().showToast({ message: `clicked ${id}` });
      }
    },
    // ……按用户确认数量补齐 2~4 项，id 唯一……
  ];
  */

  aboutToAppear(): void {
    // ……页面原有 aboutToAppear 逻辑保持不变……

    // [WAVEWHEEL] 先配置选项，再启动监听（顺序不可反，避免早期轻捏时选项为空）
    this.initWaveWheel();
    // 方式二则改为：this.controller.addWaveWheelOptions(this.options);

    // [WAVEWHEEL] 可选：长按波轮回调
    this.controller.onLongPressCallback = (x: number, y: number) => {
      this.getUIContext().getPromptAction().showToast({ message: 'long pressed wheel' });
    };

    // [WAVEWHEEL] 启动手写笔 squeeze 事件监听（API < 19 时内部静默不生效）
    this.controller.start();
  }

  aboutToDisappear(): void {
    // ……页面原有 aboutToDisappear 逻辑保持不变……

    // [WAVEWHEEL] 必须与 start() 成对：取消监听并销毁悬浮窗，防止泄漏
    this.controller?.stop();
  }

  build() {
    Column() {
      // ……页面原有 UI 保持不变……

      // [WAVEWHEEL] 调试入口：testShow() 模拟 squeeze 事件，无需手写笔即可弹出菜单
      //   用于步骤 5 模拟验证（菜单弹出、项数正确、逐项点击有响应）；上线前移除（写入人工清单）
      Button('测试波轮菜单')
        .width(200)
        .height(48)
        .margin({ top: 32 })
        .onClick(() => {
          this.controller.testShow();
        })
    }
    .width('100%')
    .height('100%')
    // [WAVEWHEEL] 可选：手写笔悬停/落笔位置跟随，波轮在笔尖处弹出
    .onHover((isHover: boolean, event: HoverEvent) => {
      if (isHover && event.sourceTool === SourceTool.Pen) {
        if (event.windowX === undefined || event.windowY === undefined) {
          return;
        }
        this.controller.updatePosition({ x: event.windowX, y: event.windowY });
      }
    })
    .onTouch((event: TouchEvent) => {
      if (event.sourceTool === SourceTool.Pen) {
        const x = event.touches[0].windowX;
        const y = event.touches[0].windowY;
        if (x === undefined || y === undefined) {
          return;
        }
        this.controller.updatePosition({ x: x, y: y });
      }
    })
  }
}

/*
 * ============ 根容器非 Column 时的挂载适配（步骤 4e 参考） ============
 *
 * 上面 build() 假定页面根容器是 Column。真实工程页面根常为 Navigation/Stack/List/RelativeContainer 等，
 * 此时【不要】照抄 Column 包裹（会改变原布局语义），按以下方式适配：
 *
 * 方式一（推荐）：在原根容器外包一层 Stack，调试按钮作为 Stack 的后置子节点叠加，
 *   原根容器的全部属性保持零改动：
 *
 *   build() {
 *     Stack({ alignContent: Alignment.Bottom }) {
 *       Navigation(this.pathStack) {
 *         // ……页面原有内容与属性原样保留……
 *       }
 *       Button('测试波轮菜单')            // [WAVEWHEEL] 调试入口，上线前移除
 *         .width(200).height(48).margin({ bottom: 48 })
 *         .onClick(() => { this.controller.testShow(); })
 *     }
 *     .width('100%')
 *     .height('100%')
 *     .onHover(...)   // 位置跟随挂在页面最外层容器上，容器类型不限
 *     .onTouch(...)
 *   }
 *
 * 方式二：不便叠加按钮时，把 testShow() 临时挂到页面任一现有可点击元素的 onClick，
 *   或加一个临时手势入口；同样写入人工清单，上线前移除。
 *
 * 要点：onHover/onTouch 位置跟随必须挂在【页面最外层容器】（拿到的是窗口坐标）；
 *   波轮本体渲染在独立悬浮子窗中，与页面布局无关，页面无需为波轮预留空间。
 * ====================================================================
 */
