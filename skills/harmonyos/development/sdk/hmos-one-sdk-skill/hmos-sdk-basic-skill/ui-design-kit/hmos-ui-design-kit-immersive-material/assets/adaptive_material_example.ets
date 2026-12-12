// 系统自适应材质示例：为底部页签和标题栏的按钮设置沉浸光感效果，该效果将根据系统能力自适应调整
import { 
  HdsNavigation, 
  HdsNavigationTitleMode, 
  HdsTabs, 
  HdsTabsController, 
  HdsNavigationMenuContentOptions, 
  ScrollEffectType, 
  hdsMaterial 
} from '@kit.UIDesignKit';
import { SymbolGlyphModifier } from '@kit.ArkUI';

interface MenuItem {
  symbolGlyph: SymbolGlyphModifier,
  symbolGlyph1: SymbolGlyphModifier,
  label: string,
  defaultBgColor: ResourceColor,
  hoverBgColor: ResourceColor,
  pressBgColor: ResourceColor,
}

const MENU_CONFIG: MenuItem[] = [
  {
    symbolGlyph: new SymbolGlyphModifier($r('sys.symbol.alarm_fill_1'))
      .renderingStrategy(SymbolRenderingStrategy.MULTIPLE_COLOR)
      .fontColor([
        $r('sys.color.ohos_id_color_bottom_tab_icon_off'),
        $r('sys.color.ohos_id_color_bottom_tab_icon_auxcolor_off02')
      ]),
    symbolGlyph1: new SymbolGlyphModifier($r('sys.symbol.alarm_fill_1'))
      .renderingStrategy(SymbolRenderingStrategy.MULTIPLE_COLOR)
      .fontColor([
        $r('sys.color.ohos_id_color_activated'),
        $r('sys.color.ohos_id_color_primary_contrary')
      ]),
    label: '闹钟',
    defaultBgColor: Color.Transparent,
    hoverBgColor: $r('sys.color.ohos_id_color_hover'),
    pressBgColor: $r('sys.color.ohos_id_color_click_effect')
  },
  {
    symbolGlyph: new SymbolGlyphModifier($r('sys.symbol.worldclock_fill_2'))
      .renderingStrategy(SymbolRenderingStrategy.MULTIPLE_COLOR)
      .fontColor([
        $r('sys.color.ohos_id_color_bottom_tab_icon_off'),
        $r('sys.color.ohos_id_color_bottom_tab_icon_auxcolor_off02')
      ]),
    symbolGlyph1: new SymbolGlyphModifier($r('sys.symbol.worldclock_fill_2'))
      .renderingStrategy(SymbolRenderingStrategy.MULTIPLE_COLOR)
      .fontColor([
        $r('sys.color.ohos_id_color_activated'),
        $r('sys.color.ohos_id_color_primary_contrary')
      ]),
    label: '时钟',
    defaultBgColor: Color.Transparent,
    hoverBgColor: $r('sys.color.ohos_id_color_hover'),
    pressBgColor: $r('sys.color.ohos_id_color_click_effect')
  },
  {
    symbolGlyph: new SymbolGlyphModifier($r('sys.symbol.stopwatch_2'))
      .renderingStrategy(SymbolRenderingStrategy.MULTIPLE_COLOR)
      .fontColor([
        $r('sys.color.ohos_id_color_bottom_tab_icon_off'),
        $r('sys.color.ohos_id_color_bottom_tab_icon_auxcolor_off02')
      ]),
    symbolGlyph1: new SymbolGlyphModifier($r('sys.symbol.stopwatch_2'))
      .renderingStrategy(SymbolRenderingStrategy.MULTIPLE_COLOR)
      .fontColor([
        $r('sys.color.ohos_id_color_activated'),
        $r('sys.color.ohos_id_color_primary_contrary')
      ]),
    label: '秒表',
    defaultBgColor: Color.Transparent,
    hoverBgColor: $r('sys.color.ohos_id_color_hover'),
    pressBgColor: $r('sys.color.ohos_id_color_click_effect')
  }
];

@Entry
@Component
export struct AdaptiveMaterialExample {
  private scrollerForScroll: Scroller = new Scroller();
  private controller: HdsTabsController = new HdsTabsController();
  private menus: HdsNavigationMenuContentOptions = {
    value: [
      {
        content: {
          label: 'menu1',
          icon: $r('sys.symbol.square_and_pencil')
        }
      },
      {
        content: {
          label: 'menu2',
          icon: $r('sys.symbol.star')
        }
      },
      {
        content: {
          label: 'menu3',
          icon: $r('sys.symbol.more')
        }
      }
    ]
  };

  build() {
    HdsNavigation() {
      HdsTabs({ controller: this.controller }) {
        ForEach(MENU_CONFIG, (item: MenuItem) => {
          TabContent() {
            Stack() {
              Scroll(this.scrollerForScroll) {
                Column() {
              Image($r('app.media.scenery01')) // scenery为自定义资源，开发者需替换本地资源
                .width('100%')
                .objectFit(ImageFit.Cover)
                }
              }
              .clipContent(ContentClipMode.SAFE_AREA)
              .height('100%')
              .scrollBar(BarState.Off)
            }
          }
          .tabBar(new BottomTabBarStyle({
            normal: item.symbolGlyph,
            selected: item.symbolGlyph1
          }, item.label))
        })
      }
      .barOverlap(true)
      .vertical(false)
      .barPosition(BarPosition.End)
      .barFloatingStyle({
        barBottomMargin: 28,
        // 设置沉浸光感效果：ADAPTIVE类型表示自适应系统材质，ADAPTIVE等级表示材质生效策略由系统根据设备性能自适应决定
        systemMaterialEffect: {
          materialType: hdsMaterial.MaterialType.ADAPTIVE,
          materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE // 底部悬浮页签沉浸光感效果跟随系统策略自适应
        }
      })
    }
    .mode(NavigationMode.Stack)
    .titleBar({
      content: {
        title: {
          mainTitle: '自适应材质示例',
        },
        menu: this.menus,
      },
      style: {
        scrollEffectOpts: {
          enableScrollEffect: false,
          scrollEffectType: ScrollEffectType.GRADIENT_BLUR,
        },
        // 设置沉浸光感效果：ADAPTIVE类型表示自适应系统材质，ADAPTIVE等级表示材质生效策略由系统根据设备性能自适应决定
        systemMaterialEffect: {
          materialType: hdsMaterial.MaterialType.ADAPTIVE,
          materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE // 标题栏按钮沉浸光感效果跟随系统策略自适应
        },
      },
      avoidLayoutSafeArea: false,
      enableComponentSafeArea: false
    })
    .bindToScrollable([this.scrollerForScroll])
    .hideBackButton(false)
    .titleMode(HdsNavigationTitleMode.MINI)
    .ignoreLayoutSafeArea(
      [LayoutSafeAreaType.SYSTEM],
      [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM]
    )
  }
}