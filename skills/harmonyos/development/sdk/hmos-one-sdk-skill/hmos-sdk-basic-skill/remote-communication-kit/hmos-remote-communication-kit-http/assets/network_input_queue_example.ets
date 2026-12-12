import { rcp } from '@kit.RemoteCommunicationKit';
import { BusinessError } from '@kit.BasicServicesKit';

export const testNetworkInputQueue = () => {
  // NetworkInputQueue基于缓冲区的同步写队列，适用于实时数据流、数据分片明确的场景
  const networkInputQueue = new rcp.NetworkInputQueue();
  
  let counter = 0;
  const interval = setInterval(() => {
    // write写入数据分片到队列
    networkInputQueue.write('a counter ' + counter++);
    console.info(`networkInputQueue write`);
    
    if (counter === 10) {
      clearInterval(interval);
      // close关闭队列，表示数据写入完成
      networkInputQueue.close();
    }
  }, 1000);
  
  try {
    const session = rcp.createSession();
    console.info(`Post start.`);
    
    // session.post发送流式上传请求
    session.post('https://httpbin.org/anything', networkInputQueue).then((response) => {
      console.info(`Response status code is: ${response.statusCode}`);
      if (response && response.statusCode === 200) {
        console.info(`Post succeeded! response: ${response.toString()}`);
      } else {
        console.error(`Post failed.`);
      }
      session.close();
    }).catch((err: BusinessError) => {
      console.error(`Post error code is ${err.code}, error data is ${err.data}`);
      session.close();
    });
  } catch (err) {
    console.error(`create session error code is ${err.code}, error data is ${err.data}`);
  }
}

export const testNetworkInputQueueWithParams = (maxSize: number, chunkData: string, iterations: number) => {
  // NetworkInputQueue可指定缓冲区最大大小maxSize
  const networkInputQueue = new rcp.NetworkInputQueue(maxSize);
  
  let counter = 0;
  const interval = setInterval(() => {
    networkInputQueue.write(chunkData + counter++);
    console.info(`networkInputQueue write, free space: ${networkInputQueue.getFreeSpace()}`);
    
    if (counter === iterations) {
      clearInterval(interval);
      networkInputQueue.close();
    }
  }, 1000);
  
  try {
    const session = rcp.createSession();
    console.info(`Post start with params.`);
    
    session.post('https://httpbin.org/anything', networkInputQueue).then((response) => {
      console.info(`Response status code is: ${response.statusCode}`);
      if (response && response.statusCode === 200) {
        console.info(`Post succeeded! response: ${response.toString()}`);
      } else {
        console.error(`Post failed.`);
      }
      session.close();
    }).catch((err: BusinessError) => {
      console.error(`Post error code is ${err.code}, error data is ${err.data}`);
      session.close();
    });
  } catch (err) {
    console.error(`create session error code is ${err.code}, error data is ${err.data}`);
  }
}
