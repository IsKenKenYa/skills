/**
 * EnvBreakpointExample.ets
 * 使用 @Env(SystemProperties.BREAK_POINT) 的声明式断点方案（API 22+）
 *
 * 优势：无需 windowSizeChange 监听、无需 AppStorage 同步、无需 Ability 侧样板代码，
 *       断点随窗口变化（旋转/折叠/拖拽）自动响应刷新。
 * 适用场景：compileSdkVersion ≥ API 22，且需要消费系统断点/窗口尺寸/避让区域的组件。
 *
 * 注意：
 * - @Env 仅可在 @Component / @ComponentV2 中使用
 * - @Env 装饰的变量只读，禁止初始化或赋值
 * - @Env 不能与其他 V1/V2 状态变量装饰器联用
 */

import { uiObserver } from '@kit.ArkUI';

interface ProductItem {
  id: number;
  name: string;
  price: number;
}

@Entry
@Component
struct EnvBreakpointProductPage {
  // 一行声明：横向 + 纵向断点，随窗口变化自动刷新，无需任何监听代码
  @Env(SystemProperties.BREAK_POINT) breakpoint: uiObserver.WindowSizeLayoutBreakpointInfo;

  private products: ProductItem[] = [
    { id: 1, name: '商品A', price: 99 },
    { id: 2, name: '商品B', price: 199 },
    { id: 3, name: '商品C', price: 299 },
    { id: 4, name: '商品D', price: 399 },
    { id: 5, name: '商品E', price: 499 },
    { id: 6, name: '商品F', price: 599 }
  ];

  // 根据横向断点返回列数：直接在 build() 中求值，断点变化自动重渲染
  private getColumnCount(): number {
    switch (this.breakpoint.widthBreakpoint) {
      case WidthBreakpoint.WIDTH_XL:
        return 6;
      case WidthBreakpoint.WIDTH_LG:
        return 4;
      case WidthBreakpoint.WIDTH_MD:
        return 3;
      default:
        return 2;
    }
  }

  build() {
    Column() {
      Text(`断点: ${this.breakpoint.widthBreakpoint} / ${this.breakpoint.heightBreakpoint}`)
        .fontSize(14)
        .fontColor('#888888')
        .margin({ bottom: 16 })

      GridRow({ columns: this.getColumnCount() }) {
        ForEach(this.products, (item: ProductItem) => {
          GridCol({ span: 1 }) {
            Column() {
              Text(item.name)
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
              Text(`¥${item.price}`)
                .fontSize(14)
                .fontColor('#FF6600')
                .margin({ top: 4 })
            }
            .width('100%')
            .height(120)
            .backgroundColor('#F0F0F0')
            .borderRadius(8)
            .justifyContent(FlexAlign.Center)
            .padding(12)
          }
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16 })
    }
    .width('100%')
    .height('100%')
    .padding(16)
  }
}

// ──────────────────────────────────────────────────────
// 向子组件传参规则
// ──────────────────────────────────────────────────────
//
// @ComponentV2 子组件：@Env 变量只能初始化 @Param 装饰的变量
// @Component 子组件：@Env 变量只能初始化常规变量（无装饰器）
//
// @ComponentV2
// struct ChildV2 {
//   @Require @Param breakpoint: uiObserver.WindowSizeLayoutBreakpointInfo; // ✅
// }
//
// @Component
// struct ChildV1 {
//   @Require breakpoint: uiObserver.WindowSizeLayoutBreakpointInfo; // ✅ 常规变量
//   // @ObjectLink breakpoint: ... // ❌ V1 中不能用装饰变量接收
// }
//
// ──────────────────────────────────────────────────────
// 需要属性级变化日志时：UIUtils.addMonitor（对象属性由 @Trace 装饰）
// ──────────────────────────────────────────────────────
//
// aboutToAppear(): void {
//   UIUtils.addMonitor(this.breakpoint, ['widthBreakpoint', 'heightBreakpoint'],
//     (mon: IMonitor) => {
//       mon.dirty.forEach((path: string) => {
//         console.info(`${path}: ${mon.value(path)?.before} -> ${mon.value(path)?.now}`);
//       });
//     });
// }
//
// ──────────────────────────────────────────────────────
// 断点与列数对应关系（与系统断点阈值一致）
// ──────────────────────────────────────────────────────
// | 枚举值        | 断点 | 窗口宽度(vp) | 列数 | 典型设备       |
// |--------------|------|-------------|------|---------------|
// | WIDTH_SM (1) | sm   | [320, 600)  | 2    | 手机竖屏      |
// | WIDTH_MD (2) | md   | [600, 840)  | 3    | 折叠屏展开    |
// | WIDTH_LG (3) | lg   | [840, 1440) | 4    | 平板          |
// | WIDTH_XL (4) | xl   | [1440, +∞)  | 6    | PC/大平板     |
