import { arEngine, ARView, arViewController } from '@kit.AREngine';
import { Node, Scene } from '@kit.ArkGraphics3D';
import { BusinessError } from '@kit.BasicServicesKit';
import { abilityAccessCtrl, PermissionRequestResult } from '@kit.AbilityKit';

// 定义变量cubeVertexData接收立方体顶点数据，cubeConfidence接收识别出立方体的置信度数据，cubeLabel接收立方体的语义信息
let cubeVertexData: Array<number> = [];
let cubeConfidence: number = -1;
let cubeLabel: arEngine.ARSemanticPlaneLabel = arEngine.ARSemanticPlaneLabel.UNKNOWN;

// 权限申请：需要相机权限（ohos.permission.CAMERA）、陀螺仪权限（ohos.permission.GYROSCOPE）、加速度计权限（ohos.permission.ACCELEROMETER）
async function requestPermissions(context: Context): Promise<boolean> {
  let atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
  try {
    const result: PermissionRequestResult = await atManager.requestPermissionsFromUser(
      context,
      ['ohos.permission.CAMERA', 'ohos.permission.GYROSCOPE', 'ohos.permission.ACCELEROMETER']
    );
    let allGranted: boolean = result.authResults.every((status: number) => status === 0);
    if (!allGranted) {
      console.error('Some permissions not granted');
      return false;
    }
    console.info('All permissions granted');
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to request permissions. Code: ${err.code}, Message: ${err.message}`);
    return false;
  }
}

class ARViewCallbackImpl extends arViewController.ARViewCallback {
  onAnchorAdd(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
    console.info(`Anchor added. ID: ${anchor.id}`);
  }
  
  onAnchorUpdate(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
    console.info(`Anchor updated. ID: ${anchor.id}`);
  }
  
  async onFrameUpdate(ctx: arViewController.ARViewContext, sysBootTs: number): Promise<void> {
    if (!ctx.session) {
      console.warn('AR session not available');
      return;
    }
    
    let arSession: arEngine.ARSession = ctx.session;
    
    try {
      let frame: arEngine.ARFrame = arSession.getFrame();
      if (!frame) {
        console.warn('Failed to get AR frame');
        return;
      }
      
      // 返回当前帧的高精几何重建对象数据
      let semanticData: arEngine.ARSemanticDenseData = frame.acquireSemanticDense();
      if (!semanticData) {
        console.warn('Failed to acquire semantic dense data');
        await frame.release();
        return;
      }
      
      if (semanticData.cubeDataSize > 0) {
        // 获取第一个Cube的体积数据
        let semanticCubeData: arEngine.ARSemanticDenseCubeData = semanticData.acquireCubeData()[0];
        
        cubeVertexData = semanticCubeData.vertexData;
        cubeConfidence = semanticCubeData.confidence;
        cubeLabel = semanticCubeData.label;
        
        console.info(`Cube detected - ID: ${semanticCubeData.id}`);
        console.info(`Vertex size: ${semanticCubeData.vertexSize}`);
        // 置信度说明：0=低置信度，1=中等置信度，2=高置信度
        console.info(`Confidence: ${cubeConfidence} (0=Low, 1=Medium, 2=High)`);
        console.info(`Label: ${cubeLabel}`);
        
        if (cubeVertexData.length >= 24) {
          let volume: number = this.calculateCubeVolume(cubeVertexData);
          console.info(`Estimated cube volume: ${volume} cubic meters`);
        }
        
        if (cubeConfidence === 0) {
          console.warn('Low confidence measurement. Suggest adjusting camera angle.');
        } else if (cubeConfidence === 2) {
          console.info('High confidence measurement. Data reliable.');
        }
      } else {
        console.info('No cube detected in current frame');
      }
      
      // 每帧必须释放ARSemanticDenseData对象和ARFrame对象，避免内存泄漏
      await semanticData.release();
      await frame.release();
      
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to update cube data. Code: ${err.code}, Message: ${err.message}.`);
    }
  }
  
  private calculateCubeVolume(vertices: Array<number>): number {
    if (vertices.length < 6) {
      return 0;
    }
    
    let x0: number = vertices[0];
    let y0: number = vertices[1];
    let z0: number = vertices[2];
    let x1: number = vertices[3];
    let y1: number = vertices[4];
    let z1: number = vertices[5];
    
    let edgeLength: number = Math.sqrt(
      Math.pow(x1 - x0, 2) + Math.pow(y1 - y0, 2) + Math.pow(z1 - z0, 2)
    );
    
    let volume: number = Math.pow(edgeLength, 3);
    return volume;
  }
}

@Builder
export function ARSemanticDenseBuilder(): void {
  ARSemanticDense();
}

@Component
struct ARSemanticDense {
  @State arContext?: arViewController.ARViewContext = undefined;
  @State context: Context = this.getUIContext().getHostContext() as Context;
  
  build(): void {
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
        }
      }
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

  private async initARView(): Promise<void> {
    let hasPermission: boolean = await requestPermissions(this.context);
    if (!hasPermission) {
      console.error('Permissions not granted, cannot initialize ARView');
      return;
    }
    
    // 使用arViewController.isARTypeSupported验证设备是否支持ARENGINE_FEATURE_TYPE_SEMANTIC_DENSE特性
    let isSupported: boolean = arViewController.isARTypeSupported(
      arEngine.ARFeatureType.ARENGINE_FEATURE_TYPE_SEMANTIC_DENSE
    );
    if (!isSupported) {
      console.error('Device does not support semantic dense feature');
      return;
    }
    
    Scene.load().then((scene: Scene) => {
      let viewContext: arViewController.ARViewContext = new arViewController.ARViewContext();
      viewContext.scene = scene;
      viewContext.callback = new ARViewCallbackImpl();
      
      viewContext.config = {
        type: arEngine.ARType.WORLD,
        planeFindingMode: arEngine.ARPlaneFindingMode.HORIZONTAL_AND_VERTICAL,
        powerMode: arEngine.ARPowerMode.NORMAL,
        semanticDenseMode: arEngine.ARSemanticDenseMode.CUBE_VOLUME, // 开启立方体体积测量
        poseMode: arEngine.ARPoseMode.GRAVITY,
        depthMode: arEngine.ARDepthMode.DISABLED,
        meshMode: arEngine.ARMeshMode.DISABLED,
        focusMode: arEngine.ARFocusMode.AUTO
      };
      
      viewContext.init().then(() => {
        this.arContext = viewContext;
        console.info('Succeeded in initializing ARView with CUBE_VOLUME mode.');
      }).catch((err: BusinessError) => {
        console.error(`Failed to init ARView. Code: ${err.code}, Message: ${err.message}.`);
      });
    }).catch((err: BusinessError) => {
      console.error(`Failed to load scene. Code: ${err.code}, Message: ${err.message}.`);
    });
  }

  private stopARView(): void {
    if (!this.arContext) {
      return;
    }
    this.arContext.destroy().then(() => {
      console.info('Succeeded in destroying ARView.');
    }).catch((err: BusinessError) => {
      console.error(`Failed to destroy ARView. Code: ${err.code}, Message: ${err.message}.`);
    });
  }

  private resumeARView(): void {
    if (!this.arContext) {
      return;
    }
    try {
      this.arContext.resume();
      console.info('Succeeded in resuming ARView.');
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to resume ARView. Code: ${err.code}, Message: ${err.message}.`);
    }
  }

  private pauseARView(): void {
    if (!this.arContext) {
      return;
    }
    try {
      this.arContext.pause();
      console.info('Succeeded in pausing ARView.');
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to pause ARView. Code: ${err.code}, Message: ${err.message}.`);
    }
  }
}