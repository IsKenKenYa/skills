import { arEngine, ARView, arViewController } from '@kit.AREngine';
import { Node, Scene } from '@kit.ArkGraphics3D';
import { BusinessError } from '@kit.BasicServicesKit';
import { abilityAccessCtrl, PermissionRequestResult } from '@kit.AbilityKit';

let face: arEngine.ARFace;
let faceGeometry: arEngine.ARGeometry;
let faceBlendShapes: arEngine.ARBlendShapes;

// ARViewCallback 实现类，在 onFrameUpdate 回调中获取人脸数据
class ARViewCallbackImpl extends arViewController.ARViewCallback {
  onAnchorAdd(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
    console.info('onAnchorAdd: anchor id = ' + String(anchor.id));
  }
  
  onAnchorUpdate(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
    console.info('onAnchorUpdate: anchor id = ' + String(anchor.id));
  }
  
  // 在 onFrameUpdate 回调中，通过 ARSession.getFrame 获取当前帧，getAllTrackables(FACE) 获取人脸对象，再取几何数据和微表情数据
  onFrameUpdate(ctx: arViewController.ARViewContext, sysBootTs: number): void {
    if (!ctx.session) {
      console.error('AR session is undefined');
      return;
    }
    
    let arSession: arEngine.ARSession = ctx.session;
    
    try {
      // 获取当前帧
      let frame: arEngine.ARFrame = arSession.getFrame();
      if (!frame) {
        console.error('Failed to get frame');
        return;
      }
      
      // 获取人脸对象数组
      let trackables: Array<arEngine.ARTrackable> = arSession.getAllTrackables(arEngine.ARTrackableType.FACE);
      console.info('Detected face count: ' + trackables.length);
      
      for (let i = 0; i < trackables.length; ++i) {
        if (trackables[i].state !== arEngine.ARTrackingState.TRACKING) {
          console.error('Face ' + i + ' not in tracking state');
          continue;
        }
        
        face = trackables[i] as arEngine.ARFace;
        // 获取几何数据
        faceGeometry = face.getGeometry();
        // 获取微表情数据
        faceBlendShapes = face.getBlendShapes();
        
        if (faceGeometry) {
          // getVertices/getIndices 返回 ArrayBuffer，需通过类型化数组视图访问
          let vertices: ArrayBuffer = faceGeometry.getVertices();
          let indices: ArrayBuffer = faceGeometry.getIndices();
          let verticesView: Float32Array = new Float32Array(vertices);
          let indicesView: Uint32Array = new Uint32Array(indices);
          console.info('Face geometry vertices: ' + verticesView.length + ', indices: ' + indicesView.length);
          // 每帧处理完成后调用 release() 释放资源，避免内存泄漏
          faceGeometry.release();
        }
        
        if (faceBlendShapes) {
          // getData 返回 ArrayBuffer，getTypes 返回 Array
          let blendShapeData: ArrayBuffer = faceBlendShapes.getData();
          let blendShapeTypes: Array<arEngine.ARBlendShapeType> = faceBlendShapes.getTypes();
          let blendShapeDataView: Float32Array = new Float32Array(blendShapeData);
          console.info('Blend shapes count: ' + blendShapeDataView.length);
          // 释放微表情数据资源
          faceBlendShapes.release();
        }
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error('Failed to update frame. Code: ' + err.code + ', Message: ' + err.message);
      
      switch (err.code) {
        // AR Engine 操作失败
        case 1009200001:
          console.error('AR Engine operation failed');
          break;
        // 相机不可用
        case 1009200010:
          console.error('Camera unavailable');
          break;
        default:
          console.error('Unknown error');
      }
    }
  }
}

@Builder
export function ARFaceBuilder(): void {
  ARFaceTracking();
}

@Component
struct ARFaceTracking {
  @State arContext?: arViewController.ARViewContext = undefined;
  @State hasPermission: boolean = false;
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
        } else {
          Column() {
            Text('Initializing AR Face Tracking...')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
          }
          .justifyContent(FlexAlign.Center)
          .width('100%')
          .height('100%')
        }
      }
    }
    .onAppear(() => {
      this.checkDeviceSupport();
      this.requestPermissions();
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
  
  // 使用 arViewController.isARTypeSupported 检查设备是否支持 ARENGINE_FEATURE_TYPE_FACE 特性
  private checkDeviceSupport(): void {
    let isSupported: boolean = arViewController.isARTypeSupported(arEngine.ARFeatureType.ARENGINE_FEATURE_TYPE_FACE);
    if (!isSupported) {
      console.error('Device does not support face tracking');
    } else {
      console.info('Device supports face tracking');
    }
  }
  
  // 申请权限
  private async requestCameraPermission(): Promise<void> {
    try {
      let atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
      let data: PermissionRequestResult =
        await atManager.requestPermissionsFromUser(this.context, [
          'ohos.permission.CAMERA',
          'ohos.permission.GYROSCOPE',
          'ohos.permission.ACCELEROMETER'
        ]);
      this.hasPermission = data.authResults.every((status: number): boolean => {
        return status === abilityAccessCtrl.PermissionStatus.GRANTED;
      });
      if (this.hasPermission) {
        hilog.info(DOMAIN, TAG, 'permission granted');
      } else {
        hilog.error(DOMAIN, TAG, 'permission denied');
      }
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to request permissions: %{public}s', error.message);
    }
  }
  
  // 初始化 AR 会话，配置 type 为 FACE、cameraLensFacing 为 FRONT、multiFaceMode 为 MULTIFACE_ENABLE
  private initARView(): void {
    if (!this.hasPermission) {
      console.error('Cannot initialize AR without permissions');
      return;
    }
    
    Scene.load().then((scene: Scene) => {
      let viewContext: arViewController.ARViewContext = new arViewController.ARViewContext();
      viewContext.scene = scene;
      viewContext.callback = new ARViewCallbackImpl();
      
      viewContext.config = {
        // 设置 AR 类型为人脸跟踪
        type: arEngine.ARType.FACE,
        planeFindingMode: arEngine.ARPlaneFindingMode.DISABLED,
        semanticMode: arEngine.ARSemanticMode.NONE,
        meshMode: arEngine.ARMeshMode.DISABLED,
        focusMode: arEngine.ARFocusMode.AUTO,
        // 设置前置相机
        cameraLensFacing: arEngine.ARCameraLensFacing.FRONT,
        // 设置多人脸模式（最多3个）
        multiFaceMode: arEngine.ARMultiFaceMode.MULTIFACE_ENABLE
      };
      
      viewContext.init().then(() => {
        this.arContext = viewContext;
        console.info('ARView initialized successfully');
      }).catch((err: BusinessError) => {
        console.error('Failed to initialize ARView. Code: ' + err.code + ', Message: ' + err.message);
        
        switch (err.code) {
          // 权限未授予
          case 201:
            console.error('Permission not granted');
            break;
          // 设备不支持
          case 801:
            console.error('Device not compatible');
            break;
          // AR Engine 操作失败
          case 1009200001:
            console.error('AR Engine operation failed');
            break;
          // 相机不可用
          case 1009200010:
            console.error('Camera unavailable');
            break;
          default:
            console.error('Unknown error');
        }
      });
    }).catch((err: BusinessError) => {
      console.error('Failed to load scene: ' + err.message);
    });
  }
  
  // 销毁 AR 会话
  private stopARView(): void {
    if (!this.arContext) {
      return;
    }
    
    try {
      this.arContext.destroy().then(() => {
        console.info('ARView destroyed successfully');
      }).catch((err: BusinessError) => {
        console.error('Failed to destroy ARView: ' + err.message);
      });
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error('Failed to stop context. Code: ' + err.code + ', Message: ' + err.message);
    }
  }
  
  // 恢复 AR 会话
  private resumeARView(): void {
    if (!this.arContext) {
      return;
    }
    
    try {
      this.arContext.resume();
      console.info('ARView resumed');
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error('Failed to resume context. Code: ' + err.code + ', Message: ' + err.message);
    }
  }
  
  // 暂停 AR 会话
  private pauseARView(): void {
    if (!this.arContext) {
      return;
    }
    
    try {
      this.arContext.pause();
      console.info('ARView paused');
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error('Failed to pause context. Code: ' + err.code + ', Message: ' + err.message);
    }
  }
}