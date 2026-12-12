/**
 * EnvImmersiveAvoidArea.ets
 * 使用 @Env(SystemProperties.WINDOW_AVOID_AREA) 的沉浸式布局避让方案（API 23+）
 *
 * 优势：避让区域随横竖屏切换、系统栏显隐、窗口形态变化自动响应，
 *       无需 getWindowAvoidArea 初始查询 + avoidAreaChange 监听 + AppStorage 同步。
 * 适用场景：compileSdkVersion ≥ API 23 的沉浸式页面（内容延伸至系统栏下方并做 padding 避让）。
 *
 * 注意：
 * - WINDOW_AVOID_AREA 返回 vp 值，padding 直接使用，无需 px2vp
 * - 避让区域可能为 0（系统栏隐藏的全屏沉浸式），padding 在避让值上 +10vp 防贴边
 * - @Env 装饰的变量只读，禁止初始化或赋值
 */

import { window } from '@kit.ArkUI';

@Entry
@Component
struct EnvImmersivePage {
  @Env(SystemProperties.WINDOW_AVOID_AREA) avoidAreasVp: window.UIEnvWindowAvoidAreaInfoVP;

  build() {
    Column() {
      // 顶部容器：避让状态栏（statusBar）与挖孔区域（cutout）
      Row() {
        Text('Top Container')
          .fontSize(20)
          .textAlign(TextAlign.Center)
          .width('100%')
      }
      .height(56)
      .backgroundColor('#2786D9')
      .padding({
        top: this.avoidAreasVp.statusBar.topRect.height + 10,
        left: this.avoidAreasVp.cutout.leftRect.width,
        right: this.avoidAreasVp.cutout.rightRect.width
      })

      // 主内容区：自适应占满剩余空间
      Scroll() {
        Column({ space: 12 }) {
          ForEach([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], (item: number) => {
            Text(`内容项 ${item}`)
              .width('100%')
              .height(64)
              .textAlign(TextAlign.Center)
              .backgroundColor('#F1F3F5')
              .borderRadius(8)
          }, (item: number) => item.toString())
        }
        .padding(12)
      }
      .layoutWeight(1)

      // 底部容器：避让导航条（navigationIndicator）
      Row() {
        Text('Bottom Container')
          .fontSize(20)
          .textAlign(TextAlign.Center)
          .width('100%')
      }
      .height(56)
      .backgroundColor('#D5D5D5')
      .padding({
        bottom: this.avoidAreasVp.navigationIndicator.bottomRect.height + 10
      })
    }
    .width('100%')
    .height('100%')
  }
}

// ──────────────────────────────────────────────────────
// 避让区域类型速查（window.UIEnvWindowAvoidAreaInfoVP，API 23+）
// ──────────────────────────────────────────────────────
// | 属性                | 对应 AvoidAreaType          | 典型用途                     |
// |---------------------|-----------------------------|------------------------------|
// | statusBar           | TYPE_SYSTEM                 | 顶部状态栏避让               |
// | cutout              | TYPE_CUTOUT                 | 挖孔屏左右挖孔避让           |
// | keyboard            | TYPE_KEYBOARD               | 输入法键盘避让               |
// | navigationIndicator | TYPE_NAVIGATION_INDICATOR   | 底部导航条/手势指示条避让    |
//
// 每个子区域（UIEnvAvoidAreaVP）属性：visible / leftRect / topRect / rightRect / bottomRect
// px 单位版本：@Env(SystemProperties.WINDOW_AVOID_AREA_PX)，类型 window.UIEnvWindowAvoidAreaInfoPX
//
// ──────────────────────────────────────────────────────
// 与手动方案对照（迁移参考）
// ──────────────────────────────────────────────────────
// 手动：px2vp(mainWindowInfo.AvoidSystem?.topRect.height)
// @Env：this.avoidAreasVp.statusBar.topRect.height        （已是 vp，免转换）
//
// 手动：px2vp(mainWindowInfo.AvoidNavigationIndicator?.bottomRect.height)
// @Env：this.avoidAreasVp.navigationIndicator.bottomRect.height
