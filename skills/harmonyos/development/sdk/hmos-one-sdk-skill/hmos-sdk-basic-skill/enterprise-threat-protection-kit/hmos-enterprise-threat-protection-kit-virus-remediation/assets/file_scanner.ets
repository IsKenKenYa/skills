/**
 * 文件扫描器完整类实现
 * 启动应用目录文件扫描任务，获取应用安装包目录与应用el2级别加密数据目录下的文件列表
 * 含状态管理与进度回调
 */

import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';

export enum ScanStatus {
  IDLE = 'IDLE',
  SCANNING = 'SCANNING',
  COMPLETED = 'COMPLETED',
  ERROR = 'ERROR'
}

export interface ScanResult {
  status: ScanStatus;
  files: string[];
  totalFiles: number;
  errorCode?: number;
  errorMessage?: string;
  scanDuration?: number;
}

export interface ScanOptions {
  scanType: virusRemediation.ScanTargetType; // 扫描对象类型，BUNDLE为应用安装包目录，DATA为应用el2级别加密数据目录
  bundleName?: string; // 扫描的应用包名，不填则返回所有允许扫描的应用的文件
  batchNum?: number; // 每一轮调用回调函数时返回的文件列表数量
  onProgress?: (currentCount: number) => void;
}

export class FileScanner {
  private fileList: string[] = [];
  private status: ScanStatus = ScanStatus.IDLE;
  private startTime: number = 0;
  private onProgressCallback?: (currentCount: number) => void;

  getStatus(): ScanStatus {
    return this.status;
  }

  getCurrentFileCount(): number {
    return this.fileList.length;
  }

  async startScan(options: ScanOptions): Promise<ScanResult> {
    if (this.status === ScanStatus.SCANNING) {
      console.warn('Scan already in progress');
      return {
        status: ScanStatus.ERROR,
        files: [],
        totalFiles: 0,
        errorCode: -1,
        errorMessage: 'Scan already in progress'
      };
    }

    this.fileList = [];
    this.status = ScanStatus.SCANNING;
    this.startTime = Date.now();
    this.onProgressCallback = options.onProgress;

    return new Promise((resolve) => {
      // 接收扫描结果的回调函数，用于处理扫描得到的文件路径列表
      // onReceive会被多次调用，在onReceive中累积文件列表，在onComplete中处理最终结果
      let onReceive: (paths: string[]) => void = (files: Array<string>) => {
        this.fileList = this.fileList.concat(files);
        console.info(`Received ${files.length} files, total: ${this.fileList.length}`);
        
        if (this.onProgressCallback) {
          this.onProgressCallback(this.fileList.length);
        }
      };

      // 扫描完成通知回调
      let onComplete: () => void = () => {
        const duration = (Date.now() - this.startTime) / 1000;
        console.info(`Scan completed, total files: ${this.fileList.length}, duration: ${duration}s`);
        this.status = ScanStatus.COMPLETED;
        
        resolve({
          status: ScanStatus.COMPLETED,
          files: this.fileList,
          totalFiles: this.fileList.length,
          scanDuration: duration
        });
      };

      // 扫描错误报告回调
      let onError: (code: number, message: string) => void = (code: number, message: string) => {
        console.error(`Scan error: ${code} - ${message}`);
        this.status = ScanStatus.ERROR;
        
        resolve({
          status: ScanStatus.ERROR,
          files: this.fileList,
          totalFiles: this.fileList.length,
          errorCode: code,
          errorMessage: message
        });
      };

      // 声明扫描结果回调scanFileCallback
      let scanFileCallback: virusRemediation.ScanCallback = {
        onReceive: onReceive,
        onComplete: onComplete,
        onError: onError
      };

      // 调用 scanBundleFiles 方法扫描应用目录下的文件，并通过 scanFileCallback 回调处理结果
      // bundleName参数用于指定要扫描的应用包名，不填则返回所有允许扫描的应用的文件
      try {
        if (options.bundleName) {
          virusRemediation.scanBundleFiles(
            options.scanType,
            scanFileCallback,
            options.bundleName,
            options.batchNum
          );
        } else {
          virusRemediation.scanBundleFiles(
            options.scanType,
            scanFileCallback
          );
        }
      } catch (error) {
        console.error(`Exception in startScan: ${error}`);
        this.status = ScanStatus.ERROR;
        resolve({
          status: ScanStatus.ERROR,
          files: [],
          totalFiles: 0,
          errorCode: -1,
          errorMessage: `Exception: ${error}`
        });
      }
    });
  }

  // 扫描应用安装包目录（BUNDLE）
  scanBundle(bundleName?: string, onProgress?: (currentCount: number) => void): Promise<ScanResult> {
    return this.startScan({
      scanType: virusRemediation.ScanTargetType.BUNDLE,
      bundleName: bundleName,
      onProgress: onProgress
    });
  }

  // 扫描应用el2级别加密数据目录（DATA）
  scanData(bundleName?: string, onProgress?: (currentCount: number) => void): Promise<ScanResult> {
    return this.startScan({
      scanType: virusRemediation.ScanTargetType.DATA,
      bundleName: bundleName,
      onProgress: onProgress
    });
  }

  cancelScan(): void {
    if (this.status === ScanStatus.SCANNING) {
      console.warn('Attempting to cancel scan - Note: Current API may not support cancellation');
      this.status = ScanStatus.IDLE;
      this.fileList = [];
    }
  }

  getLastError(): { code: number; message: string } | null {
    return null;
  }
}

export class FileScannerManager {
  private static instance: FileScannerManager;
  private scanners: Map<string, FileScanner> = new Map();

  static getInstance(): FileScannerManager {
    if (!FileScannerManager.instance) {
      FileScannerManager.instance = new FileScannerManager();
    }
    return FileScannerManager.instance;
  }

  getScanner(name: string = 'default'): FileScanner {
    if (!this.scanners.has(name)) {
      this.scanners.set(name, new FileScanner());
    }
    return this.scanners.get(name)!;
  }

  clearScanner(name: string): void {
    if (this.scanners.has(name)) {
      this.scanners.delete(name);
    }
  }

  clearAllScanners(): void {
    this.scanners.clear();
  }
}

export function createFileScanner(): FileScanner {
  return new FileScanner();
}

export async function scanBundleFiles(
  bundleName?: string,
  onProgress?: (currentCount: number) => void
): Promise<ScanResult> {
  const scanner = new FileScanner();
  return await scanner.scanBundle(bundleName, onProgress);
}

export async function scanDataFiles(
  bundleName?: string,
  onProgress?: (currentCount: number) => void
): Promise<ScanResult> {
  const scanner = new FileScanner();
  return await scanner.scanData(bundleName, onProgress);
}
