import { fileManagerService } from '@kit.FileManagerServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { uniformTypeDescriptor } from '@kit.ArkData';

/**
 * 同步方式获取文件图标完整示例
 * 演示如何使用getFileIconSync方法获取文件图标
 */
@Entry
@Component
struct FileIconSyncExample {
  @State fileIcon: string | Resource = '';
  @State currentFileType: string = '';
  @State errorMessage: string = '';
  @State successMessage: string = '';

  build() {
    RelativeContainer() {
      Column({ space: 10 }) {
        Text('文件图标同步获取示例')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20 })

        Image(this.fileIcon)
          .height(88)
          .width(88)
          .border({ width: 1, radius: 6 })
          .backgroundColor('#F0F0F0')

        if (this.currentFileType) {
          Text(`当前文件类型: ${this.currentFileType}`)
            .fontSize(14)
            .margin({ top: 10 })
        }

        if (this.successMessage) {
          Text(this.successMessage)
            .fontSize(14)
            .fontColor('#00AA00')
            .margin({ top: 10 })
        }

        if (this.errorMessage) {
          Text(this.errorMessage)
            .fontSize(14)
            .fontColor('#FF0000')
            .margin({ top: 10 })
        }

        Row({ space: 10 }) {
          Button('获取txt图标')
            .onClick(() => {
              this.getFileIcon('.txt');
            })
            .width(120)

          Button('获取pdf图标')
            .onClick(() => {
              this.getFileIcon('.pdf');
            })
            .width(120)

          Button('获取jpg图标')
            .onClick(() => {
              this.getFileIcon('.jpg');
            })
            .width(120)
        }
        .margin({ top: 20 })

        Row({ space: 10 }) {
          Button('获取mp3图标')
            .onClick(() => {
              this.getFileIcon('.mp3');
            })
            .width(120)

          Button('获取zip图标')
            .onClick(() => {
              this.getFileIcon('.zip');
            })
            .width(120)

          Button('获取docx图标')
            .onClick(() => {
              this.getFileIcon('.docx');
            })
            .width(120)
        }
        .margin({ top: 10 })
      }
      .width('100%')
      .padding(20)
    }
    .height('100%')
    .width('100%')
  }

  private getFileIcon(filenameExtension: string): void {
    this.errorMessage = '';
    this.successMessage = '';
    this.currentFileType = filenameExtension;

    try {
      const typeId: string = uniformTypeDescriptor.getUniformDataTypeByFilenameExtension(filenameExtension);
      this.fileIcon = fileManagerService.getFileIconSync(typeId);
      this.successMessage = `成功获取 ${filenameExtension} 文件图标`;
      console.info(`获取文件图标成功: ${filenameExtension}, UTD-ID: ${typeId}`);
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.errorMessage = `获取图标失败: ${err.message}`;
      this.fileIcon = $r('app.media.default_file_icon');
      console.error(`获取文件图标失败: ${filenameExtension}, 错误码: ${err.code}, 错误信息: ${err.message}`);
    }
  }
}

/**
 * 批量获取文件图标示例（同步方式）
 */
function batchGetFileIconsSync(extensions: string[]): Map<string, string | Resource> {
  const iconMap = new Map<string, string | Resource>();
  const defaultIcon: Resource = $r('app.media.default_file_icon');

  for (const extension of extensions) {
    try {
      const typeId = uniformTypeDescriptor.getUniformDataTypeByFilenameExtension(extension);
      const icon = fileManagerService.getFileIconSync(typeId);
      iconMap.set(extension, icon);
      console.info(`批量获取成功: ${extension}`);
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.warn(`批量获取失败: ${extension}, 错误: ${err.message}`);
      iconMap.set(extension, defaultIcon);
    }
  }

  return iconMap;
}