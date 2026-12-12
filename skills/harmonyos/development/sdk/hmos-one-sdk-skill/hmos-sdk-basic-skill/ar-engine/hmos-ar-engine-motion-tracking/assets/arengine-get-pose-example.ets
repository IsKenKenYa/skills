import { arEngine, ARView, arViewController } from '@kit.AREngine';
import { Node, Scene, Vec3, Quaternion } from '@kit.ArkGraphics3D';
import { BusinessError } from '@kit.BasicServicesKit';
import { abilityAccessCtrl, PermissionRequestResult } from '@kit.AbilityKit';

// 定义两个变量pose和stateReason，用于接收pose位姿信息和追踪失败原因
let pose: arEngine.ARPose;
let stateReason: arEngine.ARTrackingStateReason = arEngine.ARTrackingStateReason.NONE;

@Entry
@Component
struct Index {
  @State arContext?: arViewController.ARViewContext = undefined;
  private intervalId: number = -1;
  // 重复调用函数时间间隔为33ms，即设定为30fps
  private delayInterval: number = 33;
  // 位姿的信息参数
  @State translation: Vec3 = { x: 0, y: 0, z: 0 };
  @State rotation: Quaternion = { x: 0, y: 0, z: 0, w: 1 };
  // 追踪失败的原因
  @State reason: arEngine.ARTrackingStateReason = arEngine.ARTrackingStateReason.NONE;
  @State trackingState: string = '未初始化';
  @State isSupported: boolean = false;
  @State hasPermission: boolean = false;
  private scene?: Scene;

  build() {
    NavDestination() {
      RelativeContainer() {
        if (this.arContext) {
          ARView({ context: this.arContext })
            .height('100%')
            .width('100%')
            .alignRules({
              center: { anchor: '__container__', align: VerticalAlign.Center },
              middle: { anchor: '__container__', align: HorizontalAlign.Center }
            })

          Column() {
            Text('设备位姿信息')
              .fontSize(28)
              .fontColor(Color.White)
              .margin({ bottom: 16 })

            Text(`追踪状态: ${this.trackingState}`)
              .fontSize(20)
              .fontColor(Color.Yellow)

            Text(`x: ${this.translation.x.toFixed(4)} 米`)
              .fontSize(20)
              .fontColor(Color.Yellow)

            Text(`y: ${this.translation.y.toFixed(4)} 米`)
              .fontSize(20)
              .fontColor(Color.Yellow)

            Text(`z: ${this.translation.z.toFixed(4)} 米`)
              .fontSize(20)
              .fontColor(Color.Yellow)

            Text(`qx: ${this.rotation.x.toFixed(4)}`)
              .fontSize(20)
              .fontColor(Color.Yellow)

            Text(`qy: ${this.rotation.y.toFixed(4)}`)
              .fontSize(20)
              .fontColor(Color.Yellow)

            Text(`qz: ${this.rotation.z.toFixed(4)}`)
              .fontSize(20)
              .fontColor(Color.Yellow)

            Text(`qw: ${this.rotation.w.toFixed(4)}`)
              .fontSize(20)
              .fontColor(Color.Yellow)

            Text(`失败原因: ${this.getReasonText(this.reason)}`)
              .fontSize(18)
              .fontColor(this.reason === arEngine.ARTrackingStateReason.NONE ? Color.Green : Color.Red)
          }
          .alignItems(HorizontalAlign.Start)
          .padding(28)
          .backgroundColor('rgba(0,0,0,0.5)')
          .borderRadius(16)
          .margin({ left: 28, top: 28 })
          .alignRules({
            top: { anchor: '__container__', align: VerticalAlign.Top },
            left: { anchor: '__container__', align: HorizontalAlign.Start }
          })
        } else {
          Text('正在初始化AR会话...')
            .fontSize(24)
            .fontColor(Color.White)
            .alignRules({
              center: { anchor: '__container__', align: VerticalAlign.Center },
              middle: { anchor: '__container__', align: HorizontalAlign.Center }
            })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Color.Black)
    }
    .onAppear(() => {
      this.startMotionTracking();
      // 设定在30fps下更新位姿和追踪失败原因的信息
      this.intervalId = setInterval(() => {
        if (pose !== undefined) {
          this.translation = pose.translation;
          this.rotation = pose.rotation;
          this.reason = stateReason;
        }
      }, this.delayInterval);
    })
    .onWillDisappear(() => {
      // 退出setInterval函数
      clearInterval(this.intervalId);
      this.stopARView();
    })
    .onShown(() => {
      this.resumeARView();
    })
    .onHidden(() => {
      this.pauseARView();
    })
    .hideTitleBar(true)
    .hideBackButton(true)
    .hideToolBar(true)
  }

  private getReasonText(reason: arEngine.ARTrackingStateReason): string {
    switch (reason) {
      case arEngine.ARTrackingStateReason.NONE:
        return '正常追踪';
      case arEngine.ARTrackingStateReason.EXCESSIVE_MOTION:
        return '移动过快';
      case arEngine.ARTrackingStateReason.INSUFFICIENT_FEATURES:
        return '视觉特征不足';
      default:
        return '未知原因';
    }
  }

  // 检查设备是否支持SLAM运动跟踪特性
  private checkDeviceSupport(): boolean {
    let isSupported: boolean =
      arViewController.isARTypeSupported(arEngine.ARFeatureType.ARENGINE_FEATURE_TYPE_SLAM);
    this.isSupported = isSupported;
    if (!isSupported) {
      this.trackingState = '设备不支持运动跟踪';
      console.error('设备不支持运动跟踪 (ARENGINE_FEATURE_TYPE_SLAM)');
    }
    return isSupported;
  }

  // 动态申请相机、陀螺仪、加速度计权限
  private async requestPermissions(): Promise<boolean> {
      try {
          let atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
          let context: Context = this.getUIContext().getHostContext() as Context;
          let granted = false;
          let data: PermissionRequestResult =await atManager.requestPermissionsFromUser(context, [
              'ohos.permission.CAMERA',
              'ohos.permission.GYROSCOPE',
              'ohos.permission.ACCELEROMETER']);
          this.hasPermission = data.authResults.every((status: number): boolean => {
                return status === abilityAccessCtrl.PermissionStatus.GRANTED;
              });
          if (this.hasPermission) {
              console.info('Permissions granted');
          } else {
              console.error('Permissions denied');
          }
      } catch (err) {
          const error: BusinessError = err as BusinessError;
          console.error('Failed to request permissions: ' + error.message);
      }
    }

  private async startMotionTracking(): Promise<void> {
    if (!this.checkDeviceSupport()) {
      return;
    }
    if (!await this.requestPermissions()) {
      return;
    }
    this.initARView();
  }

  private async initARView(): Promise<void> {
    try {
      this.scene = await Scene.load();
      this.arContext = new arViewController.ARViewContext();

      this.arContext.scene = this.scene;
      this.arContext.config = {
        type: arEngine.ARType.WORLD,
        powerMode: arEngine.ARPowerMode.NORMAL,
        planeFindingMode: arEngine.ARPlaneFindingMode.HORIZONTAL_AND_VERTICAL,
        poseMode: arEngine.ARPoseMode.GRAVITY,
        depthMode: arEngine.ARDepthMode.DISABLED,
        focusMode: arEngine.ARFocusMode.AUTO
      };

      const callback = new ARViewCallbackImpl((state: string) => {
        this.trackingState = state;
      });
      this.arContext.callback = callback;

      await this.arContext.init();
      console.info('AR会话初始化成功');
      this.trackingState = '追踪中';
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`AR会话初始化失败: Code=${err.code}, Message=${err.message}`);
      this.trackingState = `初始化失败: ${err.code}`;
      this.handleInitError(err);
    }
  }

  private handleInitError(err: BusinessError): void {
    switch (err.code) {
      case 201:
        console.error('权限未授予');
        break;
      case 801:
        console.error('设备不支持AR Engine');
        break;
      case 1009200001:
        console.error('AR Engine操作失败');
        break;
      case 1009200010:
        console.error('相机不可用');
        break;
      default:
        console.error(`未知错误: ${err.code}`);
    }
  }

  private stopARView(): void {
    if (this.arContext) {
      this.arContext.destroy()
        .then(() => {
          console.info('AR会话已销毁');
        })
        .catch((error: BusinessError) => {
          console.error(`销毁失败: ${error.message}`);
        });
    }
  }

  private resumeARView(): void {
    if (this.arContext) {
      this.arContext.resume();
      console.info('AR会话已恢复');
    }
  }

  private pauseARView(): void {
    if (this.arContext) {
      this.arContext.pause();
      console.info('AR会话已暂停');
    }
  }
}

class ARViewCallbackImpl extends arViewController.ARViewCallback {
  private stateCallback: (state: string) => void;

  constructor(stateCallback: (state: string) => void) {
    super();
    this.stateCallback = stateCallback;
  }

  onAnchorAdd(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
    console.info(`锚点已添加: id=${anchor.id}`);
  }

  onAnchorUpdate(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
    console.info(`锚点已更新: id=${anchor.id}`);
  }

  onFrameUpdate(ctx: arViewController.ARViewContext, sysBootTs: number): void {
    if (!ctx.session) {
      console.error('AR会话未初始化');
      return;
    }

    // 获取AR会话
    let arSession: arEngine.ARSession = ctx.session;

    try {
      // 获取每一帧的设备位姿信息及追踪失败的原因
      let frame: arEngine.ARFrame = arSession.getFrame();
      let camera: arEngine.ARCamera = frame.getCamera();

      // 位姿仅在TRACKING状态下有效
      if (camera.state === arEngine.ARTrackingState.TRACKING) {
        pose = camera.getPose();
        stateReason = camera.stateReason;
        this.stateCallback('追踪中');

        console.info(
          `位姿更新: x=${pose.translation.x.toFixed(4)}, ` +
          `y=${pose.translation.y.toFixed(4)}, ` +
          `z=${pose.translation.z.toFixed(4)}`
        );
      } else if (camera.state === arEngine.ARTrackingState.PAUSED) {
        stateReason = camera.stateReason;
        this.stateCallback('暂停追踪');
        console.warn(`追踪暂停: 原因=${stateReason}`);
      } else {
        stateReason = camera.stateReason;
        this.stateCallback('停止追踪');
        console.warn(`追踪停止: 原因=${stateReason}`);
      }

      frame.release();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`获取位姿失败: Code=${err.code}, Message=${err.message}`);
      this.stateCallback(`错误: ${err.code}`);
    }
  }
}