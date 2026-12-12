import { pdfService, PdfView, pdfViewManager } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

@Entry
@Component
struct PdfSearchExample {
  private controller: pdfViewManager.PdfController = new pdfViewManager.PdfController();
  private context = this.getUIContext().getHostContext() as Context;
  private loadResult: pdfService.ParseResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;
  private searchIndex = 0;
  private charCount = 0;
  private keyword = '';

  aboutToAppear(): void {
    let filePath = this.context.resourceDir + '/input.pdf';
    (async () => {
      try {
        this.loadResult = await this.controller.loadDocument(filePath);
        if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
          hilog.info(0x0000, 'PdfPage', 'Document loaded successfully');
        } else {
          hilog.error(0x0000, 'PdfPage', 'Document load failed: %{public}s', this.loadResult + '');
        }
      } catch (error) {
        hilog.error(0x0000, 'PdfPage', 'Load error: %{public}s', error.message);
      }
    })()
  }

  aboutToDisappear(): void {
    if (this.controller) {
      this.controller.releaseDocument();
    }
  }

  build() {
    Column() {
      Scroll() {
        Row() {
          TextInput({ placeholder: '输入搜索关键字' })
            .width(200)
            .onChange((value: string) => {
              this.keyword = value;
            })

          Button('searchKey').onClick(async () => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              if (!this.keyword || this.keyword.length === 0) {
                hilog.warn(0x0000, 'PdfPage', 'Keyword is empty');
                return;
              }
              try {
                // searchKey搜索关键字（英文字符不区分大小写），回调返回匹配总数
                this.controller.searchKey(this.keyword, (index: number) => {
                  if (index === 0) {
                    // 搜索无结果：回调返回0，不执行跳转
                    hilog.warn(0x0000, 'PdfPage', 'No matching results found');
                  } else {
                    this.charCount = index; // 匹配总数
                    this.searchIndex = 0;
                    hilog.info(0x0000, 'PdfPage', 'Found %{public}s matches', index + '');
                  }
                })
              } catch (error) {
                hilog.error(0x0000, 'PdfPage', 'Search error: %{public}s', error.message);
              }
            } else {
              hilog.error(0x0000, 'PdfPage', 'Document not loaded successfully');
            }
          })
          .width(100)

          Button('上一个').onClick(async () => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              if (this.charCount === 0) {
                hilog.warn(0x0000, 'PdfPage', 'No search results');
                return;
              }
              if (this.searchIndex > 0) {
                // setSearchIndex跳转到指定搜索结果（自动跳转）
                this.controller.setSearchIndex(--this.searchIndex);
                hilog.info(0x0000, 'PdfPage', 'Jump to result %{public}s', this.searchIndex + '');
              } else {
                hilog.warn(0x0000, 'PdfPage', 'Already at first result');
              }
            }
          })
          .width(100)

          Button('下一个').onClick(async () => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              if (this.charCount === 0) {
                hilog.warn(0x0000, 'PdfPage', 'No search results');
                return;
              }
              if (this.searchIndex < this.charCount - 1) {
                // setSearchIndex跳转到指定搜索结果（自动跳转）
                this.controller.setSearchIndex(++this.searchIndex);
                hilog.info(0x0000, 'PdfPage', 'Jump to result %{public}s', this.searchIndex + '');
              } else {
                hilog.warn(0x0000, 'PdfPage', 'Already at last result');
              }
            }
          })
          .width(100)

          Button('getSearchIndex').onClick(async () => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              try {
                // getSearchIndex获取当前搜索结果索引
                let curSearchIndex = this.controller.getSearchIndex();
                hilog.info(0x0000, 'PdfPage', 'Current search index: %{public}s', curSearchIndex + '');
              } catch (error) {
                hilog.error(0x0000, 'PdfPage', 'Get index error: %{public}s', error.message);
              }
            }
          })
          .width(150)

          Button('clearSearch').onClick(async () => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              try {
                // clearSearch清除搜索高亮（等价于搜索空字符串）
                this.controller.clearSearch();
                this.searchIndex = 0;
                this.charCount = 0;
                hilog.info(0x0000, 'PdfPage', 'Search results cleared');
              } catch (error) {
                hilog.error(0x0000, 'PdfPage', 'Clear error: %{public}s', error.message);
              }
            }
          })
          .width(150)
        }
      }
      .scrollable(ScrollDirection.Horizontal)

      Text('匹配总数: ' + this.charCount + '  当前索引: ' + this.searchIndex)
        .margin(10)

      PdfView({
        controller: this.controller,
        pageFit: pdfService.PageFit.FIT_WIDTH,
        showScroll: true
      })
        .id('pdfview_app_view')
        .layoutWeight(1);
    }
  }
}
