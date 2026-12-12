import { arEngine, ARView, arViewController } from '@kit.AREngine';
import { Node, Scene } from '@kit.ArkGraphics3D';
import { BusinessError } from '@kit.BasicServicesKit';
import { display } from '@kit.ArkUI';

interface BodyInfo {
  trackId: number;
  landmarks: arEngine.ARBodyLandmark2D[];
}

function arLandmarksToMap(arLandmarks: arEngine.ARBodyLandmark2D[]): Map<arEngine.ARBodyLandmarkType, arEngine.ARBodyLandmark2D> {
  let typeToLandmarks: Map<arEngine.ARBodyLandmarkType, arEngine.ARBodyLandmark2D> = new Map();
  for (let arLandmark of arLandmarks) {
    typeToLandmarks.set(arLandmark.type, arLandmark);
  }
  return typeToLandmarks;
}

type OnBodyInfoCallback = (bodyInfo: arEngine.ARBody[]) => void;

const DEFAULT_CONVERT_FACTOR: number = 4 / 3;
const FULL_SCREEN_SIZE: string = '100%';

// ARViewCallback 实现类，通过 onFrameUpdate 方法进行帧数据更新
class ARViewCallbackImpl extends arViewController.ARViewCallback {
  private callback?: OnBodyInfoCallback;

  setCallback(cb: OnBodyInfoCallback) {
    this.callback = cb;
  }

  onAnchorAdd(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
  }

  onAnchorUpdate(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
  }

  // 帧数据更新回调：通过 ARSession.getFrame 获取当前帧，通过 ARFrame.acquireBodySkeleton 获得人体对象数组
  async onFrameUpdate(ctx: arViewController.ARViewContext, sysBootTs: number): Promise<void> {
    if (!ctx.session) {
      return;
    }
    console.info('onFrameUpdate enter');
    const arSession: arEngine.ARSession = ctx.session;
    try {
      // 获取 AR Engine 处理后的一帧数据
      const frame: arEngine.ARFrame = arSession.getFrame();
      // 返回人体跟踪的人体对象数组
      const bodies: arEngine.ARBody[] = frame.acquireBodySkeleton();
      this.callback ? this.callback(bodies) : console.error(`callback not set`);
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to update data. Code is ${err.code}, message is ${err.message}.`);
    }
  }
}

@Entry
@ComponentV2
struct ARBodyTrackingExample {
  @Local arContext?: arViewController.ARViewContext = undefined;
  @Local bodyInfos: BodyInfo[] = [];
  @Local displayWidth: number = display.getDefaultDisplaySync().width;
  @Local displayHeight: number = display.getDefaultDisplaySync().height;
  private uiContext: UIContext = this.getUIContext();

  // 处理骨骼数据并绘制：将骨骼点坐标转换为屏幕坐标用于 UI 绘制
  private onBodyInfoCb: OnBodyInfoCallback = (bodyInfos: arEngine.ARBody[]) => {
    if (display.getDefaultDisplaySync().width * 3 < display.getDefaultDisplaySync().height * 4) {
      this.displayWidth = display.getDefaultDisplaySync().width;
      this.displayHeight = this.displayWidth * DEFAULT_CONVERT_FACTOR;
    } else {
      this.displayHeight = display.getDefaultDisplaySync().height;
      this.displayWidth = this.displayHeight * DEFAULT_CONVERT_FACTOR;
    }

    this.bodyInfos = bodyInfos.map((value: arEngine.ARBody) => {
      // 返回一个人体对象的骨骼关键点数组
      let landmarks: arEngine.ARBodyLandmark2D[] = value.getLandmarks2D();
      // 将骨骼点坐标（归一化0-1）转换为屏幕像素坐标
      landmarks.forEach((value: arEngine.ARBodyLandmark2D) => {
        value.x = value.x * this.displayWidth;
        value.y = value.y * this.displayHeight;
      })
      let info: BodyInfo = {
        trackId: value.trackId,
        landmarks: landmarks
      }
      return info;
    })
  }

  // 初始化 AR 会话和 AR 场景，创建 ARViewContext
  private async initARView(): Promise<void> {
    await Scene.load().then(async (scene: Scene) => {
      let viewContext: arViewController.ARViewContext = new arViewController.ARViewContext();
      viewContext.scene = scene;
      let callback = new ARViewCallbackImpl();
      callback.setCallback(this.onBodyInfoCb);
      viewContext.callback = callback;
      viewContext.config = {
        // 更改 type 为 ARType.BODY，启用人体骨骼点识别
        type: arEngine.ARType.BODY,
        planeFindingMode: arEngine.ARPlaneFindingMode.DISABLED,
        powerMode: arEngine.ARPowerMode.NORMAL,
        semanticMode: arEngine.ARSemanticMode.NONE,
        poseMode: arEngine.ARPoseMode.GRAVITY,
        depthMode: arEngine.ARDepthMode.DISABLED,
        meshMode: arEngine.ARMeshMode.DISABLED,
        focusMode: arEngine.ARFocusMode.AUTO,
        // 人体跟踪数量限制（默认1，建议≤3）
        maxDetectedBodyNum: 1,
        // 相机镜头朝向（默认0）
        cameraLensFacing: 0
      };
      viewContext.init().then(() => {
        this.arContext = viewContext;
        console.info('Succeeded in initializing ARView.');
      }).catch((err: BusinessError) => {
        console.error(`Failed to init ARView. Code is ${err.code}, message is ${err.message}.`);
      })
    })
  }

  // 停止 AR 会话，销毁 ARViewContext
  private stopARView(): void {
    if (!this.arContext) {
      return;
    }
    try {
      this.arContext.destroy();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to stop context. Code is ${err.code}, message is ${err.message}`);
    }
  }

  // 暂停 AR 会话
  private pauseARView(): void {
    if (!this.arContext) {
      return;
    }
    try {
      this.arContext.pause();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to pause context. Code is ${err.code}, message is ${err.message}`);
    }
  }

  // 恢复 AR 会话
  private resumeARView(): void {
    if (!this.arContext) {
      return;
    }
    try {
      this.arContext.resume();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to resume context. Code is ${err.code}, message is ${err.message}`);
    }
  }

  build() {
    NavDestination() {
      Stack() {
        Column() {
          RelativeContainer() {
            if (this.arContext) {
              ARView({ context: this.arContext })
                .height(FULL_SCREEN_SIZE)
                .width(FULL_SCREEN_SIZE)
                .alignRules({
                  center: { anchor: '__container__', align: VerticalAlign.Center },
                  middle: { anchor: '__container__', align: HorizontalAlign.Center }
                })
            }
          }
        }
        .width(this.uiContext.px2vp(this.displayWidth))
        .height(this.uiContext.px2vp(this.displayHeight))
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        this.drawBodyPerception();
      }
      .width(FULL_SCREEN_SIZE)
      .height(FULL_SCREEN_SIZE)
    }
    .onAppear(() => {
      this.initARView();
    })
    .onWillDisappear(() => {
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

  // 绘制骨骼点和连接线
  @Builder
  drawBodyPerception() {
    Shape() {
      ForEach(this.bodyInfos, (bodyInfo: BodyInfo, idx: number) => {
        this.drawBodyBones(arLandmarksToMap(bodyInfo.landmarks));
        this.drawBodyLandmarks(bodyInfo.landmarks);
      })
    }
    .width(this.uiContext.px2vp(this.displayWidth))
    .height(this.uiContext.px2vp(this.displayHeight))
  }

  // 绘制骨骼关键点
  @Builder
  drawBodyLandmarks(bodyLandmarks: arEngine.ARBodyLandmark2D[]) {
    ForEach(bodyLandmarks, (landmark: arEngine.ARBodyLandmark2D, index: number) => {
      Circle({ width: 4, height: 4 })
        .position({
          x: this.uiContext.px2vp(landmark.x),
          y: this.uiContext.px2vp(landmark.y)
        })
        .fillOpacity(1)
        .fill(Color.White)
    })
  }

  // 绘制骨骼连接线，形成人体骨架图
  @Builder
  drawBodyBones(bodyLandmarks: Map<arEngine.ARBodyLandmarkType, arEngine.ARBodyLandmark2D>) {
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.NOSE, arEngine.ARBodyLandmarkType.LEFT_SHOULDER,
      Color.Orange);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.NOSE, arEngine.ARBodyLandmarkType.RIGHT_SHOULDER,
      Color.Orange);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_SHOULDER,
      arEngine.ARBodyLandmarkType.RIGHT_SHOULDER, Color.Orange);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_SHOULDER,
      arEngine.ARBodyLandmarkType.RIGHT_HIP, Color.Orange);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_HIP, arEngine.ARBodyLandmarkType.LEFT_HIP,
      Color.Orange);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_HIP,
      arEngine.ARBodyLandmarkType.LEFT_SHOULDER, Color.Orange);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_SHOULDER,
      arEngine.ARBodyLandmarkType.LEFT_ELBOW, Color.Green);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_ELBOW, arEngine.ARBodyLandmarkType.LEFT_WRIST,
      Color.Green);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_HIP, arEngine.ARBodyLandmarkType.LEFT_KNEE,
      Color.Green);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_KNEE, arEngine.ARBodyLandmarkType.LEFT_ANKLE,
      Color.Green);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_SHOULDER,
      arEngine.ARBodyLandmarkType.RIGHT_ELBOW, Color.Blue);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_ELBOW,
      arEngine.ARBodyLandmarkType.RIGHT_WRIST, Color.Blue);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_HIP, arEngine.ARBodyLandmarkType.RIGHT_KNEE,
      Color.Blue);
    this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_KNEE,
      arEngine.ARBodyLandmarkType.RIGHT_ANKLE, Color.Blue);
  }

  // 绘制单条骨骼连线
  @Builder
  drawBodyBoneLine(bodyLandmarks: Map<arEngine.ARBodyLandmarkType, arEngine.ARBodyLandmark2D>,
    start: arEngine.ARBodyLandmarkType, end: arEngine.ARBodyLandmarkType, color: Color) {
    if (bodyLandmarks.has(start) && bodyLandmarks.has(end)) {
      Line()
        .startPoint([this.uiContext.px2vp(bodyLandmarks.get(start)?.x),
          this.uiContext.px2vp(bodyLandmarks.get(start)?.y)])
        .endPoint([this.uiContext.px2vp(bodyLandmarks.get(end)?.x), this.uiContext.px2vp(bodyLandmarks.get(end)?.y)])
        .stroke(color)
        .strokeWidth(3)
    }
  }
}