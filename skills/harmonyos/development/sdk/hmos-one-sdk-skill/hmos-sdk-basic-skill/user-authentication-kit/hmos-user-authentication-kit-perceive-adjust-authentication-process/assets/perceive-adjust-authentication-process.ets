/**
 * 感知和调整认证过程完整示例
 * 功能：订阅认证中间状态，跳过禁用生物认证，获取认证结果
 * API版本：从API version 20开始支持
 */

import { userAuth } from '@kit.UserAuthenticationKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 生成随机挑战值
 * @returns 随机挑战值，失败时返回null
 */
function getRandData(): Uint8Array | null {
  const rand = cryptoFramework.createRandom();
  const len: number = 16; // 挑战值长度，最大32字节
  let randData: Uint8Array | null = null;
  let retryCount = 0;
  
  // 重试机制，最多尝试3次
  while (retryCount < 3) {
    randData = rand?.generateRandomSync(len)?.data;
    if (randData) {
      break;
    }
    retryCount++;
  }
  
  if (!randData) {
    console.error('Failed to generate random data after 3 retries');
    return null;
  }
  
  return randData;
}

/**
 * 感知和调整认证过程完整示例
 * 包含订阅认证中间状态、跳过禁用认证、错误处理和降级方案
 */
export function perceiveAndAdjustAuthentication(): void {
  try {
    // 1. 生成随机挑战值
    const randData = getRandData();
    if (!randData) {
      console.error('Failed to generate random challenge, aborting authentication');
      return;
    }
    console.info('Random challenge generated successfully');
    
    // 2. 设置认证参数
    const authParam: userAuth.AuthParam = {
      challenge: randData, // 随机挑战值，用于防重放攻击
      authType: [
        userAuth.UserAuthType.PIN, // 锁屏口令
        userAuth.UserAuthType.FACE, // 人脸识别
        userAuth.UserAuthType.FINGERPRINT // 指纹识别
      ], // 认证类型列表，支持多种认证方式
      authTrustLevel: userAuth.AuthTrustLevel.ATL3, // 认证可信等级：高
      skipLockedBiometricAuth: true // 跳过已禁用的生物认证，自动切换到其他方式
    };
    console.info('Authentication parameters configured');
    
    // 3. 配置认证界面
    const widgetParam: userAuth.WidgetParam = {
      title: '请进行身份认证', // 认证界面标题，最大500字符
      // navigationButtonText: '使用其他方式', // 可选：导航按键文本，最大60字符
      // uiContext: context // 可选：模应用方式显示（仅2in1设备）
    };
    console.info('Widget parameters configured');
    
    // 4. 获取认证对象
    const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
    console.info('Get userAuth instance successfully');
    
    // 5. 订阅认证中间状态提示信息
    // 注意：必须先订阅回调，再发起认证
    userAuthInstance.on('authTip', (authTipInfo: userAuth.AuthTipInfo) => {
      console.info(`AuthTip received: ${JSON.stringify(authTipInfo)}`);
      handleAuthTip(authTipInfo);
    });
    console.info('AuthTip subscription successful');
    
    // 6. 订阅认证最终结果（可选，用于获取认证成功的token）
    userAuthInstance.on('result', {
      onResult(result: userAuth.UserAuthResult) {
        console.info(`AuthResult received: ${JSON.stringify(result)}`);
        handleAuthResult(result, userAuthInstance);
      }
    });
    console.info('Result subscription successful');
    
    // 7. 发起认证
    userAuthInstance.start();
    console.info('Authentication started successfully');
    
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    handleAuthenticationError(err);
  }
}

/**
 * 处理认证中间状态提示信息
 * @param authTipInfo 认证中间状态信息
 */
function handleAuthTip(authTipInfo: userAuth.AuthTipInfo): void {
  const tipType = authTipInfo.tipType; // 认证类型（PIN/FACE/FINGERPRINT）
  const tipCode = authTipInfo.tipCode; // 中间状态码
  
  console.info(`AuthTip: Type=${tipType}, Code=${tipCode}`);
  
  // 根据不同的中间状态进行处理
  switch (tipCode) {
    case userAuth.UserAuthTipCode.WIDGET_LOADED: // 5: 认证界面加载完毕
      console.info('Authentication widget loaded, user can start authentication');
      // 可以在这里更新UI状态，显示认证界面已加载
      break;
      
    case userAuth.UserAuthTipCode.WIDGET_RELEASED: // 6: 认证界面退出
      console.info('Authentication widget released, switching to another auth method or closing');
      // 认证界面退出，可以在这里进行后续操作（如弹出其他窗口）
      // 注意：在2in1设备模应用方式下，应等待此消息后再弹出其他窗口
      break;
      
    case userAuth.UserAuthTipCode.COMPARE_FAILURE: // 1: 认证失败
      console.warn('Authentication failed: compare failure, user can retry');
      // 用户输入与注册凭据不匹配，提示用户重新尝试
      // 注意：认证控件本身支持多次尝试，不需要手动重试逻辑
      break;
      
    case userAuth.UserAuthTipCode.COMPARE_FAILURE_WITH_FROZEN: // 7: 认证失败并触发冻结
      console.warn('Authentication failed and triggered lockout, switching to another method');
      // 认证失败并触发了认证冻结
      // 如果skipLockedBiometricAuth=true，会自动切换到其他认证方式
      break;
      
    case userAuth.UserAuthTipCode.TEMPORARILY_LOCKED: // 3: 临时冻结
      console.warn('Authentication temporarily locked, need to wait for unlock');
      // 认证失败次数过多导致临时冻结
      // 提示用户等待冻结解除
      break;
      
    case userAuth.UserAuthTipCode.PERMANENTLY_LOCKED: // 4: 永久冻结
      console.error('Authentication permanently locked, need PIN to unlock');
      // 永久冻结，需要PIN认证解锁
      // 提示用户使用PIN解锁，或引导用户到系统设置
      break;
      
    case userAuth.UserAuthTipCode.TIMEOUT: // 2: 认证超时
      console.warn('Authentication timeout, user can restart authentication');
      // 认证超时，提示用户重新发起认证
      break;
      
    default:
      console.info(`Unknown auth tip code: ${tipCode}`);
      break;
  }
}

/**
 * 处理认证最终结果
 * @param result 认证结果
 * @param userAuthInstance 认证实例
 */
function handleAuthResult(result: userAuth.UserAuthResult, userAuthInstance: userAuth.UserAuthInstance): void {
  if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
    // 认证成功
    console.info('Authentication successful');
    console.info(`Authentication type: ${result.authType}`);
    console.info(`Token length: ${result.token?.length} bytes`);
    
    // 获取注册凭据状态（API version 12+）
    if (result.enrolledState) {
      console.info(`Credential digest: ${result.enrolledState.credentialDigest}`);
      console.info(`Credential count: ${result.enrolledState.credentialCount}`);
    }
    
    // 认证成功后，取消订阅回调
    userAuthInstance.off('result');
    userAuthInstance.off('authTip');
    console.info('Subscriptions canceled after successful authentication');
    
    // 使用认证成功的token进行后续安全操作（如支付、数据访问）
    // 注意：token具有时效性，应在有效期内使用
    useAuthenticationToken(result.token, result.authType);
    
  } else {
    // 认证失败
    console.error(`Authentication failed with error code: ${result.result}`);
    handleAuthenticationFailure(result.result);
  }
}

/**
 * 使用认证成功的token
 * @param token 认证成功的令牌
 * @param authType 认证类型
 */
function useAuthenticationToken(token: Uint8Array | undefined, authType: userAuth.UserAuthType | undefined): void {
  if (!token) {
    console.error('Token is undefined, cannot proceed');
    return;
  }

  if (authType === undefined) {
    console.error('AuthType is undefined, cannot proceed');
    return;
  }

  // token可用于后续的安全操作
  // 示例：支付、数据访问、敏感操作等
  console.info(`Using authentication token for secure operation (auth type: ${authType})`);

  // 实际应用中，应将token传递给后端服务或安全模块进行验证
  // 注意：token应安全存储和传输，避免泄露
}

/**
 * 处理认证失败
 * @param errorCode 错误码
 */
function handleAuthenticationFailure(errorCode: number): void {
  switch (errorCode) {
    case userAuth.UserAuthResultCode.FAIL:
      console.error('Authentication failed: general error');
      break;
    case userAuth.UserAuthResultCode.CANCELED:
      console.info('Authentication canceled by user');
      break;
    case userAuth.UserAuthResultCode.TIMEOUT:
      console.error('Authentication timeout');
      break;
    case userAuth.UserAuthResultCode.TYPE_NOT_SUPPORT:
      console.error('Authentication type not supported');
      break;
    case userAuth.UserAuthResultCode.LOCKED:
      console.error('Authentication locked out');
      break;
    case userAuth.UserAuthResultCode.NOT_ENROLLED:
      console.error('Credential not enrolled');
      break;
    default:
      console.error(`Unknown authentication error code: ${errorCode}`);
      break;
  }
}

/**
 * 处理认证过程中的异常错误
 * @param error 错误对象
 */
function handleAuthenticationError(error: BusinessError): void {
  console.error(`Authentication error occurred: Code=${error.code}, Message=${error.message}`);
  
  switch (error.code) {
    case 201: // 权限被拒绝
      console.error('Permission denied: ohos.permission.ACCESS_BIOMETRIC not granted');
      console.info('Solution: Add ohos.permission.ACCESS_BIOMETRIC to module.json5 and request user authorization');
      // 降级方案：请求权限或提示用户授权
      requestBiometricPermission();
      break;
      
    case 401: // 参数错误
      console.error('Parameter error: invalid parameter type or value');
      console.info('Solution: Check AuthParam and WidgetParam parameters, ensure challenge, authType, authTrustLevel are correct');
      break;
      
    case 12500002: // 通用操作错误
      console.error('General operation error');
      console.info('Solution: Check system status, restart application or device');
      break;
      
    case 12500003: // 认证被取消
      console.info('Authentication canceled by user or system');
      break;
      
    case 12500005: // 认证类型不支持
      console.error('Authentication type not supported by device');
      console.info('Solution: Use supported authentication types or fallback to PIN only');
      // 降级方案：仅使用PIN认证
      performPinOnlyAuthentication();
      break;
      
    case 12500006: // 认证可信等级不支持
      console.error('Authentication trust level not supported');
      console.info('Solution: Lower authTrustLevel (e.g., from ATL3 to ATL2)');
      // 降级方案：降低认证可信等级
      performLowerTrustLevelAuthentication();
      break;
      
    case 12500009: // 认证被冻结
      console.error('Authentication is locked out');
      console.info('Solution: Wait for lockout to clear (temporary) or use PIN to unlock (permanent)');
      // 如果skipLockedBiometricAuth=true但仍返回此错误，说明所有认证类型都被冻结
      console.warn('All authentication types are locked, cannot proceed');
      break;
      
    case 12500010: // 凭据未注册
      console.error('Credential not enrolled for specified authentication type');
      console.info('Solution: Prompt user to enroll credential (face, fingerprint) or use already enrolled type');
      // 降级方案：提示用户注册凭据或使用已注册的认证类型
      promptUserToEnrollCredential();
      break;
      
    case 12500011: // 切换到自定义认证流程
      console.info('Switched to customized authentication process');
      break;
      
    case 12500013: // PIN过期
      console.error('PIN expired, need to update');
      console.info('Solution: Prompt user to update PIN in system settings');
      break;
      
    default:
      console.error(`Unknown error code: ${error.code}`);
      break;
  }
}

/**
 * 降级方案：仅使用PIN认证
 */
function performPinOnlyAuthentication(): void {
  try {
    console.info('Fallback to PIN-only authentication');
    
    const randData = getRandData();
    if (!randData) {
      return;
    }
    
    const authParam: userAuth.AuthParam = {
      challenge: randData,
      authType: [userAuth.UserAuthType.PIN], // 仅使用PIN认证
      authTrustLevel: userAuth.AuthTrustLevel.ATL2, // 降低认证可信等级
      skipLockedBiometricAuth: false // PIN认证不跳过冻结
    };
    
    const widgetParam: userAuth.WidgetParam = {
      title: '请输入密码'
    };
    
    const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
    userAuthInstance.on('result', {
      onResult(result: userAuth.UserAuthResult) {
        if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
          console.info('PIN authentication successful');
          userAuthInstance.off('result');
        }
      }
    });
    userAuthInstance.start();
    
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error('PIN authentication fallback failed:', err.message);
  }
}

/**
 * 降级方案：降低认证可信等级
 */
function performLowerTrustLevelAuthentication(): void {
  try {
    console.info('Fallback to lower trust level authentication');
    
    const randData = getRandData();
    if (!randData) {
      return;
    }
    
    const authParam: userAuth.AuthParam = {
      challenge: randData,
      authType: [userAuth.UserAuthType.PIN, userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
      authTrustLevel: userAuth.AuthTrustLevel.ATL2, // 降低到中等可信等级
      skipLockedBiometricAuth: true
    };
    
    const widgetParam: userAuth.WidgetParam = {
      title: '请进行身份认证'
    };
    
    const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
    userAuthInstance.on('result', {
      onResult(result: userAuth.UserAuthResult) {
        if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
          console.info('Authentication successful with lower trust level');
          userAuthInstance.off('result');
        }
      }
    });
    userAuthInstance.start();
    
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error('Lower trust level authentication fallback failed:', err.message);
  }
}

/**
 * 请求生物认证权限（示例，实际需要引导用户到权限设置）
 */
function requestBiometricPermission(): void {
  console.info('Requesting ohos.permission.ACCESS_BIOMETRIC permission');
  // 实际应用中，应引导用户到系统权限设置页面授权
  // 或者使用权限请求API（如果可用）
}

/**
 * 提示用户注册认证凭据（示例，实际需要引导用户到系统设置）
 */
function promptUserToEnrollCredential(): void {
  console.info('Prompting user to enroll authentication credential (face or fingerprint)');
  // 实际应用中，应引导用户到系统设置注册人脸或指纹
}

/**
 * 取消认证过程（可选，在需要时调用）
 * @param userAuthInstance 认证实例
 */
export function cancelAuthentication(userAuthInstance: userAuth.UserAuthInstance): void {
  try {
    // 取消认证
    userAuthInstance.cancel();
    console.info('Authentication canceled successfully');
    
    // 取消订阅
    userAuthInstance.off('authTip');
    userAuthInstance.off('result');
    console.info('Subscriptions canceled successfully');
    
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error('Cancel authentication failed:', err.message);
  }
}

/**
 * 示例：在UI组件中使用认证功能
 */
@Entry
@Component
struct AuthenticationPage {
  @State authResult: string = '等待认证';
  
  build() {
    Column() {
      Text('身份认证示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })
      
      Text(this.authResult)
        .fontSize(18)
        .margin({ bottom: 20 })
      
      Button('发起认证')
        .fontSize(18)
        .onClick(() => {
          this.authResult = '认证进行中...';
          perceiveAndAdjustAuthentication();
        })
        .margin({ bottom: 10 })
      
      Button('取消认证')
        .fontSize(18)
        .onClick(() => {
          // 取消认证需要认证实例，这里仅为示例
          // 实际应用中应保存认证实例引用
          this.authResult = '认证已取消';
        })
        .margin({ bottom: 10 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}