import testNetManager from 'libentry.so';
import { hilog } from '@kit.PerformanceAnalysisKit';

enum ReturnCode {
    SUCCESS = 0, // 操作成功
    MISSING_PERMISSION = 201, // 缺少权限
    PARAMETER_ERROR = 401, // 参数错误
    OPERATION_FAILED = 2100002, // 无法连接到服务
    INTERNAL_ERROR = 2100003 // 内部错误
}

@Entry
@Component
struct NetManagerExample {
    @State message: string = 'Network Manager Example'; // 用于展示日志消息
    @State netId: number = -1;
    @State hasDefaultNet: number = -1;
    @State isMetered: number = -1;

    build() {
        Column() { // 显示 Logger 输出的日志
            Text(this.message)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .margin({ bottom: 20 })

            Text(`NetId: ${this.netId}`)
                .fontSize(16)
                .margin({ bottom: 10 })

            Text(`HasDefaultNet: ${this.hasDefaultNet}`)
                .fontSize(16)
                .margin({ bottom: 10 })

            Text(`IsMetered: ${this.isMetered}`)
                .fontSize(16)
                .margin({ bottom: 20 })

            Button('Get Default NetId')
                .width('80%')
                .onClick(() => {
                    this.getDefaultNetId();
                })
                .margin({ bottom: 10 })

            Button('Has Default Net')
                .width('80%')
                .onClick(() => {
                    this.hasDefaultNetTest();
                })
                .margin({ bottom: 10 })

            Button('Is Default Net Metered')
                .width('80%')
                .onClick(() => {
                    this.isDefaultNetMeteredTest();
                })
                .margin({ bottom: 10 })

            Button('Test Error Codes')
                .width('80%')
                .onClick(() => {
                    this.testErrorCodes();
                })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
    }

    // 获取默认网络ID(点击GetDefaultNet时获取的是默认网络ID)
    getDefaultNetId() {
        let netId = testNetManager.NetId(); // 主方案:查询网络信息
        if (netId <= 0) { // netId <= 0 表示获取失败或无默认网络,降级方案1:提示用户检查网络连接
            hilog.error(0x0000, 'NetManager', 'Failed to get netId');
            this.netId = -1;
            this.message = 'Failed to get default netId';
        } else {
            // 成功获取网络ID,继续处理
            hilog.info(0x0000, 'NetManager', 'Default netId: %{public}d', netId);
            this.netId = netId;
            this.message = `Default netId: ${netId}`;
        }
    }

    // 检查是否有默认激活网络(返回值为0且hasDefaultNet为1则设备有网络连接,hasDefaultNet为0则设备无网络连接)
    hasDefaultNetTest() {
        let hasDefaultNet = testNetManager.HasDefaultNet();
        if (hasDefaultNet == 1) {
            // 设备有网络连接
            hilog.info(0x0000, 'NetManager', 'Device has default network');
            this.hasDefaultNet = 1;
            this.message = 'Device has default network';
        } else if (hasDefaultNet == 0) {
            // 设备无网络连接,需提示用户检查网络
            hilog.warn(0x0000, 'NetManager', 'Device has no default network');
            this.hasDefaultNet = 0;
            this.message = 'Device has no default network';
        } else {
            hilog.error(0x0000, 'NetManager', 'HasDefaultNet check failed: %{public}d', hasDefaultNet);
            this.hasDefaultNet = -1;
            this.message = `Error: ${this.handleErrorCode(hasDefaultNet)}`;
        }
    }

    // 查询默认数据网络是否计流量(检查当前网络上的数据流量使用是否被计量)
    isDefaultNetMeteredTest() {
        let isMetered = testNetManager.IsDefaultNetMetered();
        if (isMetered >= 0) {
            hilog.info(0x0000, 'NetManager', 'Is metered: %{public}d', isMetered);
            this.isMetered = isMetered;
            this.message = `Is metered: ${isMetered}`;
        } else {
            hilog.error(0x0000, 'NetManager', 'IsDefaultNetMetered failed: %{public}d', isMetered);
            this.isMetered = -1;
            this.message = `Error: ${this.handleErrorCode(isMetered)}`;
        }
    }

    // 测试错误码(点击codeNumber时获取的是接口返回的响应状态码)
    testErrorCodes() {
        let testParam = 0;
        let codeNumber = testNetManager.GetDefaultNet(testParam); // 获取接口返回的响应状态码
        
        let errorMsg = this.handleErrorCode(codeNumber);
        hilog.info(0x0000, 'NetManager', 'Test result: %{public}s', errorMsg);
        this.message = errorMsg;
    }

    // 在ArkTS中处理返回码
    handleErrorCode(code: number): string {
        switch (code) {
            case ReturnCode.SUCCESS: // 操作成功
                return 'Operation successful';
            case ReturnCode.MISSING_PERMISSION: // 缺少权限,请检查权限配置(需在module.json5中添加ohos.permission.GET_NETWORK_INFO)
                return 'Missing permission (201): Need ohos.permission.GET_NETWORK_INFO';
            case ReturnCode.PARAMETER_ERROR: // 参数错误,请检查参数有效性并修正
                return 'Parameter error (401): Check parameter validity';
            case ReturnCode.OPERATION_FAILED: // 无法连接服务,请检查网络(提示用户检查网络状态并稍后重试)
                return 'Operation failed (2100002): Cannot connect to service';
            case ReturnCode.INTERNAL_ERROR: // 内部错误,请联系技术支持(记录日志)
                return 'Internal error (2100003): System error';
            default: // 未知错误
                return `Unknown error code: ${code}`;
        }
    }
}