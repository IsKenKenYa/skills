/**
 * 通过openLink接口实现直达应用市场示例代码
 * 
 * 功能说明：
 * 1. 当目标应用已安装时，点击链接直接跳转应用
 * 2. 当目标应用未安装时，点击链接跳转应用市场下载详情页
 * 
 * 前置条件：
 * 1. 目标方应用已配置App Linking应用链接
 * 2. 目标方HarmonyOS应用已上架应用市场
 * 3. 直达应用市场链接已在AGC平台配置并生效（24-48小时）
 * 
 * API版本要求：API version 12+
 */

import { common, OpenLinkOptions } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { GlobalContext } from '../common/GlobalContext';

const DOMAIN = 0xeeee;
const TAG: string = '[AppLinkingDirectToAG]';

@Entry
@Component
struct AppLinkingDirectToAGExample {
  @State message: string = '直达应用市场示例';
  @State linkStatus: string = '点击下方按钮拉起目标应用';

  build() {
    RelativeContainer() {
      Column() {
        Text(this.message)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: '20vp' })

        Text(this.linkStatus)
          .fontSize(16)
          .fontColor(Color.Gray)
          .margin({ bottom: '20vp' })
          .textAlign(TextAlign.Center)
          .width('90%')

        // 拉起目标应用按钮
        Button('拉起目标应用（直达应用市场）', { type: ButtonType.Capsule, stateEffect: true })
          .width('80%')
          .height('50vp')
          .margin({ bottom: '12vp' })
          .onClick(() => {
            this.openTargetAppWithDirectLink();
          })

        // 使用path精确匹配规则按钮
        Button('使用path精确匹配', { type: ButtonType.Capsule, stateEffect: true })
          .width('80%')
          .height('50vp')
          .margin({ bottom: '12vp' })
          .onClick(() => {
            this.openLinkWithPathMatch();
          })

        // 使用pathRegex匹配规则按钮
        Button('使用pathRegex匹配', { type: ButtonType.Capsule, stateEffect: true })
          .width('80%')
          .height('50vp')
          .margin({ bottom: '12vp' })
          .onClick(() => {
            this.openLinkWithPathRegexMatch();
          })

        // 错误处理示例按钮
        Button('错误处理示例', { type: ButtonType.Capsule, stateEffect: true })
          .width('80%')
          .height('50vp')
          .margin({ bottom: '12vp' })
          .onClick(() => {
            this.errorHandlingExample();
          })

        // 验证链接配置按钮
        Button('验证链接配置', { type: ButtonType.Capsule, stateEffect: true })
          .width('80%')
          .height('50vp')
          .margin({ bottom: '12vp' })
          .onClick(() => {
            this.verifyLinkConfiguration();
          })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    }
    .height('100%')
    .width('100%')
  }

  /**
   * 通过直达应用市场链接拉起目标应用
   */
  private openTargetAppWithDirectLink(): void {
    try {
      // 获取应用上下文
      let context: common.UIAbilityContext = GlobalContext.getContext();

      // 配置直达应用市场链接URL
      // 注意：该链接必须在AGC平台配置直达应用市场能力，并等待24-48小时生效
      let link: string = 'https://www.example.com/product?pageName=productDetail';

      // 配置OpenLinkOptions参数
      // appLinkingOnly设置为false，以App Linking优先的方式打开应用
      let openLinkOptions: OpenLinkOptions = {
        appLinkingOnly: false,
        parameters: {
          'source': 'direct-to-appgallery',
          'timestamp': Date.now()
        }
      };

      this.linkStatus = '正在拉起目标应用...';

      // 调用openLink接口
      context.openLink(link, openLinkOptions)
        .then(() => {
          hilog.info(DOMAIN, TAG, 'Succeeded in opening link.');
          this.linkStatus = '拉起成功';
        })
        .catch((error: BusinessError) => {
          hilog.error(DOMAIN, TAG, `Failed to open link, code: ${error.code}, message: ${error.message}`);
          this.linkStatus = `拉起失败: ${error.message}`;
          this.handleOpenLinkError(error);
        });
    } catch (error) {
      // 处理参数校验异常
      let code = (error as BusinessError).code;
      let message = (error as BusinessError).message;
      hilog.error(DOMAIN, TAG, `Parameter validation failed, code: ${code}, message: ${message}`);
      this.linkStatus = `参数校验失败: ${message}`;
    }
  }

  /**
   * 使用path精确匹配规则
   */
  private openLinkWithPathMatch(): void {
    try {
      let context: common.UIAbilityContext = GlobalContext.getContext();

      // path精确匹配示例：精确匹配特定路径
      let link: string = 'https://www.example.com/product/detail';

      let openLinkOptions: OpenLinkOptions = {
        appLinkingOnly: false
      };

      this.linkStatus = '使用path精确匹配规则...';

      context.openLink(link, openLinkOptions)
        .then(() => {
          hilog.info(DOMAIN, TAG, 'Path match succeeded.');
          this.linkStatus = 'path匹配拉起成功';
        })
        .catch((error: BusinessError) => {
          hilog.error(DOMAIN, TAG, `Path match failed: ${error.message}`);
          this.linkStatus = `path匹配失败: ${error.message}`;
        });
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Exception: ${(error as BusinessError).message}`);
    }
  }

  /**
   * 使用pathRegex正则表达式匹配规则
   */
  private openLinkWithPathRegexMatch(): void {
    try {
      let context: common.UIAbilityContext = GlobalContext.getContext();

      // pathRegex正则匹配示例：匹配多个路径
      let link: string = 'https://www.example.com/category/electronics/page1';

      let openLinkOptions: OpenLinkOptions = {
        appLinkingOnly: false
      };

      this.linkStatus = '使用pathRegex正则匹配规则...';

      context.openLink(link, openLinkOptions)
        .then(() => {
          hilog.info(DOMAIN, TAG, 'PathRegex match succeeded.');
          this.linkStatus = 'pathRegex匹配拉起成功';
        })
        .catch((error: BusinessError) => {
          hilog.error(DOMAIN, TAG, `PathRegex match failed: ${error.message}`);
          this.linkStatus = `pathRegex匹配失败: ${error.message}`;
        });
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Exception: ${(error as BusinessError).message}`);
    }
  }

  /**
   * 错误处理示例
   */
  private errorHandlingExample(): void {
    try {
      let context: common.UIAbilityContext = GlobalContext.getContext();

      // 使用无效的链接格式进行测试
      let invalidLink: string = 'invalid-link-format';

      let openLinkOptions: OpenLinkOptions = {
        appLinkingOnly: false
      };

      this.linkStatus = '测试错误处理...';

      context.openLink(invalidLink, openLinkOptions)
        .then(() => {
          hilog.info(DOMAIN, TAG, 'Unexpected success.');
          this.linkStatus = '意外成功';
        })
        .catch((error: BusinessError) => {
          // 根据错误码进行详细处理
          this.handleOpenLinkError(error);
        });
    } catch (error) {
      // 捕获参数校验异常
      let err = error as BusinessError;
      this.linkStatus = `参数异常: code=${err.code}, message=${err.message}`;
      hilog.error(DOMAIN, TAG, `Parameter error caught: ${err.message}`);
    }
  }

  /**
   * 验证链接配置是否生效
   */
  private verifyLinkConfiguration(): void {
    this.linkStatus = '请在AGC平台验证链接配置：\n' +
      '1. 登录AppGallery Connect\n' +
      '2. 进入"增长 > App Linking > 应用链接"\n' +
      '3. 检查"是否配置直达应用市场"是否显示"是"\n' +
      '4. 等待24-48小时生效';
    hilog.info(DOMAIN, TAG, 'Link configuration verification guide provided.');
  }

  /**
   * 处理openLink错误
   */
  private handleOpenLinkError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        this.linkStatus = '权限不足：应用没有调用openLink接口的权限';
        hilog.error(DOMAIN, TAG, 'Permission denied.');
        break;

      case 401:
        this.linkStatus = '参数错误：link参数格式不正确';
        hilog.error(DOMAIN, TAG, 'Parameter error: invalid link format.');
        break;

      case 16000001:
        this.linkStatus = '目标应用不存在：应用未安装或未上架应用市场';
        hilog.error(DOMAIN, TAG, 'Target ability does not exist.');
        break;

      case 16000019:
        this.linkStatus = '无匹配应用：尝试以浏览器方式打开';
        hilog.error(DOMAIN, TAG, 'No matching ability found, fallback to browser.');
        break;

      case 16000053:
        this.linkStatus = '应用不在UI顶层';
        hilog.error(DOMAIN, TAG, 'Ability not on top of UI.');
        break;

      case 16200001:
        this.linkStatus = '调用方已释放';
        hilog.error(DOMAIN, TAG, 'Caller has been released.');
        break;

      default:
        this.linkStatus = `未知错误: code=${error.code}, message=${error.message}`;
        hilog.error(DOMAIN, TAG, `Unknown error: ${error.message}`);
    }
  }
}
