import { pdfService } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { fileIo as fs } from '@kit.CoreFileKit';

@Entry
@Component
struct PdfPageOperation {
  private pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
  private context = this.getUIContext().getHostContext() as Context;

  aboutToAppear(): void {
    hilog.info(0x0000, 'PdfPageOperation', 'Component initialized');
  }

  aboutToDisappear(): void {
    if (this.pdfDocument) {
      this.pdfDocument.releaseDocument();
      hilog.info(0x0000, 'PdfPageOperation', 'Document released on component destroy');
    }
  }

  build() {
    Column({ space: 10 }) {
      Text('PDF页面操作示例')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })

      Button('插入单个空白页')
        .width('80%')
        .onClick(async () => {
          await this.insertSingleBlankPage();
        })

      Button('插入多个空白页')
        .width('80%')
        .onClick(async () => {
          await this.insertMultipleBlankPages();
        })

      Button('跨文档页面导入')
        .width('80%')
        .onClick(async () => {
          await this.insertPagesFromDocument();
        })

      Button('删除页面')
        .width('80%')
        .onClick(async () => {
          await this.deletePages();
        })

      Button('完整流程示例')
        .width('80%')
        .onClick(async () => {
          await this.fullOperationExample();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  async insertSingleBlankPage(): Promise<void> {
    try {
      hilog.info(0x0000, 'PdfPageOperation', '=== Insert Single Blank Page ===');

      const resourceDir = this.context.resourceDir;
      const filesDir = this.context.filesDir;
      const tempDir = this.context.tempDir;

      const inputFilePath = resourceDir + '/input.pdf';
      const tempFilePath = tempDir + `/temp_single_${Math.random()}.pdf`;
      const outputFilePath = filesDir + '/output_single_blank_page.pdf';

      if (!fs.access(inputFilePath)) {
        hilog.error(0x0000, 'PdfPageOperation', 'Input file not found: %{public}s', inputFilePath);
        return;
      }

      fs.copyFileSync(inputFilePath, tempFilePath);
      hilog.info(0x0000, 'PdfPageOperation', 'File copied to temp: %{public}s', tempFilePath);

      const pdfDoc: pdfService.PdfDocument = new pdfService.PdfDocument();
      const loadResult = pdfDoc.loadDocument(tempFilePath, '');

      if (pdfService.ParseResult.PARSE_SUCCESS !== loadResult) {
        hilog.error(0x0000, 'PdfPageOperation', 'Document load failed: %{public}d', loadResult);
        pdfDoc.releaseDocument();
        return;
      }

      const pageCount = pdfDoc.getPageCount();
      hilog.info(0x0000, 'PdfPageOperation', 'Document loaded, page count: %{public}d', pageCount);

      if (pageCount === 0) {
        hilog.error(0x0000, 'PdfPageOperation', 'Document has no pages');
        pdfDoc.releaseDocument();
        return;
      }

      // 先getPage(0)获取参考页面尺寸
      const referencePage: pdfService.PdfPage = pdfDoc.getPage(0);
      const pageWidth = referencePage.getWidth();
      const pageHeight = referencePage.getHeight();
      hilog.info(0x0000, 'PdfPageOperation', 
        'Reference page size: %{public}d x %{public}d Points', pageWidth, pageHeight);

      const insertIndex = Math.min(2, pageCount);
      // 在指定索引插入空白页
      const newPage: pdfService.PdfPage = pdfDoc.insertBlankPage(insertIndex, pageWidth, pageHeight);

      if (!newPage) {
        hilog.error(0x0000, 'PdfPageOperation', 'Failed to insert blank page');
        pdfDoc.releaseDocument();
        return;
      }

      hilog.info(0x0000, 'PdfPageOperation', 
        'Blank page inserted at index %{public}d', insertIndex);

      const saveResult = pdfDoc.saveDocument(outputFilePath);

      if (saveResult) {
        hilog.info(0x0000, 'PdfPageOperation', 
          'Document saved successfully: %{public}s', outputFilePath);
      } else {
        hilog.error(0x0000, 'PdfPageOperation', 'Document save failed');
      }

      pdfDoc.releaseDocument();
      hilog.info(0x0000, 'PdfPageOperation', 'Operation completed');

    } catch (error) {
      hilog.error(0x0000, 'PdfPageOperation', 'Error: %{public}s', error.message);
    }
  }

  async insertMultipleBlankPages(): Promise<void> {
    try {
      hilog.info(0x0000, 'PdfPageOperation', '=== Insert Multiple Blank Pages ===');

      const resourceDir = this.context.resourceDir;
      const filesDir = this.context.filesDir;
      const tempDir = this.context.tempDir;

      const inputFilePath = resourceDir + '/input.pdf';
      const tempFilePath = tempDir + `/temp_multiple_${Math.random()}.pdf`;
      const outputFilePath = filesDir + '/output_multiple_blank_pages.pdf';

      if (!fs.access(inputFilePath)) {
        hilog.error(0x0000, 'PdfPageOperation', 'Input file not found');
        return;
      }

      fs.copyFileSync(inputFilePath, tempFilePath);

      const pdfDoc: pdfService.PdfDocument = new pdfService.PdfDocument();
      const loadResult = pdfDoc.loadDocument(tempFilePath, '');

      if (pdfService.ParseResult.PARSE_SUCCESS !== loadResult) {
        hilog.error(0x0000, 'PdfPageOperation', 'Document load failed');
        pdfDoc.releaseDocument();
        return;
      }

      const pageCount = pdfDoc.getPageCount();
      hilog.info(0x0000, 'PdfPageOperation', 'Page count: %{public}d', pageCount);

      const referencePage: pdfService.PdfPage = pdfDoc.getPage(0);
      const pageWidth = referencePage.getWidth();
      const pageHeight = referencePage.getHeight();

      const insertCount = 3;
      const insertIndex = Math.min(2, pageCount);

      for (let i = 0; i < insertCount; i++) {
        pdfDoc.insertBlankPage(insertIndex, pageWidth, pageHeight);
        hilog.info(0x0000, 'PdfPageOperation', 
          'Blank page %{public}d inserted at index %{public}d', i + 1, insertIndex);
      }

      const newPageCount = pdfDoc.getPageCount();
      hilog.info(0x0000, 'PdfPageOperation', 
        'New page count: %{public}d (added %{public}d pages)', newPageCount, insertCount);

      const saveResult = pdfDoc.saveDocument(outputFilePath);

      if (saveResult) {
        hilog.info(0x0000, 'PdfPageOperation', 
          'Document saved: %{public}s', outputFilePath);
      } else {
        hilog.error(0x0000, 'PdfPageOperation', 'Document save failed');
      }

      pdfDoc.releaseDocument();

    } catch (error) {
      hilog.error(0x0000, 'PdfPageOperation', 'Error: %{public}s', error.message);
    }
  }

  async insertPagesFromDocument(): Promise<void> {
    try {
      hilog.info(0x0000, 'PdfPageOperation', '=== Insert Pages From Document ===');

      const resourceDir = this.context.resourceDir;
      const filesDir = this.context.filesDir;
      const tempDir = this.context.tempDir;

      const inputFilePath1 = resourceDir + '/input.pdf';
      const inputFilePath2 = resourceDir + '/input2.pdf';
      const tempFilePath1 = tempDir + `/temp_doc1_${Math.random()}.pdf`;
      const tempFilePath2 = tempDir + `/temp_doc2_${Math.random()}.pdf`;
      const outputFilePath = filesDir + '/output_merged_pages.pdf';

      if (!fs.access(inputFilePath1) || !fs.access(inputFilePath2)) {
        hilog.error(0x0000, 'PdfPageOperation', 'Input files not found');
        return;
      }

      fs.copyFileSync(inputFilePath1, tempFilePath1);
      fs.copyFileSync(inputFilePath2, tempFilePath2);

      const targetDoc: pdfService.PdfDocument = new pdfService.PdfDocument();
      const targetLoadResult = targetDoc.loadDocument(tempFilePath1, '');

      if (pdfService.ParseResult.PARSE_SUCCESS !== targetLoadResult) {
        hilog.error(0x0000, 'PdfPageOperation', 'Target document load failed');
        targetDoc.releaseDocument();
        return;
      }

      const sourceDoc: pdfService.PdfDocument = new pdfService.PdfDocument();
      const sourceLoadResult = sourceDoc.loadDocument(tempFilePath2, '');

      if (pdfService.ParseResult.PARSE_SUCCESS !== sourceLoadResult) {
        hilog.error(0x0000, 'PdfPageOperation', 'Source document load failed');
        targetDoc.releaseDocument();
        sourceDoc.releaseDocument();
        return;
      }

      const targetPageCount = targetDoc.getPageCount();
      const sourcePageCount = sourceDoc.getPageCount();
      hilog.info(0x0000, 'PdfPageOperation', 
        'Target pages: %{public}d, Source pages: %{public}d', targetPageCount, sourcePageCount);

      const fromIndex = Math.min(1, sourcePageCount - 1);
      const pageCount = Math.min(3, sourcePageCount - fromIndex);
      const insertIndex = Math.min(0, targetPageCount - 1);

      // 跨文档导入：insertPageFromDocument(sourceDoc, fromIndex, pageCount, targetIndex)
      const insertedPage: pdfService.PdfPage = targetDoc.insertPageFromDocument(
        sourceDoc, fromIndex, pageCount, insertIndex
      );

      if (!insertedPage) {
        hilog.error(0x0000, 'PdfPageOperation', 'Failed to insert pages from document');
        targetDoc.releaseDocument();
        sourceDoc.releaseDocument();
        return;
      }

      hilog.info(0x0000, 'PdfPageOperation', 
        'Inserted %{public}d pages from source at index %{public}d', pageCount, insertIndex);

      const newPageCount = targetDoc.getPageCount();
      hilog.info(0x0000, 'PdfPageOperation', 'New page count: %{public}d', newPageCount);

      const saveResult = targetDoc.saveDocument(outputFilePath);

      if (saveResult) {
        hilog.info(0x0000, 'PdfPageOperation', 
          'Merged document saved: %{public}s', outputFilePath);
      } else {
        hilog.error(0x0000, 'PdfPageOperation', 'Document save failed');
      }

      targetDoc.releaseDocument();
      // 注意释放源文档资源
      sourceDoc.releaseDocument();

      hilog.info(0x0000, 'PdfPageOperation', 'Cross-document merge completed');

    } catch (error) {
      hilog.error(0x0000, 'PdfPageOperation', 'Error: %{public}s', error.message);
    }
  }

  async deletePages(): Promise<void> {
    try {
      hilog.info(0x0000, 'PdfPageOperation', '=== Delete Pages ===');

      const resourceDir = this.context.resourceDir;
      const filesDir = this.context.filesDir;
      const tempDir = this.context.tempDir;

      const inputFilePath = resourceDir + '/input.pdf';
      const tempFilePath = tempDir + `/temp_delete_${Math.random()}.pdf`;
      const outputFilePath = filesDir + '/output_deleted_pages.pdf';

      if (!fs.access(inputFilePath)) {
        hilog.error(0x0000, 'PdfPageOperation', 'Input file not found');
        return;
      }

      fs.copyFileSync(inputFilePath, tempFilePath);

      const pdfDoc: pdfService.PdfDocument = new pdfService.PdfDocument();
      const loadResult = pdfDoc.loadDocument(tempFilePath, '');

      if (pdfService.ParseResult.PARSE_SUCCESS !== loadResult) {
        hilog.error(0x0000, 'PdfPageOperation', 'Document load failed');
        pdfDoc.releaseDocument();
        return;
      }

      const pageCount = pdfDoc.getPageCount();
      hilog.info(0x0000, 'PdfPageOperation', 'Original page count: %{public}d', pageCount);

      if (pageCount < 4) {
        hilog.warn(0x0000, 'PdfPageOperation', 
          'Document has less than 4 pages, cannot delete 2 pages from index 2');
        pdfDoc.releaseDocument();
        return;
      }

      const deleteIndex = 2;
      const deleteCount = 2;

      // 删除页面：deletePage(index, count)
      pdfDoc.deletePage(deleteIndex, deleteCount);
      hilog.info(0x0000, 'PdfPageOperation', 
        'Deleted %{public}d pages from index %{public}d', deleteCount, deleteIndex);

      const newPageCount = pdfDoc.getPageCount();
      hilog.info(0x0000, 'PdfPageOperation', 
        'New page count: %{public}d (removed %{public}d pages)', newPageCount, deleteCount);

      const saveResult = pdfDoc.saveDocument(outputFilePath);

      if (saveResult) {
        hilog.info(0x0000, 'PdfPageOperation', 
          'Document saved: %{public}s', outputFilePath);
      } else {
        hilog.error(0x0000, 'PdfPageOperation', 'Document save failed');
      }

      pdfDoc.releaseDocument();

      hilog.info(0x0000, 'PdfPageOperation', 'Page deletion completed');

    } catch (error) {
      hilog.error(0x0000, 'PdfPageOperation', 'Error: %{public}s', error.message);
    }
  }

  async fullOperationExample(): Promise<void> {
    try {
      hilog.info(0x0000, 'PdfPageOperation', '=== Full Operation Example ===');

      const resourceDir = this.context.resourceDir;
      const filesDir = this.context.filesDir;
      const tempDir = this.context.tempDir;

      const inputFilePath1 = resourceDir + '/input.pdf';
      const inputFilePath2 = resourceDir + '/input2.pdf';
      const tempFilePath1 = tempDir + `/temp_full1_${Math.random()}.pdf`;
      const tempFilePath2 = tempDir + `/temp_full2_${Math.random()}.pdf`;
      const outputFilePath = filesDir + '/output_full_operation.pdf';

      if (!fs.access(inputFilePath1)) {
        hilog.error(0x0000, 'PdfPageOperation', 'Input file 1 not found');
        return;
      }

      fs.copyFileSync(inputFilePath1, tempFilePath1);
      hilog.info(0x0000, 'PdfPageOperation', 'Step 1: File copied to temp');

      const pdfDoc: pdfService.PdfDocument = new pdfService.PdfDocument();
      const loadResult = pdfDoc.loadDocument(tempFilePath1, '');

      if (pdfService.ParseResult.PARSE_SUCCESS !== loadResult) {
        hilog.error(0x0000, 'PdfPageOperation', 'Step 2: Document load failed');
        pdfDoc.releaseDocument();
        return;
      }

      hilog.info(0x0000, 'PdfPageOperation', 'Step 2: Document loaded successfully');

      const referencePage: pdfService.PdfPage = pdfDoc.getPage(0);
      const pageWidth = referencePage.getWidth();
      const pageHeight = referencePage.getHeight();

      // 在索引2插入2个空白页
      pdfDoc.insertBlankPage(2, pageWidth, pageHeight);
      pdfDoc.insertBlankPage(2, pageWidth, pageHeight);
      hilog.info(0x0000, 'PdfPageOperation', 
        'Step 3: Inserted 2 blank pages at index 2');

      if (fs.access(inputFilePath2)) {
        fs.copyFileSync(inputFilePath2, tempFilePath2);

        const sourceDoc: pdfService.PdfDocument = new pdfService.PdfDocument();
        const sourceLoadResult = sourceDoc.loadDocument(tempFilePath2, '');

        if (pdfService.ParseResult.PARSE_SUCCESS === sourceLoadResult) {
          const sourcePageCount = sourceDoc.getPageCount();

          if (sourcePageCount >= 3) {
            pdfDoc.insertPageFromDocument(sourceDoc, 1, 3, 0);
            hilog.info(0x0000, 'PdfPageOperation', 
              'Step 4: Imported 3 pages from source document at index 0');
          }

          sourceDoc.releaseDocument();
        } else {
          hilog.warn(0x0000, 'PdfPageOperation', 
            'Step 4: Source document load skipped');
        }
      } else {
        hilog.warn(0x0000, 'PdfPageOperation', 
          'Step 4: Source file not found, cross-document import skipped');
      }

      const pageCount = pdfDoc.getPageCount();

      if (pageCount > 5) {
        pdfDoc.deletePage(4, 2);
        hilog.info(0x0000, 'PdfPageOperation', 
          'Step 5: Deleted 2 pages from index 4');
      } else {
        hilog.warn(0x0000, 'PdfPageOperation', 
          'Step 5: Document has %{public}d pages, deletion skipped', pageCount);
      }

      const finalPageCount = pdfDoc.getPageCount();
      hilog.info(0x0000, 'PdfPageOperation', 
        'Final page count: %{public}d', finalPageCount);

      const saveResult = pdfDoc.saveDocument(outputFilePath);

      if (saveResult) {
        hilog.info(0x0000, 'PdfPageOperation', 
          'Step 6: Document saved successfully to %{public}s', outputFilePath);
      } else {
        hilog.error(0x0000, 'PdfPageOperation', 'Step 6: Document save failed');
      }

      pdfDoc.releaseDocument();
      hilog.info(0x0000, 'PdfPageOperation', 'Step 7: Document released');

      hilog.info(0x0000, 'PdfPageOperation', 
        '=== Full operation completed successfully ===');

    } catch (error) {
      hilog.error(0x0000, 'PdfPageOperation', 
        'Full operation error: %{public}s', error.message);
    }
  }
}