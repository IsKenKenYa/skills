import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct FileScanCommonDir {
  @State message: string = 'File Scan Demo';
  @State scanResult: string = '';
  @State totalFiles: number = 0;

  build() {
    Column() {
      Text(this.message)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 })

      Button('Scan Media Library')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.startMediaOnlyScan();
        })

      Button('Scan Media and Sandbox')
        .width('80%')
        .height(50)
        .margin({ top: 10 })
        .onClick(() => {
          this.startMediaAndSandboxScan();
        })

      Text('Scan Result:')
        .fontSize(18)
        .margin({ top: 20 })

      Scroll() {
        Text(this.scanResult)
          .fontSize(14)
          .width('90%')
      }
      .height('40%')
      .margin({ top: 10 })

      Text(`Total Files: ${this.totalFiles}`)
        .fontSize(18)
        .margin({ top: 10 })
    }
    .width('100%')
    .height('100%')
  }

  startMediaOnlyScan(): void {
    try {
      this.scanResult = '';
      this.totalFiles = 0;

      let guard: fileGuard.FileGuard = new fileGuard.FileGuard();

      let onReceiveFileList: (files: string[]) => void = (files: Array<string>) => {
        console.info(`Received ${files.length} files in this batch.`);
        files.forEach((filePath: string, index: number) => {
          this.scanResult += `${filePath}\n`;
        });
      };

      let onTaskCompleted: (count: number) => void = (count: number) => {
        this.totalFiles = count;
        console.info(`Scan completed. Total files: ${count}.`);
        this.scanResult += `\nScan completed. Total: ${count} files.\n`;
      };

      let scanFileCallback: fileGuard.ScanFileCallback = {
        onReceiveFileList: onReceiveFileList,
        onTaskCompleted: onTaskCompleted
      };

      // 启动公共目录文件扫描任务，MEDIA_ONLY表示媒体库目录，需ohos.permission.FILE_GUARD_MANAGER权限
      guard.startFileScanTask(fileGuard.CommonDirScanType.MEDIA_ONLY, scanFileCallback);

      console.info('Media library scan task started successfully.');
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error(`Failed to start scan. Code: ${err.code}, message: ${err.message}.`);
      this.scanResult = `Error: ${err.message}\n`;
    }
  }

  startMediaAndSandboxScan(): void {
    try {
      this.scanResult = '';
      this.totalFiles = 0;

      let guard: fileGuard.FileGuard = new fileGuard.FileGuard();

      let onReceiveFileList: (files: string[]) => void = (files: Array<string>) => {
        console.info(`Received ${files.length} files in this batch.`);
        files.forEach((filePath: string, index: number) => {
          this.scanResult += `${filePath}\n`;
        });
      };

      let onTaskCompleted: (count: number) => void = (count: number) => {
        this.totalFiles = count;
        console.info(`Scan completed. Total files: ${count}.`);
        this.scanResult += `\nScan completed. Total: ${count} files.\n`;
      };

      let scanFileCallback: fileGuard.ScanFileCallback = {
        onReceiveFileList: onReceiveFileList,
        onTaskCompleted: onTaskCompleted
      };

      // MEDIA_AND_SANDBOX表示媒体库和沙箱目录
      guard.startFileScanTask(fileGuard.CommonDirScanType.MEDIA_AND_SANDBOX, scanFileCallback);

      console.info('Media and sandbox scan task started successfully.');
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error(`Failed to start scan. Code: ${err.code}, message: ${err.message}.`);
      this.scanResult = `Error: ${err.message}\n`;
    }
  }
}