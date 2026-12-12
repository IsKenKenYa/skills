import { authentication } from '@kit.AccountKit';
import { gamePlayer } from '@kit.GameServiceKit';
import { common, UIAbility } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError, Callback } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';
import { util } from '@kit.ArkTS';

export default class EntryAbility extends UIAbility {
  private playerChangedEventCallback: Callback<gamePlayer.PlayerChangedResult> | null = null;

  // 页面加载成功后初始化游戏服务（init必须在onWindowStageCreate页面加载成功后调用）
  onWindowStageCreate(windowStage: window.WindowStage) {
    windowStage.loadContent('pages/index', (err, data) => {
      if (err) {
        hilog.error(0x0000, 'testTag', `Failed to load content. Code: ${err.code}, message: ${err.message}`);
        return;
      }
      this.initGameService();
    });
  }

  // 初始化Game Service Kit，初始化后会弹出华为隐私协议窗口，用户同意后才能继续
  private initGameService(): void {
    try {
      // 游戏启动时初始化Game Service Kit，使用Promise异步回调
      gamePlayer.init(this.context, () => {
        hilog.info(0x0000, 'testTag', 'Succeeded in initializing.');
        this.registerPlayerChangedEvent();
      });
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'testTag', `Failed to init. Code: ${err.code}, message: ${err.message}`);
    }
  }

  // 注册玩家账号切换事件监听，用户切换华为账号或游戏账号时触发
  private registerPlayerChangedEvent(): void {
    this.playerChangedEventCallback = (result: gamePlayer.PlayerChangedResult) => {
      // SWITCH_GAME_ACCOUNT表示玩家切换游戏账号
      if (result.event === gamePlayer.PlayerChangedEvent.SWITCH_GAME_ACCOUNT) {
        hilog.info(0x0000, 'testTag', 'Game account switched.');
        this.clearLocalCache();
        // 重新调用联合登录，showLoginDialog设置为true强制弹出面板
        this.showUnionLoginPanel(true);
      }
    };
    try {
      gamePlayer.on('playerChanged', this.playerChangedEventCallback);
      hilog.info(0x0000, 'testTag', 'Succeeded in registering player changed event.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'testTag', `Failed to register. Code: ${err.code}, message: ${err.message}`);
    }
  }

  private clearLocalCache(): void {
    hilog.info(0x0000, 'testTag', 'Clearing local cache...');
  }

  // 调用联合登录接口，获取玩家标识gamePlayerId
  private showUnionLoginPanel(forceShow: boolean): void {
    // 联合登录参数：showLoginDialog为true强制弹出面板，thirdAccountInfos空数组表示仅华为账号登录
    let request: gamePlayer.UnionLoginParam = {
      showLoginDialog: forceShow,
      thirdAccountInfos: []
    };
    try {
      gamePlayer.unionLogin(this.context, request)
        .then((result: gamePlayer.UnionLoginResult) => {
          hilog.info(0x0000, 'testTag', `Succeeded in logging in. Account: ${result.accountName}`);
          // accountIdentifier为"hw_account"表示玩家选择华为账号登录
          if (result.accountIdentifier === 'hw_account') {
            // 获取玩家标识gamePlayerId进行合规校验
            this.verifyPlayer(result.localPlayer?.gamePlayerId || '');
          } else {
            hilog.error(0x0000, 'testTag', 'Non-Huawei account login detected.');
          }
        })
        .catch((error: BusinessError) => {
          hilog.error(0x0000, 'testTag', `Failed to login. Code: ${error.code}, message: ${error.message}`);
        });
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'testTag', `Failed to login. Code: ${err.code}, message: ${err.message}`);
    }
  }

  // 合规校验（实名认证与未成年人防沉迷），华为账号登录时thirdOpenId传空字符串
  private verifyPlayer(gamePlayerId: string): void {
    // 华为账号合规校验时无需传isRealName、isAdult、ageRange参数
    let request: gamePlayer.ThirdUserInfo = {
      thirdOpenId: '',
      isRealName: true
    };
    try {
      gamePlayer.verifyLocalPlayer(this.context, request)
        .then(() => {
          hilog.info(0x0000, 'testTag', 'Player verification succeeded.');
          this.savePlayerRole(gamePlayerId);
        })
        .catch((error: BusinessError) => {
          hilog.error(0x0000, 'testTag', `Failed to verify. Code: ${error.code}, message: ${error.message}`);
          // 1002000004：用户取消实名认证或未实名，禁止进入游戏
          if (error.code === 1002000004) {
            hilog.error(0x0000, 'testTag', 'User canceled real name authentication.');
          } else if (error.code === 1002000006) {
            // 1002000006：未成年且不在可游戏时间，强制退出游戏
            hilog.error(0x0000, 'testTag', 'User is underage and has no playable time.');
          }
        });
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'testTag', `Failed to verify. Code: ${err.code}, message: ${err.message}`);
    }
  }

  // 上报玩家角色信息，无角色系统时roleId传"0"，roleName传"default"
  private savePlayerRole(gamePlayerId: string): void {
    let request: gamePlayer.GSKPlayerRole = {
      roleId: '0',
      roleName: 'default',
      serverId: 'server001',
      serverName: 'Server 001',
      gamePlayerId: gamePlayerId
    };
    try {
      gamePlayer.savePlayerRole(this.context, request)
        .then(() => {
          hilog.info(0x0000, 'testTag', 'Player role saved successfully.');
        });
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'testTag', `Failed to save. Code: ${err.code}, message: ${err.message}`);
    }
  }

  // 获取Authorization Code用于服务端核验，有效期5分钟且仅能使用一次
  private getAuthorizationCode(): void {
    // 创建华为账号登录请求
    let loginRequest = new authentication.HuaweiIDProvider().createLoginWithHuaweiIDRequest();
    // 设置state用于防跨站攻击
    loginRequest.state = util.generateRandomUUID();
    try {
      let controller = new authentication.AuthenticationController(this.context);
      controller.executeRequest(loginRequest, (err, data) => {
        if (err) {
          hilog.error(0x0000, 'testTag', `Failed to get authorization code. Code: ${err.code}, message: ${err.message}`);
          return;
        }
        let loginWithHuaweiIDResponse = data as authentication.LoginWithHuaweiIDResponse;
        let state = loginWithHuaweiIDResponse.state;
        // 校验state一致性，防止跨站攻击
        if (state != undefined && loginRequest.state != state) {
          hilog.error(0x0000, 'testTag', 'Failed to login. State is different.');
          return;
        }
        hilog.info(0x0000, 'testTag', 'Succeeded in getting authorization code.');
        let loginWithHuaweiIDCredential = loginWithHuaweiIDResponse.data!;
        // Authorization Code有效期5分钟且仅能使用一次
        let authorizationCode = loginWithHuaweiIDCredential.authorizationCode;
        this.sendToServer(authorizationCode);
      });
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'testTag', `Failed to get authorization code. Code: ${err.code}, message: ${err.message}`);
    }
  }

  private sendToServer(authorizationCode: string): void {
    hilog.info(0x0000, 'testTag', `Sending authorization code to server: ${authorizationCode}`);
  }

  // 销毁时取消注册玩家账号切换事件监听
  onDestroy(): void {
    if (this.playerChangedEventCallback) {
      gamePlayer.off('playerChanged', this.playerChangedEventCallback);
    }
  }
}