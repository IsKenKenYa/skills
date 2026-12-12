import { Want } from '@kit.AbilityKit';
import { formBindingData, FormExtensionAbility } from '@kit.FormKit';

// 卡片意图调用：在FormExtensionAbility中从want获取意图名与执行参数，用于卡片展示
export default class LoadCardFormAbility extends FormExtensionAbility {
  // 预定义keyName：意图名
  private static readonly NAME = 'ohos.insightIntent.executeParam.name';
  // 预定义keyName：意图执行参数
  private static readonly PARAM = 'ohos.insightIntent.executeParam.param';
  private static readonly PLAY_MUSIC = 'PlayMusic';

  // 在onAddForm中获取运行态意图框架传入的意图名和意图执行参数，通过意图名称识别PlayMusic意图
  onAddForm(want: Want): formBindingData.FormBindingData {
    let formData: Record<string, string | number | string[]> = {};

    if (want?.parameters?.[LoadCardFormAbility.NAME] != undefined) {
      // 意图名
      const intentName = want.parameters[LoadCardFormAbility.NAME] as string;
      console.info(`intentName is ${intentName}`);
      
      if (intentName === LoadCardFormAbility.PLAY_MUSIC) {
        formData.intentName = intentName;
      }
    }
    
    if (want?.parameters?.[LoadCardFormAbility.PARAM] != undefined) {
      // 意图执行参数，从其中解析具体意图执行参数用于卡片内容展示
      const executeParameter = want.parameters[LoadCardFormAbility.PARAM];
      console.info(`executeParameter is ${JSON.stringify(executeParameter)}`);
      
      if (executeParameter && typeof executeParameter === 'object') {
        const param = executeParameter as Record<string, Object>;
        const items = param.items;
        
        if (items && Array.isArray(items) && items.length > 0) {
          const firstItem = items[0] as PlayMusicEntity;
          formData.entityId = firstItem.entityId;
          formData.displayName = firstItem.displayName || '未知歌曲';
          formData.artist = firstItem.artist ? firstItem.artist.join(',') : '未知歌手';
        }
      }
    }
    
    return formBindingData.createFormBindingData(formData);
  }

  onUpdateForm(formId: string): void {
    let formData: Record<string, string> = {
      updateMessage: 'Form updated'
    };
    formBindingData.updateForm(formBindingData.createFormBindingData(formData), formId);
  }

  onRemoveForm(formId: string): void {
    console.info(`Form removed: ${formId}`);
  }
}

interface PlayMusicEntity {
  entityId: string;
  displayName?: string;
  artist?: string[];
}
