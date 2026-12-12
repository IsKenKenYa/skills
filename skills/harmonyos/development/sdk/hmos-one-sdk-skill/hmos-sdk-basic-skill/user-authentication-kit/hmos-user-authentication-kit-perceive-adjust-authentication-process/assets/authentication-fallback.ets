/**
 * 认证降级处理示例
 * 功能：提供多种降级方案处理认证失败场景
 * API版本：从API version 20开始支持
 */

import { userAuth } from '@kit.UserAuthenticationKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 认证冻结状态项（ArkTS 严格模式下需显式声明数组元素类型）
 */
interface AuthLockStateItem {
  authType: userAuth.UserAuthType;
  isLocked: boolean;
  lockoutDuration: number;
}

/**
 * 凭据注册状态项（ArkTS 严格模式下需显式声明数组元素类型）
 */
interface EnrolledStateItem {
  authType: userAuth.UserAuthType;
  credentialCount: number;
}

/**
 * 降级方案管理器
 * 提供智能的认证降级策略
 */
export class AuthenticationFallbackManager {
  private maxRetries: number = 3;
  private retryCount: number = 0;

  /**
   * 智能认证降级处理
   * 根据错误类型自动选择合适的降级方案
   * @param error 错误对象
   * @param originalAuthParam 原始认证参数
   */
  async handleAuthenticationFallback(
    error: BusinessError,
    originalAuthParam: userAuth.AuthParam
  ): Promise<void> {
    console.info(`Handling authentication fallback for error: ${error.code}`);

    // 根据错误码选择降级方案
    switch (error.code) {
      case 201: // 权限不足
        await this.handlePermissionDenied();
        break;

      case 12500005: // 认证类型不支持
        await this.handleAuthTypeNotSupported(originalAuthParam);
        break;

      case 12500006: // 认证可信等级不支持
        await this.handleTrustLevelNotSupported(originalAuthParam);
        break;

      case 12500009: // 认证冻结
        await this.handleAuthenticationLocked(originalAuthParam);
        break;

      case 12500010: // 凭据未注册
        await this.handleCredentialNotEnrolled(originalAuthParam);
        break;

      case 12500013: // PIN过期
        await this.handlePinExpired();
        break;

      default:
        console.error(`Unhandled error code: ${error.code}, cannot fallback`);
        this.showFinalFailureMessage();
        break;
    }
  }

  /**
   * 处理权限不足降级方案
   */
  private async handlePermissionDenied(): Promise<void> {
    console.info('Fallback: Request biometric permission');

    // 方案1：请求用户授权权限
    const permissionGranted = await this.requestBiometricPermission();

    if (permissionGranted) {
      console.info('Permission granted, retry authentication');
      // 用户授权后重新发起认证
      await this.retryAuthentication();
    } else {
      console.warn('Permission denied by user, cannot proceed');
      // 用户拒绝授权，提示用户需要权限才能使用认证功能
      this.showPermissionRequiredMessage();
    }
  }

  /**
   * 处理认证类型不支持降级方案
   * @param originalAuthParam 原始认证参数
   */
  private async handleAuthTypeNotSupported(
    originalAuthParam: userAuth.AuthParam
  ): Promise<void> {
    console.info('Fallback: Use supported authentication types only');

    // 方案1：检查设备支持的认证类型
    const supportedTypes = await this.getSupportedAuthTypes();

    if (supportedTypes.length === 0) {
      console.error('No authentication types supported on this device');
      this.showNoSupportedAuthMessage();
      return;
    }

    // 方案2：仅使用支持的认证类型
    const fallbackAuthParam: userAuth.AuthParam = {
      challenge: originalAuthParam.challenge,
      authType: supportedTypes, // 仅使用支持的类型
      authTrustLevel: originalAuthParam.authTrustLevel,
      skipLockedBiometricAuth: originalAuthParam.skipLockedBiometricAuth
    };

    console.info(`Fallback authentication types count: ${supportedTypes.length}`);
    await this.performFallbackAuthentication(fallbackAuthParam);
  }

  /**
   * 处理认证可信等级不支持降级方案
   * @param originalAuthParam 原始认证参数
   */
  private async handleTrustLevelNotSupported(
    originalAuthParam: userAuth.AuthParam
  ): Promise<void> {
    console.info('Fallback: Use lower authentication trust level');

    // 降级方案：逐级降低认证可信等级
    const trustLevels: userAuth.AuthTrustLevel[] = [
      userAuth.AuthTrustLevel.ATL4, // 极高
      userAuth.AuthTrustLevel.ATL3, // 高
      userAuth.AuthTrustLevel.ATL2, // 中
      userAuth.AuthTrustLevel.ATL1 // 低
    ];

    // 找到当前等级的索引
    const currentLevelIndex = trustLevels.indexOf(originalAuthParam.authTrustLevel);

    if (currentLevelIndex === -1 || currentLevelIndex === trustLevels.length - 1) {
      console.error('Cannot find lower trust level');
      this.showNoSupportedTrustLevelMessage();
      return;
    }

    // 使用更低的可信等级
    const lowerLevel = trustLevels[currentLevelIndex + 1];

    const fallbackAuthParam: userAuth.AuthParam = {
      challenge: originalAuthParam.challenge,
      authType: originalAuthParam.authType,
      authTrustLevel: lowerLevel, // 降低可信等级
      skipLockedBiometricAuth: originalAuthParam.skipLockedBiometricAuth
    };

    console.info(`Fallback trust level index: ${currentLevelIndex + 2}`);
    await this.performFallbackAuthentication(fallbackAuthParam);
  }

  /**
   * 处理认证冻结降级方案
   * @param originalAuthParam 原始认证参数
   */
  private async handleAuthenticationLocked(
    originalAuthParam: userAuth.AuthParam
  ): Promise<void> {
    console.info('Fallback: Handle authentication lockout');

    // 查询认证冻结状态（API version 22+）
    const lockStates = await this.queryAuthLockStates(originalAuthParam.authType);

    // 方案1：如果有未冻结的认证类型，使用未冻结的类型
    const unlockedTypes: userAuth.UserAuthType[] = originalAuthParam.authType.filter(
      (authType: userAuth.UserAuthType) => {
        const lockState = lockStates.find((state: AuthLockStateItem) => state.authType === authType);
        return lockState ? !lockState.isLocked : false;
      });

    if (unlockedTypes.length > 0) {
      console.info(`Using unlocked authentication types count: ${unlockedTypes.length}`);

      const fallbackAuthParam: userAuth.AuthParam = {
        challenge: originalAuthParam.challenge,
        authType: unlockedTypes, // 仅使用未冻结的类型
        authTrustLevel: originalAuthParam.authTrustLevel,
        skipLockedBiometricAuth: false // 已跳过冻结类型，无需再次跳过
      };

      await this.performFallbackAuthentication(fallbackAuthParam);
      return;
    }

    // 方案2：所有认证类型都被冻结，等待临时冻结解除
    const temporaryLock = lockStates.find((state: AuthLockStateItem) =>
      state.isLocked && state.lockoutDuration !== userAuth.PERMANENT_LOCKOUT_DURATION);

    if (temporaryLock) {
      console.info(`Waiting for temporary lock to clear: ${temporaryLock.lockoutDuration}ms`);
      await this.waitForLockoutToClear(temporaryLock.lockoutDuration, originalAuthParam);
      return;
    }

    // 方案3：永久冻结，需要PIN解锁
    const permanentLock = lockStates.find((state: AuthLockStateItem) =>
      state.isLocked && state.lockoutDuration === userAuth.PERMANENT_LOCKOUT_DURATION);

    if (permanentLock) {
      console.info('Permanent lock detected, need PIN to unlock');
      this.showPermanentLockMessage();

      // 如果PIN认证未冻结，使用PIN解锁
      if (unlockedTypes.includes(userAuth.UserAuthType.PIN)) {
        await this.performPinUnlock();
      }
      return;
    }

    // 方案4：所有认证类型都冻结且无法解锁
    console.error('All authentication types are locked and cannot be unlocked');
    this.showAllAuthLockedMessage();
  }

  /**
   * 处理凭据未注册降级方案
   * @param originalAuthParam 原始认证参数
   */
  private async handleCredentialNotEnrolled(
    originalAuthParam: userAuth.AuthParam
  ): Promise<void> {
    console.info('Fallback: Handle credential not enrolled');

    // 查询已注册的凭据状态
    const enrolledStates = await this.queryEnrolledStates(originalAuthParam.authType);

    // 方案1：使用已注册的认证类型
    const enrolledTypes: userAuth.UserAuthType[] = originalAuthParam.authType.filter(
      (authType: userAuth.UserAuthType) => {
        const state = enrolledStates.find((s: EnrolledStateItem) => s.authType === authType);
        return state ? state.credentialCount > 0 : false;
      });

    if (enrolledTypes.length > 0) {
      console.info(`Using enrolled authentication types count: ${enrolledTypes.length}`);

      const fallbackAuthParam: userAuth.AuthParam = {
        challenge: originalAuthParam.challenge,
        authType: enrolledTypes, // 仅使用已注册的类型
        authTrustLevel: originalAuthParam.authTrustLevel,
        skipLockedBiometricAuth: originalAuthParam.skipLockedBiometricAuth
      };

      await this.performFallbackAuthentication(fallbackAuthParam);
      return;
    }

    // 方案2：没有任何凭据已注册，提示用户注册
    console.warn('No credential enrolled for any authentication type');
    this.showCredentialEnrollmentPrompt();
  }

  /**
   * 处理PIN过期降级方案
   */
  private async handlePinExpired(): Promise<void> {
    console.info('Fallback: Handle PIN expired');

    // 方案1：提示用户更新PIN
    this.showPinExpiredPrompt();

    // 方案2：使用生物认证（如果可用）
    const fallbackAuthParam: userAuth.AuthParam = {
      challenge: this.generateChallenge(),
      authType: [userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
      authTrustLevel: userAuth.AuthTrustLevel.ATL2,
      skipLockedBiometricAuth: true
    };

    await this.performFallbackAuthentication(fallbackAuthParam);
  }

  /**
   * 执行降级认证
   * @param authParam 降级认证参数
   */
  private async performFallbackAuthentication(authParam: userAuth.AuthParam): Promise<void> {
    try {
      this.retryCount++;

      if (this.retryCount > this.maxRetries) {
        console.error(`Maximum retries (${this.maxRetries}) exceeded, cannot fallback further`);
        this.showFinalFailureMessage();
        return;
      }

      console.info(`Performing fallback authentication (retry ${this.retryCount}/${this.maxRetries})`);

      const widgetParam: userAuth.WidgetParam = {
        title: '请进行身份认证'
      };

      const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);

      userAuthInstance.on('result', {
        onResult(result: userAuth.UserAuthResult) {
          if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
            console.info('Fallback authentication successful');
            userAuthInstance.off('result');
            userAuthInstance.off('authTip');
          } else {
            console.error(`Fallback authentication failed: ${result.result}`);
          }
        }
      });

      userAuthInstance.on('authTip', (authTipInfo: userAuth.AuthTipInfo) => {
        console.info(`Fallback auth tip: ${authTipInfo.tipCode}`);
      });

      userAuthInstance.start();

    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Fallback authentication error: ${err.code} - ${err.message}`);

      // 继续降级处理
      await this.handleAuthenticationFallback(err, authParam);
    }
  }

  /**
   * 等待冻结解除
   * @param lockoutDuration 冻结时长（毫秒）
   * @param authParam 认证参数
   */
  private async waitForLockoutToClear(
    lockoutDuration: number,
    authParam: userAuth.AuthParam
  ): Promise<void> {
    console.info(`Waiting ${lockoutDuration}ms for lockout to clear`);

    // 提示用户等待
    this.showTemporaryLockMessage(lockoutDuration);

    // 等待冻结解除后重新认证
    // 注意：ArkTS 严格模式要求 Promise 必须带类型参数，且回调参数需显式标注类型
    await new Promise<void>((resolve: () => void) => setTimeout(resolve, lockoutDuration));

    console.info('Lockout cleared, retrying authentication');
    await this.performFallbackAuthentication(authParam);
  }

  /**
   * 使用PIN解锁永久冻结
   */
  private async performPinUnlock(): Promise<void> {
    console.info('Performing PIN unlock for permanent lockout');

    const authParam: userAuth.AuthParam = {
      challenge: this.generateChallenge(),
      authType: [userAuth.UserAuthType.PIN],
      authTrustLevel: userAuth.AuthTrustLevel.ATL3
    };

    const widgetParam: userAuth.WidgetParam = {
      title: '请输入密码解锁'
    };

    const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);

    userAuthInstance.on('result', {
      onResult(result: userAuth.UserAuthResult) {
        if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
          console.info('PIN unlock successful, authentication lockout cleared');
          userAuthInstance.off('result');
        } else {
          console.error('PIN unlock failed');
        }
      }
    });

    userAuthInstance.start();
  }

  /**
   * 生成随机挑战值
   */
  private generateChallenge(): Uint8Array {
    const rand = cryptoFramework.createRandom();
    const len: number = 16;
    const randData = rand?.generateRandomSync(len)?.data;

    if (!randData) {
      console.error('Failed to generate random challenge');
      return new Uint8Array([]);
    }

    return randData;
  }

  /**
   * 重试认证
   */
  private async retryAuthentication(): Promise<void> {
    console.info('Retrying authentication after permission granted');
    // 实际应用中，应重新发起完整的认证流程
  }

  /**
   * 辅助方法：查询支持的认证类型
   */
  private async getSupportedAuthTypes(): Promise<userAuth.UserAuthType[]> {
    // 实际应用中，应通过系统API或设备配置查询支持的认证类型
    // 示例：假设所有设备都支持PIN，部分设备支持生物认证
    const supportedTypes: userAuth.UserAuthType[] = [userAuth.UserAuthType.PIN];
    return supportedTypes;
  }

  /**
   * 辅助方法：查询认证冻结状态（API version 22+）
   */
  private async queryAuthLockStates(
    authTypes: userAuth.UserAuthType[]
  ): Promise<AuthLockStateItem[]> {
    const lockStates: AuthLockStateItem[] = [];

    for (const authType of authTypes) {
      try {
        const state = await userAuth.getAuthLockState(authType);
        lockStates.push({
          authType,
          isLocked: state.isLocked,
          lockoutDuration: state.lockoutDuration
        });
      } catch (error) {
        console.error(`Failed to query lock state for ${authType}`);
        // 假设未冻结
        lockStates.push({
          authType,
          isLocked: false,
          lockoutDuration: 0
        });
      }
    }

    return lockStates;
  }

  /**
   * 辅助方法：查询凭据注册状态
   */
  private async queryEnrolledStates(
    authTypes: userAuth.UserAuthType[]
  ): Promise<EnrolledStateItem[]> {
    const enrolledStates: EnrolledStateItem[] = [];

    for (const authType of authTypes) {
      try {
        const state = userAuth.getEnrolledState(authType);
        enrolledStates.push({
          authType,
          credentialCount: state.credentialCount
        });
      } catch (error) {
        console.error(`Failed to query enrolled state for ${authType}`);
        enrolledStates.push({
          authType,
          credentialCount: 0
        });
      }
    }

    return enrolledStates;
  }

  /**
   * 辅助方法：请求权限
   */
  private async requestBiometricPermission(): Promise<boolean> {
    // 实际应用中，应使用权限请求API或引导用户到权限设置
    console.info('Requesting biometric permission');
    return true; // 示例返回已授权
  }

  /**
   * 用户提示方法
   */
  private showPermissionRequiredMessage(): void {
    console.info('User message: Biometric permission is required for authentication');
  }

  private showNoSupportedAuthMessage(): void {
    console.info('User message: No authentication types supported on this device');
  }

  private showNoSupportedTrustLevelMessage(): void {
    console.info('User message: No supported authentication trust level');
  }

  private showPermanentLockMessage(): void {
    console.info('User message: Authentication permanently locked, please use PIN to unlock');
  }

  private showAllAuthLockedMessage(): void {
    console.info('User message: All authentication types are locked, cannot proceed');
  }

  private showCredentialEnrollmentPrompt(): void {
    console.info('User message: Please enroll authentication credential (face or fingerprint) in system settings');
  }

  private showPinExpiredPrompt(): void {
    console.info('User message: PIN has expired, please update in system settings');
  }

  private showTemporaryLockMessage(lockoutDuration: number): void {
    const seconds = Math.ceil(lockoutDuration / 1000);
    console.info(`User message: Authentication temporarily locked, please wait ${seconds} seconds`);
  }

  private showFinalFailureMessage(): void {
    console.info('User message: Authentication failed after all fallback attempts, please try again later');
  }
}

/**
 * 使用示例
 */
export function demonstrateFallbackHandling(): void {
  const fallbackManager = new AuthenticationFallbackManager();

  // 模拟认证失败
  const mockError: BusinessError = {
    code: 12500010, // 凭据未注册
    message: 'The type of credential has not been enrolled',
    name: 'BusinessError'
  };

  const mockAuthParam: userAuth.AuthParam = {
    challenge: new Uint8Array([1, 2, 3, 4]),
    authType: [userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
    authTrustLevel: userAuth.AuthTrustLevel.ATL3,
    skipLockedBiometricAuth: true
  };

  // 执行降级处理
  fallbackManager.handleAuthenticationFallback(mockError, mockAuthParam);
}
