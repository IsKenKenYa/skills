import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo as fs } from '@kit.CoreFileKit';

function openFileReadonlyExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/test/test.txt';

  // 打开文件（默认路径范围下的绝对路径），使用callback异步回调，返回文件描述符
  guard.openFile(path, (err: BusinessError, fd: number) => {
    if (err) {
      console.error(`Failed to open file. Code: ${err.code}, message: ${err.message}.`);
      return;
    }
    console.info(`Succeeded in opening file. path: ${path}, fd: ${fd}.`);

    try {
      let stat: fs.Stat = fs.statSync(fd);
      console.info(`File size: ${stat.size} bytes.`);

      let buffer: ArrayBuffer = new ArrayBuffer(stat.size);
      fs.readSync(fd, buffer);
      
      let content: string = String.fromCharCode(...new Uint8Array(buffer));
      console.info(`File content: ${content}`);
    } catch (readErr) {
      console.error(`Failed to read file. Error: ${readErr}`);
    } finally {
      fs.closeSync(fd);
      console.info('File descriptor closed successfully.');
    }
  });
}

async function openFileReadonlyPromiseExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/test/test.txt';

  try {
    // 打开文件，使用Promise异步回调，返回文件描述符
    let fd: number = await guard.openFile(path);
    console.info(`Succeeded in opening file. path: ${path}, fd: ${fd}.`);

    try {
      let stat: fs.Stat = fs.statSync(fd);
      console.info(`File size: ${stat.size} bytes.`);

      let buffer: ArrayBuffer = new ArrayBuffer(stat.size);
      fs.readSync(fd, buffer);

      let content: string = String.fromCharCode(...new Uint8Array(buffer));
      console.info(`File content: ${content}`);
    } catch (readErr) {
      console.error(`Failed to read file. Error: ${readErr}`);
    } finally {
      fs.closeSync(fd);
      console.info('File descriptor closed successfully.');
    }
  } catch (err) {
    let error = err as BusinessError;
    console.error(`Failed to open file. Code: ${error.code}, message: ${error.message}.`);
  }
}

export { openFileReadonlyExample, openFileReadonlyPromiseExample };