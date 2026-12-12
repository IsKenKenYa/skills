// EntryAbility.ets
// RAG 知识问答应用入口 Ability。
// 职责：应用启动时创建 RagSession、初始化知识库数据；应用关闭时释放会话与数据库。
// 依赖：@kit.DataAugmentationKit（rag）、@kit.AbilityKit、@kit.PerformanceAnalysisKit
import { AbilityConstant, UIAbility, Want, common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import SetUp from '../entryability/SetUp';
import Config from '../entryability/Config';
import { rag } from '@kit.DataAugmentationKit';

const DOMAIN = 0x0000;
const TAG = 'EntryAbility';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading the content.');
    });
    // 将全局 context 存入 AppStorage，供 SetUp / Config 等模块使用
    AppStorage.setOrCreate<common.UIAbilityContext>('Context', this.context);

    // 1. 初始化知识库表并插入示例数据（触发知识加工生成知识库）
    let setUp: SetUp = new SetUp();
    setUp.initTable().then(() => {
      setUp.insertData();
      AppStorage.setOrCreate<SetUp>('SetUpObject', setUp);
    });

    // 2. 创建 RagSession 并存入 AppStorage
    let config: Config = new Config();
    // 获得一个会话用于进行知识问答，不支持多线程调用
    rag.createRagSession(this.context, config.getRAGConfig()).then((data: rag.RagSession) => {
      AppStorage.setOrCreate<rag.RagSession>('RagSessionObject', data);
      hilog.info(DOMAIN, TAG, 'createRagSession success.');
    }).catch((err: BusinessError) => {
      hilog.error(DOMAIN, TAG, `createRagSession failed, code is ${err.code}, message is ${err.message}.`);
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageDestroy');
    // 释放 RagSession，在onWindowStageDestroy中调用session.close()
    const session = AppStorage.get<rag.RagSession>('RagSessionObject') as rag.RagSession;
    session?.close().catch(() => {
      hilog.error(DOMAIN, TAG, 'close rag session failed');
    });
    // 关闭数据库连接
    const setup = AppStorage.get<SetUp>('SetUpObject') as SetUp;
    setup?.closeStore();
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onBackground');
  }
}
