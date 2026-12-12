import {
  DocType,
  DocumentScanner,
  DocumentScannerConfig,
  SaveOption,
  FilterId,
  ShootingMode
} from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG: string = 'DocDemoPage';
const DOMAIN: number = 0x0001;
const SYS_CAP_DOC_SCAN: string = 'SystemCapability.AI.Component.DocScan';

@Component
export struct DocDemoPage {
  @State docImageUris: string[] = [];
  @State resultInfo: string = '';
  @State isCapSupported: boolean = false;
  @State hasResult: boolean = false;
  @Consume('pathStack') pathStack: NavPathStack;
  private docScanConfig: DocumentScannerConfig = new DocumentScannerConfig();

  aboutToAppear(): void {
    try {
      // 检查文档扫描整体能力（SDK 不提供查询表格检测子能力的接口）
      this.isCapSupported = canIUse(SYS_CAP_DOC_SCAN);
      hilog.info(DOMAIN, TAG, `canIUse(${SYS_CAP_DOC_SCAN}): ${this.isCapSupported}`);

      // 配置支持的文档类型：包含文档与表格，由控件根据设备能力自行处理
      this.docScanConfig.supportType = [DocType.DOC, DocType.SHEET];
      this.docScanConfig.isGallerySupported = true; // 支持从图库选择
      this.docScanConfig.editTabs = []; // 使用默认编辑功能（旋转、删除、重拍）
      this.docScanConfig.maxShotCount = 3; // 最大拍摄张数
      this.docScanConfig.defaultFilterId = FilterId.ORIGINAL; // 默认滤镜为原图
      this.docScanConfig.defaultShootingMode = ShootingMode.MANUAL; // 默认手动拍摄
      this.docScanConfig.isShareable = true; // 支持分享
      this.docScanConfig.originalUris = []; // 初始图片URI列表
      this.docScanConfig.saveOptions = [SaveOption.JPG, SaveOption.PDF]; // 保存格式

      this.resultInfo = this.isCapSupported
        ? '文档扫描能力可用，已配置文档+表格模式，点击控件开始拍摄'
        : '当前设备不支持文档扫描能力(SystemCapability.AI.Component.DocScan)';
      hilog.info(DOMAIN, TAG, 'DocumentScannerConfig 初始化完成');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `初始化异常: ${err.code}, ${err.message}`);
      this.resultInfo = `初始化异常: ${err.message}`;
    }
  }

  private handleResult(code: number, saveType: SaveOption, uris: string[]): void {
    hilog.info(DOMAIN, TAG, `result code: ${code}, saveType: ${saveType}, uriCount: ${uris.length}`);

    switch (code) {
      case -1: // 用户取消
        hilog.info(DOMAIN, TAG, '用户取消扫描');
        this.resultInfo = '用户已取消扫描';
        this.hasResult = false;
        this.pathStack.pop();
        break;
      case 200: // 扫描成功
        hilog.info(DOMAIN, TAG, '扫描成功');
        if (uris && uris.length > 0) {
          this.docImageUris = uris;
          this.hasResult = true;
          let saveTypeName: string = '';
          // 根据保存类型处理
          switch (saveType) {
            case SaveOption.JPG:
              saveTypeName = 'JPEG';
              break;
            case SaveOption.PDF:
              saveTypeName = 'PDF';
              break;
            case SaveOption.EXCEL:
              saveTypeName = 'Excel';
              break;
            default:
              saveTypeName = `未知(${saveType})`;
              break;
          }
          this.resultInfo = `扫描成功，共 ${uris.length} 张文档，保存格式: ${saveTypeName}`;
          uris.forEach((uri: string, index: number) => {
            hilog.info(DOMAIN, TAG, `Document ${index + 1}: ${uri}`);
          });
        } else {
          hilog.warn(DOMAIN, TAG, '扫描成功但未返回URI');
          this.resultInfo = '扫描成功但未返回文档URI';
          this.hasResult = false;
        }
        break;
      case 1008601001: // URI无效
        hilog.error(DOMAIN, TAG, 'URI无效错误');
        this.resultInfo = '扫描失败: 提供的URI无效，请检查图片规格';
        this.hasResult = false;
        break;
      default:
        hilog.error(DOMAIN, TAG, `未知错误码: ${code}`);
        this.resultInfo = `扫描失败: 未知错误码 ${code}`;
        this.hasResult = false;
        break;
    }
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Top }) {
        // 展示文档扫描结果
        if (this.hasResult && this.docImageUris.length > 0) {
          List() {
            ForEach(this.docImageUris, (uri: string) => {
              ListItem() {
                Image(uri)
                  .objectFit(ImageFit.Contain)
                  .width(100)
                  .height(100)
              }
            }, (uri: string) => uri)
          }
          .listDirection(Axis.Vertical)
          .alignListItem(ListItemAlign.Center)
          .margin({ top: 50 })
          .width('80%')
          .height('30%')
        }

        Text(this.resultInfo)
          .fontSize(14)
          .fontColor(Color.Black)
          .margin({ top: 10 })
          .width('90%')
          .textAlign(TextAlign.Center)

        // 文档扫描控件
        DocumentScanner({
          scannerConfig: this.docScanConfig,
          onResult: (code: number, saveType: SaveOption, uris: string[]) => {
            this.handleResult(code, saveType, uris);
          }
        })
          .size({ width: '100%', height: '100%' })
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .hideTitleBar(true)
  }
}
