import { gamePerformance } from '@kit.GameServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

export class GamePerformanceReport {
  // 上报游戏包信息（messageType:0标识游戏包体消息），包含包名、版本号、引擎类型等
  async reportGamePackageInfo(bundleName: string, appVersion: string): Promise<void> {
    let gamePackageInfo: gamePerformance.GamePackageInfo = {
      messageType: 0,
      bundleName: bundleName,
      appVersion: appVersion,
      engineType: 1,
      engineVersion: '2023.1',
      gameType: 3,
      vulkanSupported: true
    };

    try {
      // 更新游戏信息，使用Promise异步回调
      await gamePerformance.updateGameInfo(gamePackageInfo);
      hilog.info(0x0001, 'GamePerformanceReport', 'Succeeded in reporting game package info.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceReport', `Failed to report. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 上报游戏配置信息（messageType:1标识游戏设置消息），包含画质、帧率、分辨率、特效开关等
  async reportGameConfigInfo(): Promise<void> {
    let gameConfigInfo: gamePerformance.GameConfigInfo = {
      messageType: 1,
      maxPictureQualityLevel: 5,
      currentPictureQualityLevel: 3,
      maxFrameRate: 60,
      currentFrameRate: 30,
      maxResolution: '1920x1080',
      currentResolution: '1280x720',
      antiAliasing: true,
      shadow: false,
      multithreading: true,
      particle: true,
      hdMode: false
    };

    try {
      await gamePerformance.updateGameInfo(gameConfigInfo);
      hilog.info(0x0001, 'GamePerformanceReport', 'Succeeded in reporting game config info.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceReport', `Failed to report. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 上报游戏场景信息（messageType:2标识游戏场景消息），包含场景ID、重要程度、推荐资源等级等
  async reportGameSceneInfo(sceneID: number, importanceLevel: number): Promise<void> {
    let gameSceneInfo: gamePerformance.GameSceneInfo = {
      messageType: 2,
      sceneID: sceneID,
      importanceLevel: importanceLevel,
      description: 'Game battle scene',
      subSceneID: 1,
      subDescription: 'Team battle',
      sceneFrequency: 10,
      sceneTime: 300000,
      recommendedCpuLevel: 3,
      recommendedGpuLevel: 3,
      recommendedDdrLevel: 2,
      recommendedFps: 60,
      maxFps: 60,
      currentFps: 55,
      keyThread: 'render|main|logic|game',
      drawCallCount: 1500,
      vertexCount: 500000,
      triangleCount: 300000,
      shaderCount: 50,
      textureCount: 100,
      meshCount: 200,
      channelCount: 10,
      participantCount: 10
    };

    try {
      await gamePerformance.updateGameInfo(gameSceneInfo);
      hilog.info(0x0001, 'GamePerformanceReport', 'Succeeded in reporting game scene info.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceReport', `Failed to report. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 上报游戏网络信息（messageType:3标识游戏网络状态消息），包含网络时延和负载等级
  async reportGameNetInfo(netLatency: string, netLoad: number): Promise<void> {
    let gameNetInfo: gamePerformance.GameNetInfo = {
      messageType: 3,
      netLatency: netLatency,
      netLoad: netLoad
    };

    try {
      await gamePerformance.updateGameInfo(gameNetInfo);
      hilog.info(0x0001, 'GamePerformanceReport', 'Succeeded in reporting game network info.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceReport', `Failed to report. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 上报游戏玩家信息（messageType:4标识游戏玩家信息），gamePlayerId、teamPlayerId和thirdOpenId不能同时为空
  async reportGamePlayerInfo(gamePlayerId: string, teamPlayerId: string): Promise<void> {
    let gamePlayerInfo: gamePerformance.GamePlayerInfo = {
      messageType: 4,
      gamePlayerId: gamePlayerId,
      teamPlayerId: teamPlayerId,
      thirdOpenId: 'open123456'
    };

    try {
      await gamePerformance.updateGameInfo(gamePlayerInfo);
      hilog.info(0x0001, 'GamePerformanceReport', 'Succeeded in reporting game player info.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceReport', `Failed to report. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 上报带标签的游戏自定义数据，键长度[0,128]，值长度[0,1024]，单次Record数量[1,100]
  reportCustomData(customData: Record<string, string>): void {
    try {
      // 上报带崩溃标签的自定义数据
      gamePerformance.addGameCustomData(customData, gamePerformance.GameCustomTag.CRASH);
      hilog.info(0x0001, 'GamePerformanceReport', 'Succeeded in reporting custom data.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceReport', `Failed to report. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }
}