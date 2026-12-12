// HttpUtils.ets
// 职责：与大模型交互的 HTTP 工具类。拼装请求报文、注册流式接收回调、发起流式请求。
// 注意：使用前需将 Authorization 头中的 API Key 替换为真实大模型 API Key。
// 依赖：@kit.NetworkKit（http）、@kit.BasicServicesKit（BusinessError）、@kit.PerformanceAnalysisKit（hilog）
import { BusinessError } from '@kit.BasicServicesKit';
import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'HttpUtils';

class HttpUtils {
  httpRequest?: http.HttpRequest;
  url: string = 'https://api.modelarts-maas.com/v1/chat/completions';
  isFinished: boolean = false;

  // 拼装和大模型交互的请求报文，推荐为流式交互（stream: true），以获得更好用户体验
  initOption(question: string): http.HttpRequestOptions {
    let option: http.HttpRequestOptions = {
      method: http.RequestMethod.POST,
      header: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ****replace your API key in here****`
      },
      extraData: {
        'stream': true,
        'temperature': 0.1,
        'max_tokens': 1000,
        'frequency_penalty': 1,
        'model': 'qwen3-32b',
        'top_p': 0.1,
        'presence_penalty': -1,
        'messages': JSON.parse(question),
        'chat_template_kwargs': {
          'enable_thinking': false
        }
      }
    };
    return option;
  }

  // 初始化大模型以及向大模型发送请求，发起流式HTTP请求
  async requestInStream(question: string): Promise<void> {
    if (!this.httpRequest) {
      this.httpRequest = http.createHttp();
    }
    this.httpRequest?.requestInStream(this.url, this.initOption(question)).catch((err: BusinessError) => {
      hilog.error(0, TAG, 'Failed to request. Cause: %{public}s', JSON.stringify(err));
    });
    this.isFinished = false;
  }

  // 注册大模型的数据接收回调函数，以达到流式访问大模型的效果
  on(callback: Callback<ArrayBuffer>): void {
    if (!this.httpRequest) {
      this.httpRequest = http.createHttp();
    }
    this.httpRequest.on('dataReceive', callback);
  }

  end(): void {
    this.httpRequest?.off('dataReceive');
    this.httpRequest?.destroy();
    this.httpRequest = undefined;
  }

  cancel(): void {
    this.httpRequest?.off('dataReceive');
    this.httpRequest?.destroy();
    this.httpRequest = undefined;
  }
}

export default new HttpUtils;
