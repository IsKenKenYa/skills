import { ifaa } from '@kit.OnlineAuthenticationKit';
import { userAuth } from '@kit.UserAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * IFAA免密身份认证 - 身份认证示例
 * 
 * 功能：使用已开通的生物特征进行IFAA免密身份认证
 * 
 * 前置条件：
 * 1. 用户已开通IFAA认证（指纹或3D人脸）
 * 2. 设备联网
 * 3. 设备支持生物特征且支持ATL4认证可信等级
 * 4. 应用已申请ohos.permission.ACCESS_BIOMETRIC权限
 */

export class IfaaAuthExample {
  
  /**
    查询IFAA认证开通状态
   */
  queryRegistrationStatus(userToken: Uint8Array): boolean {
    try {
      let isRegistered: boolean = ifaa.queryStatusSync(userToken); // 查询IFAA免密认证的开通状态，同步返回结果
      console.info(`[IFAA] Registration status: ${isRegistered ? 'Registered' : 'Not registered'}`);
      return isRegistered;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`[IFAA] Failed to query status. Code: ${err.code}, message: ${err.message}`);
      return false;
    }
  }
  
  /**
    使用指纹进行IFAA免密认证
   */
  async authenticateWithFingerprint(userToken: Uint8Array): Promise<Uint8Array | null> {
    console.info('[IFAA] Starting fingerprint authentication...');
    
    if (!this.queryRegistrationStatus(userToken)) {
      console.error('[IFAA] User not registered, please register first');
      return null;
    }
    
    try {
      // 获取IFAA免密认证的匿名化ID，开发者需使用该结果从服务端获取签名后的认证数据
      let anonymousId: Uint8Array = ifaa.getAnonymousIdSync(userToken);
      console.info('[IFAA] Obtained anonymous ID');
      
      let mockSignedAuthData = this.fetchSignedAuthDataFromServer(anonymousId);
      
      let ifaaChallenge: Uint8Array = ifaa.preAuthSync(); // 获取此次免密支付的challenge
      console.info('[IFAA] Obtained pre-auth challenge');
      
      // 使用preAuthResult请求身份认证
      let authParam: userAuth.AuthParam = {
        challenge: ifaaChallenge,
        authType: [userAuth.UserAuthType.FINGERPRINT],
        authTrustLevel: userAuth.AuthTrustLevel.ATL4
      };
      
      let userAuthInstance = userAuth.getUserAuthInstance(authParam, {title: 'IFAA指纹认证'});
      
      return new Promise<Uint8Array | null>((resolve) => {
        userAuthInstance.on('result', {
          onResult(result) {
            if (result.result === 0) {
              let authToken = result.token; // 用户身份认证通过的凭证（通过用户认证模块可获取）
              console.info('[IFAA] User biometric auth successful');
              
              try {
                let authData = mockSignedAuthData;
                // 生物特征认证成功后，调用IFAA认证
                let authResult: Uint8Array = ifaa.authSync(authToken, authData);
                console.info('[IFAA] IFAA authentication successful');
                resolve(authResult);
              } catch (error) {
                const err: BusinessError = error as BusinessError;
                console.error(`[IFAA] Failed IFAA auth. Code: ${err.code}, message: ${err.message}`);
                resolve(null);
              }
            } else {
              console.error('[IFAA] User biometric auth failed');
              resolve(null);
            }
          }
        });
        
        userAuthInstance.start();
      });
      
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`[IFAA] Authentication failed. Code: ${err.code}, message: ${err.message}`);
      this.handleAuthError(err);
      return null;
    }
  }
  
  /**
    使用人脸进行IFAA免密认证
   */
  async authenticateWithFace(userToken: Uint8Array): Promise<Uint8Array | null> {
    console.info('[IFAA] Starting face authentication...');
    
    if (!this.queryRegistrationStatus(userToken)) {
      console.error('[IFAA] User not registered, please register first');
      return null;
    }
    
    try {
      // 获取IFAA免密认证的匿名化ID，开发者需使用该结果从服务端获取签名后的认证数据
      let anonymousId: Uint8Array = ifaa.getAnonymousIdSync(userToken);
      console.info('[IFAA] Obtained anonymous ID');
      
      let mockSignedAuthData = this.fetchSignedAuthDataFromServer(anonymousId);
      
      let ifaaChallenge: Uint8Array = ifaa.preAuthSync(); // 获取此次免密支付的challenge
      console.info('[IFAA] Obtained pre-auth challenge');
      
      // 使用preAuthResult请求身份认证
      let authParam: userAuth.AuthParam = {
        challenge: ifaaChallenge,
        authType: [userAuth.UserAuthType.FACE],
        authTrustLevel: userAuth.AuthTrustLevel.ATL4
      };
      
      let userAuthInstance = userAuth.getUserAuthInstance(authParam, {title: 'IFAA人脸认证'});
      
      return new Promise<Uint8Array | null>((resolve) => {
        userAuthInstance.on('result', {
          onResult(result) {
            if (result.result === 0) {
              let authToken = result.token; // 用户身份认证通过的凭证（通过用户认证模块可获取）
              console.info('[IFAA] User biometric auth successful');
              
              try {
                let authData = mockSignedAuthData;
                // 生物特征认证成功后，调用IFAA认证
                let authResult: Uint8Array = ifaa.authSync(authToken, authData);
                console.info('[IFAA] IFAA authentication successful');
                resolve(authResult);
              } catch (error) {
                const err: BusinessError = error as BusinessError;
                console.error(`[IFAA] Failed IFAA auth. Code: ${err.code}, message: ${err.message}`);
                resolve(null);
              }
            } else {
              console.error('[IFAA] User biometric auth failed');
              resolve(null);
            }
          }
        });
        
        userAuthInstance.start();
      });
      
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`[IFAA] Authentication failed. Code: ${err.code}, message: ${err.message}`);
      this.handleAuthError(err);
      return null;
    }
  }
  
  /**
    从IIFAA服务器获取签名后的认证数据（模拟）
    注意：实际开发中，开发者需要实现与IIFAA服务器的交互逻辑
   */
  private fetchSignedAuthDataFromServer(anonymousId: Uint8Array): Uint8Array {
    console.warn('[IFAA] Mock: In real implementation, fetch signed auth data from IIFAA server');
    return new Uint8Array([0]);
  }
  
  /**
    错误处理
   */
  private handleAuthError(error: BusinessError): void {
    switch (error.code) {
      case 401: // 参数错误
        console.error('[IFAA] Parameter error: Invalid TLV data or authToken');
        console.info('[IFAA] Solution: Verify data format and ensure authToken is valid');
        break;
      case 801: // 设备类型错误
        console.error('[IFAA] Device type error');
        console.info('[IFAA] Solution: Confirm device type is supported');
        break;
      case 1006100001: // 系统中断
        console.error('[IFAA] System interruption');
        console.info('[IFAA] Solution: Restart device and retry');
        break;
      case 1006100002: // 服务异常
        console.error('[IFAA] Service abnormal');
        console.info('[IFAA] Solution: Retry or restart device');
        break;
      default:
        console.error(`[IFAA] Unknown error: ${error.message}`);
    }
  }
}

async function main(): void {
  let example = new IfaaAuthExample();
  
  let userToken = new Uint8Array([0]);
  
  let result = await example.authenticateWithFingerprint(userToken);
  
  if (result) {
    console.info('[IFAA] Authentication completed successfully');
    console.info(`[IFAA] Auth result: ${result.length} bytes`);
  } else {
    console.error('[IFAA] Authentication failed');
  }
}

main();
