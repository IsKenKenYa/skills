/*
 * assets/WaveWheelConstants.ets —— 菜单项配置示例（步骤 4d 必读模板）
 *
 * 使用方式：复制到宿主模块（目录跟随工程现有常量目录惯例，如 common/constants/ 或 common/，
 *   文件名可用 WaveWheelConstants.ets；页面 import 路径与常量类实际落位一致即可），
 *   按用户确认的菜单项数量（1~4）增删数组项；超过 4 项的部分必须裁剪（HAR 内部也会静默截断：
 *   setWaveWheelOptionsBySimple 满 4 个即 break，返回值=实际生效数）。
 *
 * 模式说明（与官方修图样例一致）：
 *   - 常量类只存【外观配置】SimpleWaveWheelOption[]（id/title/icon/enable），不含回调；
 *   - 回调在页面侧以 Map<string, WaveWheelCallback>（id → callback）绑定，
 *     通过 setWaveWheelOptionsBySimple(options, callbacks) 一次性设置；
 *   - 每个 option.id 必须在 Map 中有对应回调，否则该项被 HAR 静默跳过。
 *
 * 图标资源：
 *   - 方式 A（默认）：useSysImg: false，icon 用 $r('app.media.xxx')，
 *     图标文件需先复制到宿主模块 resources/base/media/（示例图标：assets/media/1.svg~4.svg）；
 *   - 方式 B：useSysImg: true，icon 用 $r('sys.symbol.xxx') 系统符号图标，无需落地媒体资源，
 *     但符号名必须是系统 Symbol 库中存在的（HarmonyOS Symbol 图标库）。
 *   - 正式产品图标需人工替换，已列入完成报告人工清单。
 *
 * 标题文案：示例用 Resource 引用需在宿主 string.json 中登记；为减少宿主资源改动，
 *   也可直接写字符串字面量（title 类型为 string | Resource）。示例保留 $r 写法并附字面量注释。
 *   ⚠ 标题必须短：波轮上按【单行 + 省略号】渲染（HAR Style.ets buttonTextMaxLine=1），
 *   ≤5 汉字安全、6 字临界须真机确认、>6 字必须换短资源名；不要直接复用列表/详情页的长资源名，
 *   长名称场景另登记短资源名（如 wheel_list_slide=「长列表滑动」），见 best-practices 陷阱 13。
 */

import type { SimpleWaveWheelOption } from 'wavewheel';

export default class WaveWheelConstants {
  /**
   * 波轮菜单选项配置（最多 4 项；id 全局唯一，是回调映射与增删操作的键）
   */
  public static readonly waveWheelOptions: SimpleWaveWheelOption[] = [
    {
      id: 'option1',                              // 唯一标识：回调 Map 的 key、deleteWaveWheelOption 的参数
      title: '功能一',                              // 或 $r('app.string.wheel_option1')（需在宿主 string.json 登记）
      icon: $r('app.media.1'),                     // 方式 A：宿主 media 资源（示例图标 1.svg）
      useSysImg: false,                            // false=Image 渲染；true=SymbolGlyph 渲染（icon 需换 sys.symbol）
      enable: true                                 // 支持 boolean | (() => boolean) 动态控制
    },
    {
      id: 'option2',
      title: '功能二',
      icon: $r('app.media.2'),
      useSysImg: false,
      enable: true
    },
    {
      id: 'option3',
      title: '功能三',
      icon: $r('app.media.3'),
      useSysImg: false,
      enable: true
    }
    // 第 4 项（用户确认数量为 4 时再放开）：
    // {
    //   id: 'option4',
    //   title: '功能四',
    //   icon: $r('app.media.4'),
    //   useSysImg: false,
    //   enable: true
    // }
  ];
}

/*
 * ============ 页面侧回调绑定模式（供步骤 4e 参考，实际代码写入目标页面） ============
 *
 * import type { SimpleWaveWheelOption, WaveWheelCallback } from 'wavewheel';
 * import { WaveWheelController } from 'wavewheel';
 * import WaveWheelConstants from '../common/constants/WaveWheelConstants'; // 路径按实际
 *
 * private initWaveWheel(): void {
 *   const id2callback: Map<string, WaveWheelCallback> = new Map();
 *   // key 必须与 WaveWheelConstants 中的 option.id 一一对应，缺 key 的选项会被静默跳过
 *   id2callback.set('option1', (id: string, x: number, y: number) => {
 *     // TODO: 按应用需求实现该菜单项的业务逻辑（人工清单项）
 *     this.getUIContext().getPromptAction().showToast({ message: `clicked ${id}` });
 *   });
 *   id2callback.set('option2', (id: string, x: number, y: number) => {
 *     // TODO: 业务逻辑
 *   });
 *   id2callback.set('option3', (id: string, x: number, y: number) => {
 *     // TODO: 业务逻辑
 *   });
 *
 *   const total = WaveWheelController.getInstance()
 *     .setWaveWheelOptionsBySimple(WaveWheelConstants.waveWheelOptions, id2callback);
 *   // total = 实际生效数量；应等于传入选项数，不等说明有 id 缺回调
 *   console.info(`[WaveWheel] effective options = ${total}`);
 * }
 * ================================================================================
 */
