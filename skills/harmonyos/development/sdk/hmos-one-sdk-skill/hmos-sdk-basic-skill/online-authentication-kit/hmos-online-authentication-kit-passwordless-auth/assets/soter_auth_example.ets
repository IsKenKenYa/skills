import { soter } from '@kit.OnlineAuthenticationKit';
import { userAuth } from '@kit.UserAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';

class SoterAuthManager {
  private keyType: soter.KeyType = soter.KeyType.ECC_P256; // 加密类型，只支持ECC_P256
  private keyAlias: string = 'myAuthKey_001'; // 开发者自定义密钥别名
  
  // 查询当前移动端设备是否支持ATL4级别的认证可信等级
  checkDeviceSupport(): boolean {
    try {
      // 示例，查询设备是否支持ATL4级别的认证可信等级
      userAuth.getAvailableStatus(userAuth.UserAuthType.FINGERPRINT, userAuth.AuthTrustLevel.ATL4);
      console.info('设备支持指纹ATL4认证');
      return true;
    } catch (error) {
      const err = error as BusinessError;
      console.error(`设备不支持指纹ATL4。错误码: ${err.code}`);
      
      try {
        userAuth.getAvailableStatus(userAuth.UserAuthType.FACE, userAuth.AuthTrustLevel.ATL4);
        console.info('设备支持3D人脸ATL4认证');
        return true;
      } catch (faceError) {
        console.error('设备不支持生物特征ATL4认证');
        return false;
      }
    }
  }
  
  async enrollment(): Promise<void> {
    if (!this.checkDeviceSupport()) {
      console.error('设备不支持SOTER认证，请使用密码验证');
      return;
    }
    
    // 生成应用密钥和认证密钥用于后续的开通、认证流程
    try {
      const hasAppKey = soter.hasAppSecureKeySync(this.keyType); // 查询应用密钥生成状态 同步
      if (!hasAppKey) {
        const appSecureKey = soter.generateAppSecureKeySync(this.keyType); // 生成应用密钥
        console.info('应用密钥生成成功');
      }
      
      const hasAuthKey = soter.hasAuthKeySync(this.keyAlias, this.keyType); // 查询AuthKey开通状态 同步
      if (!hasAuthKey) {
        const signedResult = soter.generateAuthKeySync(this.keyAlias, this.keyType); // 生成AuthKey
        // 将signedResult(signature、message、saltLength)上传服务器验证绑定
        console.info('认证密钥生成成功');
        console.info(`盐值长度: ${signedResult.saltLength}`);
      }
      
      console.info('SOTER开通成功');
    } catch (error) {
      const err = error as BusinessError;
      this.handleSoterError(err);
    }
  }
  
  // 使用认证密钥签名，实现SOTER免密认证
  async authenticate(info: string): Promise<soter.SignedResult | null> {
    try {
      // 获取此次免密支付的challenge
      const soterChallenge = soter.generateChallengeSync(this.keyAlias); // 生成Challenge
      console.info(`Challenge生成成功，长度: ${soterChallenge.length}`);
      
      // 使用preAuthResult请求身份认证
      const authParam: userAuth.AuthParam = {
        challenge: soterChallenge,
        authType: [userAuth.UserAuthType.FINGERPRINT],
        authTrustLevel: userAuth.AuthTrustLevel.ATL4
      };
      
      const userAuthInstance = userAuth.getUserAuthInstance(authParam, {title: '请进行指纹认证'});
      
      return new Promise((resolve, reject) => {
        userAuthInstance.on('result', {
          onResult(result) {
            if (result.result === 0) {
              const authToken = result.token; // 用户身份认证通过的凭证（通过用户认证模块可获取）
              console.info('生物特征认证成功');
               
              try {
                // 生物特征认证成功后，调用soter认证
                // 使用soter.signWithAuthKeySync接口为待认证数据签名。开发者根据业务需求选择同步/异步接口。
                const authResult = soter.signWithAuthKeySync(this.keyAlias, authToken, info);
                // 将authResult(signature、message、saltLength)上传服务器验证
                console.info('SOTER签名认证成功');
                resolve(authResult);
              } catch (soterError) {
                const soterErr = soterError as BusinessError;
                console.error(`SOTER签名失败。错误码: ${soterErr.code}`);
                reject(soterError);
              }
            } else {
              console.error(`生物特征认证失败，结果码: ${result.result}`);
              reject(new Error('生物特征认证失败'));
            }
          }
        });
        
        userAuthInstance.start();
      });
    } catch (error) {
      const err = error as BusinessError;
      this.handleSoterError(err);
      return null;
    }
  }
  
  // 关闭免密认证时，删除认证密钥
  deactivation(): void {
    try {
      soter.deleteAuthKeySync(this.keyAlias); // 删除认证密钥
      console.info(`认证密钥删除成功，keyAlias: ${this.keyAlias}`);
      
      soter.deleteAppSecureKeySync(); // 删除应用密钥
      console.info('应用密钥删除成功');
      
      console.info('SOTER注销成功');
    } catch (error) {
      const err = error as BusinessError;
      this.handleSoterError(err);
    }
  }
  
  private handleSoterError(error: BusinessError): void {
    switch (error.code) {
      case 401: // 参数错误
        console.error('参数错误。请检查keyAlias、info、keyType参数');
        break;
      case 801: // 设备类型错误
        console.error('设备类型错误。当前设备不支持SOTER服务');
        console.warn('降级方案：使用传统密码验证');
        break;
      case 1014500001: // SOTER服务异常
        console.error('SOTER服务异常');
        console.warn('处理步骤：1.检查网络；2.重启系统；3.稍后重试');
        break;
      default:
        console.error(`未知错误，错误码: ${error.code}`);
    }
  }
}

async function main(): Promise<void> {
  const soterManager = new SoterAuthManager();
  
  console.info('=== SOTER开通流程 ===');
  await soterManager.enrollment();
  
  console.info('=== SOTER认证流程 ===');
  const info = 'transaction_id_12345_timestamp_20260701';
  const authResult = await soterManager.authenticate(info);
  if (authResult) {
    console.info(`签名成功，盐值长度: ${authResult.saltLength}`);
  }
  
  console.info('=== SOTER注销流程 ===');
  soterManager.deactivation();
}

main();
