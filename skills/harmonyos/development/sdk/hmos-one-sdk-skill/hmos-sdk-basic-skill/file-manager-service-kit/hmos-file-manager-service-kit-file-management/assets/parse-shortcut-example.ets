import { fileManagerService } from '@kit.FileManagerServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { ShortcutErrorHandler, FallbackHandler } from './error_handling';

/**
 * 完整的文件快捷方式解析示例
 * 本示例演示如何在实际应用中使用 parseShortcut API
 */
@Entry
@Component
struct ShortcutParserPage {
  @State targetUri: string = '';
  @State errorMessage: string = '';
  @State isLoading: boolean = false;
  @State shortcutList: Array<{linkUri: string, targetUri?: string, error?: string}> = [];

  /**
   * 解析单个快捷方式文件
   */
  async parseSingleShortcut() {
    // 示例：快捷方式文件URI（实际应用中应通过FilePicker获取）
    const linkUri = "file://docs/storage/Users/currentUser/Documents/1.jpg.hlink";
    
    this.isLoading = true;
    this.errorMessage = '';
    this.targetUri = '';

    try {
      // 参数校验
      if (!linkUri || !linkUri.endsWith('.hlink')) {
        throw new Error('无效的快捷方式文件URI');
      }

      // 调用API解析快捷方式
      const result = await fileManagerService.parseShortcut(linkUri);
      this.targetUri = result;
      
      console.info('[ShortcutParserPage] 解析成功: ' + result);
      this.showSuccessMessage('快捷方式解析成功');

    } catch (err) {
      const error: BusinessError = err as BusinessError;
      this.errorMessage = ShortcutErrorHandler.handleError(error);
      console.error(ShortcutErrorHandler.formatErrorForLog(error, 'parseSingleShortcut'));

      // 根据错误类型执行降级处理
      if (ShortcutErrorHandler.isPermissionError(error)) {
        FallbackHandler.suggestUseFilePicker();
      } else if (ShortcutErrorHandler.isFileNotFoundError(error)) {
        FallbackHandler.guideUserToRecreateShortcut();
      } else {
        FallbackHandler.finalFallback(error);
      }
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 批量解析快捷方式文件
   */
  async parseMultipleShortcuts() {
    // 示例：多个快捷方式文件URI
    const linkUris = [
      "file://docs/storage/Users/currentUser/Documents/1.jpg.hlink",
      "file://docs/storage/Users/currentUser/Documents/2.png.hlink",
      "file://docs/storage/Users/currentUser/Documents/3.pdf.hlink"
    ];

    this.isLoading = true;
    this.shortcutList = [];

    for (const linkUri of linkUris) {
      try {
        // 校验文件格式
        if (!linkUri.endsWith('.hlink')) {
          this.shortcutList.push({
            linkUri: linkUri,
            error: '文件格式错误：不是快捷方式文件'
          });
          continue;
        }

        // 解析快捷方式
        const targetUri = await fileManagerService.parseShortcut(linkUri);
        this.shortcutList.push({
          linkUri: linkUri,
          targetUri: targetUri
        });

        console.info('[ShortcutParserPage] 批量解析成功: ' + linkUri + ' -> ' + targetUri);

      } catch (err) {
        const error: BusinessError = err as BusinessError;
        this.shortcutList.push({
          linkUri: linkUri,
          error: `错误码: ${error.code}, 信息: ${error.message}`
        });
        console.error(ShortcutErrorHandler.formatErrorForLog(error, 'parseMultipleShortcuts'));
      }
    }

    this.isLoading = false;
    this.showSuccessMessage(`批量解析完成，成功: ${this.shortcutList.filter(item => item.targetUri).length}/${linkUris.length}`);
  }

  /**
   * 安全解析快捷方式（带超时控制）
   */
  async safeParseWithTimeout(linkUri: string, timeoutMs: number = 5000): Promise<string | null> {
    try {
      // 创建超时Promise
      const timeoutPromise = new Promise<string>((_, reject) => {
        setTimeout(() => {
          reject(new Error('解析超时'));
        }, timeoutMs);
      });

      // 竞速执行
      const result = await Promise.race([
        fileManagerService.parseShortcut(linkUri),
        timeoutPromise
      ]);

      return result;
    } catch (err) {
      const error = err as Error;
      console.error('[ShortcutParserPage] 安全解析失败: ' + error.message);
      return null;
    }
  }

  /**
   * 显示成功消息
   */
  private showSuccessMessage(message: string) {
    // 实际应用中可以使用弹窗或Toast提示
    console.info('[Success] ' + message);
  }

  build() {
    Column() {
      // 标题
      Text('快捷方式解析示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 });

      // 单个解析按钮
      Button('解析单个快捷方式')
        .width('80%')
        .margin({ bottom: 10 })
        .enabled(!this.isLoading)
        .onClick(() => {
          this.parseSingleShortcut();
        });

      // 批量解析按钮
      Button('批量解析快捷方式')
        .width('80%')
        .margin({ bottom: 20 })
        .enabled(!this.isLoading)
        .onClick(() => {
          this.parseMultipleShortcuts();
        });

      // 加载指示器
      if (this.isLoading) {
        LoadingProgress()
          .width(50)
          .height(50)
          .margin({ bottom: 20 });
      }

      // 显示解析结果
      if (this.targetUri) {
        Text('解析结果：')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 5 });
        
        Text(this.targetUri)
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 20 })
          .wordBreak(WordBreak.BREAK_ALL);
      }

      // 显示错误信息
      if (this.errorMessage) {
        Text('错误信息：')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FF0000')
          .margin({ bottom: 5 });
        
        Text(this.errorMessage)
          .fontSize(14)
          .fontColor('#FF0000')
          .margin({ bottom: 20 })
          .wordBreak(WordBreak.BREAK_ALL);
      }

      // 显示批量解析结果
      if (this.shortcutList.length > 0) {
        Text('批量解析结果：')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 10 });

        List() {
          ForEach(this.shortcutList, (item: {linkUri: string, targetUri?: string, error?: string}) => {
            ListItem() {
              Column() {
                Text(item.linkUri)
                  .fontSize(12)
                  .fontColor('#666666');
                
                if (item.targetUri) {
                  Text('→ ' + item.targetUri)
                    .fontSize(12)
                    .fontColor('#00AA00');
                }
                
                if (item.error) {
                  Text('✗ ' + item.error)
                    .fontSize(12)
                    .fontColor('#FF0000');
                }
              }
              .padding(10)
              .backgroundColor('#F5F5F5')
              .borderRadius(5)
              .margin({ bottom: 5 });
            }
          });
        }
        .width('90%')
        .height(300);
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .padding(20);
  }
}

/**
 * 工具类：快捷方式解析器
 */
export class ShortcutParserUtil {
  /**
   * 解析快捷方式并执行操作
   * @param linkUri 快捷方式URI
   * @param onSuccess 成功回调
   * @param onError 失败回调
   */
  static async parseAndExecute(
    linkUri: string,
    onSuccess: (targetUri: string) => void,
    onError: (error: BusinessError) => void
  ): Promise<void> {
    try {
      // 参数校验
      if (!linkUri || !linkUri.endsWith('.hlink')) {
        throw new Error('无效的快捷方式文件URI');
      }

      // 解析快捷方式
      const targetUri = await fileManagerService.parseShortcut(linkUri);
      
      // 执行成功回调
      onSuccess(targetUri);

    } catch (err) {
      const error: BusinessError = err as BusinessError;
      onError(error);
    }
  }

  /**
   * 解析快捷方式并读取文件内容（示例）
   * @param linkUri 快捷方式URI
   * @returns Promise<ArrayBuffer> 文件内容
   */
  static async parseAndReadFile(linkUri: string): Promise<ArrayBuffer | null> {
    try {
      // 解析快捷方式
      const targetUri = await fileManagerService.parseShortcut(linkUri);
      console.info('[ShortcutParserUtil] 解析成功，准备读取文件: ' + targetUri);

      // 读取文件内容（示例，实际需要根据文件类型和权限处理）
      // 注意：读取原文件可能需要额外的权限
      // const file = await fs.open(targetUri, fs.OpenMode.READ_ONLY);
      // const content = await fs.read(file.fd);
      // await fs.close(file.fd);
      // return content;

      console.warn('[ShortcutParserUtil] 读取文件功能需要根据实际需求实现');
      return null;

    } catch (err) {
      const error: BusinessError = err as BusinessError;
      console.error(ShortcutErrorHandler.formatErrorForLog(error, 'parseAndReadFile'));
      return null;
    }
  }

  /**
   * 检查快捷方式是否有效
   * @param linkUri 快捷方式URI
   * @returns Promise<boolean> 是否有效
   */
  static async isValidShortcut(linkUri: string): Promise<boolean> {
    try {
      if (!linkUri || !linkUri.endsWith('.hlink')) {
        return false;
      }

      const targetUri = await fileManagerService.parseShortcut(linkUri);
      return !!targetUri;

    } catch (err) {
      console.warn('[ShortcutParserUtil] 快捷方式无效');
      return false;
    }
  }
}