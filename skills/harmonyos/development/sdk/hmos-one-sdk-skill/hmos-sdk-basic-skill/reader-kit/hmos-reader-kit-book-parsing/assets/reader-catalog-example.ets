import { common } from '@kit.AbilityKit';
import { bookParser } from '@kit.ReaderKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct ReaderCatalogExample {
  private defaultHandler: bookParser.BookParserHandler | null = null;
  @State catalogItemList: bookParser.CatalogItem[] = [];
  @State bookInfo: bookParser.BookInfo | null = null;
  @State spineList: bookParser.SpineItem[] = [];
  @State isLoading: boolean = true;
  @State errorMessage: string = '';

  aboutToAppear(): void {
    this.initBookParser();
  }

  private async initBookParser() {
    try {
      let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      let path: string = `${context.filesDir}/abc.epub`;
      
      hilog.info(0x0000, 'ReaderCatalog', `Init book parser with path: ${path}`);
      
      // getDefaultHandler初始化BookParserHandler（禁止并发调用同一文件路径）
      this.defaultHandler = await bookParser.getDefaultHandler(path);
      
      if (this.defaultHandler) {
        // getBookInfo同步获取书籍基本信息
        this.bookInfo = this.defaultHandler.getBookInfo();
        // getCatalogList获取目录节点列表（CatalogItem[]）
        this.catalogItemList = this.defaultHandler.getCatalogList();
        // getSpineList获取书脊内容列表（SpineItem[]），用于资源索引和定位
        this.spineList = this.defaultHandler.getSpineList();
        
        hilog.info(0x0000, 'ReaderCatalog', `Book info: ${JSON.stringify(this.bookInfo)}`);
        hilog.info(0x0000, 'ReaderCatalog', `Catalog count: ${this.catalogItemList.length}`);
        hilog.info(0x0000, 'ReaderCatalog', `Spine count: ${this.spineList.length}`);
        
        this.isLoading = false;
      }
    } catch (error) {
      let err = error as BusinessError;
      this.errorMessage = `Init failed: Code ${err.code}, Message ${err.message}`;
      hilog.error(0x0000, 'ReaderCatalog', this.errorMessage);
      this.isLoading = false;
      
      this.handleInitError(err.code);
    }
  }

  private handleInitError(errorCode: number) {
    switch (errorCode) {
      case 401:
        this.errorMessage = '参数错误，请检查书籍文件路径';
        break;
      case 1017010003:
        this.errorMessage = '书籍格式不支持，仅支持EPUB/MOBI/AZW/AZW3/TXT格式';
        break;
      case 1017010004:
        this.errorMessage = '书籍文件不存在，请先导入书籍文件';
        break;
      case 1017000999:
        this.errorMessage = '书籍解析失败，请检查书籍文件完整性';
        break;
      default:
        this.errorMessage = `未知错误: ${errorCode}`;
    }
  }

  // 章节跳转：通过getDomPosByCatalogHref获取domPos，配合getSpineList匹配SpineItem
  private jumpToCatalogItem(catalogItem: bookParser.CatalogItem) {
    try {
      // getDomPosByCatalogHref获取章节跳转位置(domPos)
      let domPos = this.getDomPos(catalogItem);
      // 根据catalogItem.resourceFile匹配对应的SpineItem
      let spineItem = this.getResourceItemByCatalog(catalogItem);
      
      hilog.info(0x0000, 'ReaderCatalog', 
        `Jump to catalog: ${catalogItem.catalogName}, domPos: ${domPos}, spineIndex: ${spineItem.index}`);
      
      AlertDialog.show({
        title: '章节跳转',
        message: `即将跳转到: ${catalogItem.catalogName}\n位置: ${domPos}\n资源索引: ${spineItem.index}`,
        buttons: [{ text: '确定', action: () => {} }]
      });
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'ReaderCatalog', 
        `Jump failed: Code ${err.code}, Message ${err.message}`);
    }
  }

  // 通过getDomPosByCatalogHref获取章节的domPos位置信息
  private getDomPos(catalogItem: bookParser.CatalogItem): string {
    try {
      if (!this.defaultHandler) {
        hilog.error(0x0000, 'ReaderCatalog', 'BookParserHandler is not initialized');
        return '';
      }
      
      let href = catalogItem.href || '';
      // getDomPosByCatalogHref根据目录href获取章节内位置标识domPos
      let domPos: string = this.defaultHandler.getDomPosByCatalogHref(href);
      
      hilog.info(0x0000, 'ReaderCatalog', `Get domPos for href: ${href}, result: ${domPos}`);
      return domPos;
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'ReaderCatalog', 
        `GetDomPos failed: Code ${err.code}, Message ${err.message}`);
      return '';
    }
  }

  // 根据CatalogItem.resourceFile匹配对应的SpineItem（CatalogItem与SpineItem并非一一对应）
  private getResourceItemByCatalog(catalogItem: bookParser.CatalogItem): bookParser.SpineItem {
    try {
      if (!this.defaultHandler) {
        hilog.error(0x0000, 'ReaderCatalog', 'BookParserHandler is not initialized');
        return { idRef: '', index: 0, href: '', properties: '' };
      }
      
      // CatalogItem.resourceFile是不带锚点的相对路径，SpineItem.href是完整资源路径
      let resourceFile = catalogItem.resourceFile || '';
      let spineList = this.defaultHandler.getSpineList();
      
      hilog.info(0x0000, 'ReaderCatalog', 
        `Find spine item for resourceFile: ${resourceFile}`);
      
      let resourceItemArr = spineList.filter(item => item.href === resourceFile);
      
      if (resourceItemArr.length > 0) {
        hilog.info(0x0000, 'ReaderCatalog', 
          `Found spine item: ${JSON.stringify(resourceItemArr[0])}`);
        return resourceItemArr[0];
      } else if (spineList.length > 0) {
        // 匹配失败时默认返回第一个SpineItem
        hilog.warn(0x0000, 'ReaderCatalog', 
          `No matching spine item, use first item: ${JSON.stringify(spineList[0])}`);
        return spineList[0];
      }
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'ReaderCatalog', 
        `GetSpineList failed: Code ${err.code}, Message ${err.message}`);
    }
    
    return { idRef: '', index: 0, href: '', properties: '' };
  }

  build() {
    Column() {
      if (this.isLoading) {
        LoadingProgress()
          .width(50)
          .height(50)
          .color(Color.Blue)
        Text('正在解析书籍...')
          .fontSize(16)
          .margin({ top: 10 })
      } else if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(16)
          .fontColor(Color.Red)
          .textAlign(TextAlign.Center)
          .padding(20)
        
        Button('重新加载')
          .onClick(() => {
            this.isLoading = true;
            this.errorMessage = '';
            this.initBookParser();
          })
          .margin({ top: 10 })
      } else {
        if (this.bookInfo) {
          Column() {
            Text(`书籍名称: ${this.bookInfo.bookTitle}`)
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
            if (this.bookInfo.bookCreator) {
              Text(`作者: ${this.bookInfo.bookCreator}`)
                .fontSize(14)
                .margin({ top: 5 })
            }
            Text(`格式: ${this.bookInfo.bookType || 'Unknown'}`)
              .fontSize(14)
              .margin({ top: 5 })
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#F0F0F0')
        }
        
        Divider()
        
        Text(`目录列表 (${this.catalogItemList.length}个章节)`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .padding(10)
        
        List() {
          ForEach(this.catalogItemList, (item: bookParser.CatalogItem) => {
            ListItem() {
              Column() {
                Row() {
                  Text('·')
                    .fontSize(14)
                    .width(10)
                  Text(item.catalogName)
                    .fontSize(14)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .padding({ top: 8, bottom: 8 })
                    .maxLines(2)
                    .layoutWeight(1)
                  if (item.catalogLevel) {
                    Text(`Level ${item.catalogLevel}`)
                      .fontSize(12)
                      .fontColor('#666666')
                  }
                }
                .width('100%')
                .height(48)
                .justifyContent(FlexAlign.Start)
                .alignItems(VerticalAlign.Center)
                Divider()
              }
              // 根据catalogLevel计算缩进实现层级展示（catalogLevel从0开始，第1级为0，第2级为1）
              .padding({
                left: item.catalogLevel ? item.catalogLevel * 26 + 10 : 10,
                right: 10,
                top: 6,
                bottom: 6
              })
              .onClick(() => {
                this.jumpToCatalogItem(item);
              })
            }
          }, (item: bookParser.CatalogItem) => item.catalogId.toString())
        }
        .scrollBar(BarState.Auto)
        .width('100%')
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }
}