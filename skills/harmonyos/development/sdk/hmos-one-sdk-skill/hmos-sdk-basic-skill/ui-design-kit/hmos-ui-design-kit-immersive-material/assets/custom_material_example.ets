// 自定义材质示例：为底部页签和标题栏的按钮设置沉浸光感效果，根据设备支持的材质能力自定义动态切换显示效果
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
export struct CustomMaterialExample {
  private scrollerForScroll: Scroller = new Scroller();
  private controller: HdsTabsController = new HdsTabsController();
  @State customMaterialLevel: hdsMaterial.MaterialLevel = hdsMaterial.MaterialLevel.EXQUISITE;
  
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

  aboutToAppear(): void {
    try {
      // 获取系统支持的材质类型，用于根据设备能力选择合适的材质等级
      let materialTypes: Array<hdsMaterial.MaterialType> = hdsMaterial.getSystemMaterialTypes();
      console.info('支持的材质类型:', materialTypes);
      
      if (materialTypes.indexOf(hdsMaterial.MaterialType.IMMERSIVE) < 0) {
        console.warn('设备不支持IMMERSIVE材质类型，降级使用SMOOTH效果');
        // 当前设备不支持IMMERSIVE材质类型，则使用SMOOTH效果以优化性能，降低卡顿和发热风险
        this.customMaterialLevel = hdsMaterial.MaterialLevel.SMOOTH;
      } else {
        console.info('设备支持IMMERSIVE材质类型，使用EXQUISITE效果');
        this.customMaterialLevel = hdsMaterial.MaterialLevel.EXQUISITE;
      }
    } catch (error) {
      console.error('材质类型查询失败:', error);
      this.customMaterialLevel = hdsMaterial.MaterialLevel.ADAPTIVE;
    }
  }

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
        systemMaterialEffect: {
          materialType: hdsMaterial.MaterialType.ADAPTIVE,
          materialLevel: this.customMaterialLevel // 底部悬浮页签自定义沉浸光感材质效果
        }
      })
    }
    .mode(NavigationMode.Stack)
    .titleBar({
      content: {
        title: {
          mainTitle: '自定义材质示例',
        },
        menu: this.menus,
      },
      style: {
        scrollEffectOpts: {
          enableScrollEffect: false,
          scrollEffectType: ScrollEffectType.GRADIENT_BLUR,
        },
        systemMaterialEffect: {
          materialType: hdsMaterial.MaterialType.ADAPTIVE,
          materialLevel: this.customMaterialLevel // 标题栏按钮自定义沉浸光感材质效果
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