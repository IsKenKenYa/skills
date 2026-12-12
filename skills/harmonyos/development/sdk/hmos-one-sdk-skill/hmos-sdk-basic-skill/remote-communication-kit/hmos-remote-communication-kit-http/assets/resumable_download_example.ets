import { rcp } from '@kit.RemoteCommunicationKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 断点续传下载：基于TransferRange分段下载
let session: rcp.Session | null = rcp.createSession();
const kHttpServerAddress = 'http://www.example.com/fetch';
const request = new rcp.Request(kHttpServerAddress, 'GET');
let totalSize = 0;
let lastTransferPosition = 0;

// 获取文件总大小：先发送小范围请求(from:0, to:1)，检查响应头Content-Range
async function getTotalSize(): Promise<number> {
  // transferRange设置分段下载范围
  request.transferRange = { from: 0, to: 1 };
  try {
    let rep = await session?.fetch(request);
    if (rep) {
      // headers查找结果可能为undefined，必须判空
      let contentRange = rep.headers['content-range'];
      let sizeStr = contentRange ? contentRange.substring(contentRange.indexOf('/') + 1, contentRange.length) : '0';
      totalSize = Number(sizeStr);
    }
  } catch (err) {
    console.error(`getTotalSize error code is ${err.code}, error data is ${err.data}`);
  }
  console.info(`getTotalSize totalSize: ${totalSize.toString()}`);
  return totalSize;
}

// 分段下载：根据from/to范围请求文件片段
function downloadTransfer(from: number, to: number) {
  request.transferRange = { from: from, to: to };
  session?.fetch(request).then((rep) => {
    // rep.body 类型为 ArrayBuffer | undefined，需判空再访问 byteLength
    if (rep.body) {
      console.info(`Response succeeded: ${JSON.stringify(rep.headers)}`);
      lastTransferPosition += rep.body.byteLength;
      if (lastTransferPosition < totalSize) {
        const nextTo = Math.min(lastTransferPosition + 100, totalSize);
        downloadTransfer(lastTransferPosition, nextTo);
      } else {
        console.info('Response succeeded, completed.');
      }
    }
  }).catch((err: BusinessError) => {
    console.error(`Continue transfer error: code is ${err.code}, message is ${err.message}`);
  });
}

async function startDownload() {
  if (!session) {
    session = rcp.createSession();
  }
  lastTransferPosition = 0;
  totalSize = await getTotalSize();
  const nextTo = Math.min(lastTransferPosition + 100, totalSize);
  downloadTransfer(lastTransferPosition, nextTo);
}

// 暂停下载：session.cancel取消指定请求
function pauseDownload() {
  session?.cancel(request);
}

// 恢复下载：从上次位置继续分段下载
function resumeDownload() {
  const nextTo = Math.min(lastTransferPosition + 100, totalSize);
  downloadTransfer(lastTransferPosition, nextTo);
}

// 停止下载：先取消请求再关闭会话
function stopDownload() {
  session?.cancel(request);
  // session.close释放系统资源
  session?.close();
  session = null;
}

export { startDownload, pauseDownload, resumeDownload, stopDownload, getTotalSize };
