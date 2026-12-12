import { insightIntent, InsightIntentExecutor } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

// 继承InsightIntentExecutor，实现意图调用（仅可在Stage模型下使用，首批接口从API 11开始支持）
export default class InsightIntentExecutorImpl extends InsightIntentExecutor {
  private static readonly PLAY_MUSIC = 'PlayMusic';
  private static readonly PLAY_MUSIC_LIST = 'PlayMusicList';

  // 重写前台执行方法：目标拉起前台页面时重写onExecuteInUIAbilityForegroundMode；根据意图名称分发处理逻辑
  onExecuteInUIAbilityForegroundMode(name: string, param: Record<string, Object>, pageLoader: window.WindowStage):
    Promise<insightIntent.ExecuteResult> {
    switch (name) {
      case InsightIntentExecutorImpl.PLAY_MUSIC:
        return this.playMusic(param, pageLoader);
      case InsightIntentExecutorImpl.PLAY_MUSIC_LIST:
        return this.playMusicList(param, pageLoader);
      default:
        break;
    }
    const data: insightIntent.ExecuteResult = {
      code: -1,
      result: {
        message: 'unknown intent'
      }
    };
    return Promise.resolve(data);
  }

  private playMusic(param: Record<string, Object>, pageLoader: window.WindowStage): Promise<insightIntent.ExecuteResult> {
    return new Promise((resolve, reject) => {
      let localStorage: LocalStorage = new LocalStorage(param);
      // 拉起对应落地页（如歌曲落地页）
      pageLoader.loadContent('pages/MusicPlay', localStorage)
        .then(() => {
          const items: Array<PlayMusicEntity> = (param.items instanceof Array) ? param.items : [];
          const entityId: string = items[0]?.entityId;
          console.info(`Intent param, entityId: ${entityId}`);
          const data: insightIntent.ExecuteResult = {
            code: 0,
            result: {
              message: 'Intent execute succeed'
            }
          };
          resolve(data);
        })
        .catch((err: BusinessError) => {
          console.error(`Intent execute failed, Code: ${err?.code}, message: ${err?.message}`);
          const data: insightIntent.ExecuteResult = {
            code: -1,
            result: {
              message: 'Intent execute failed'
            }
          };
          reject(data);
        });
    })
  }

  private playMusicList(param: Record<string, Object>, pageLoader: window.WindowStage): Promise<insightIntent.ExecuteResult> {
    return new Promise((resolve, reject) => {
      let localStorage: LocalStorage = new LocalStorage(param);
      pageLoader.loadContent('pages/MusicList', localStorage)
        .then(() => {
          const items: Array<PlayMusicEntity> = (param.items instanceof Array) ? param.items : [];
          console.info(`Intent param, items count: ${items.length}`);
          const data: insightIntent.ExecuteResult = {
            code: 0,
            result: {
              message: 'Intent execute succeed'
            }
          };
          resolve(data);
        })
        .catch((err: BusinessError) => {
          console.error(`Intent execute failed, Code: ${err?.code}, message: ${err?.message}`);
          const data: insightIntent.ExecuteResult = {
            code: -1,
            result: {
              message: 'Intent execute failed'
            }
          };
          reject(data);
        });
    })
  }
}

interface PlayMusicEntity {
  entityId: string;
  displayName?: string;
  artist?: string[];
}

@Entry
@Component
struct Index {
  private context: common.UIAbilityContext = AppStorage.get<common.UIAbilityContext>("Context") as common.UIAbilityContext;

  build() {
    Column() {
      Row() {
        Button('共享播放歌曲意图')
          .onClick(() => {
            this.sharePlayMusicIntent();
          })
      }
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
      .width('100%')
      .height('50%')
    }
    .height('100%')
    .width('100%')
  }

  private sharePlayMusicIntent(): void {
    // 构建PlayMusic意图对象
    let playMusicIntent: insightIntent.InsightIntent = {
      intentName: 'PlayMusic',
      intentVersion: '1.0.1',
      identifier: '52dac3b0-6520-4974-81e5-25f0879449b5',
      intentActionInfo: {
        // actionMode为执行模式，EXECUTED表示已执行
        actionMode: 'EXECUTED',
        executedTimeSlots: {
          executedStartTime: Date.now() - 100000,
          executedEndTime: Date.now()
        },
        currentPercentage: 50
      },
      intentEntityInfo: {
        entityName: 'Music',
        entityId: 'C10194368',
        entityGroupId: '热门歌曲',
        displayName: '测试歌曲1',
        description: '测试歌曲描述',
        logoURL: 'https://example.com/music_logo.png',
        keywords: ['流行', '华语'],
        rankingHint: 99,
        expirationTime: Date.now() + 86400000,
        metadataModificationTime: Date.now(),
        activityType: ['音乐', '娱乐'],
        artist: ['测试歌手1'],
        albumName: '测试专辑',
        duration: 244000,
        playCount: 100000,
        musicalGenre: ['流行', '华语'],
        isPublicData: false
      }
    };

    // 共享已执行或预期的InsightIntent（每次最多50KB，每个应用每天最多20次）
    insightIntent.shareIntent(this.context, [playMusicIntent]).then(() => {
      console.info('shareIntent succeed');
    }).catch((err: BusinessError) => {
      console.error(`shareIntent failed, Code: ${err?.code}, message: ${err?.message}`);
    });
  }

  private deleteIntent(): void {
    // 按identifier删除指定意图记录
    insightIntent.deleteIntent(this.context, 'PlayMusic', ['52dac3b0-6520-4974-81e5-25f0879449b5']).then(() => {
      console.info('deleteIntent succeed');
    }).catch((err: BusinessError) => {
      console.error(`deleteIntent failed, Code: ${err?.code}, message: ${err?.message}`);
    });
  }

  private getSid(): void {
    // 获取Service Open ID（renew为false优先取本地SID，为true从云端获取新SID；起始版本5.0.0(12)）
    insightIntent.getSid(this.context, false).then((sid: string) => {
      console.info(`getSid succeed, SID: ${sid}`);
    }).catch((err: BusinessError) => {
      console.error(`getSid failed, Code: ${err?.code}, message: ${err?.message}`);
    });
  }
}
