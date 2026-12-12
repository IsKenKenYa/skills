// query-file-tag-promise.ets
// 使用Promise方式查询文件属性标签

import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 使用Promise方式查询文件标签
 * @param filePath 文件绝对路径
 * @returns Promise<void>
 */
async function queryFileTagPromise(filePath: string): Promise<void> {
  try {
    // 创建FileGuard实例
    let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
    
    // 调用queryFileTag接口查询文件标签
    const data: fileGuard.FileTagInfo = await guard.queryFileTag(filePath);
    
    // 成功获取文件标签信息
    console.info(`Succeeded in querying file tag.`);
    console.info(`File path: ${filePath}`);
    console.info(`Security Level: ${data.securityLevel}`);
    console.info(`Tag: ${data.tag}`);
    
    // 解析安全等级
    const levelMap: Map<number, string> = new Map([
      [-1, 'DEFAULT (不生效)'],
      [0, 'EXTERNAL (外部公开)'],
      [1, 'INTERNAL (内部公开)'],
      [2, 'SECRET (秘密)'],
      [3, 'CONFIDENTIAL (机密)'],
      [4, 'TOP_SECRET (绝密)']
    ]);
    
    const levelName: string = levelMap.get(data.securityLevel) || 'UNKNOWN';
    console.info(`Security Level Name: ${levelName}`);
    
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`Failed to query file tag. Code: ${error.code}, message: ${error.message}.`);
  }
}

// 示例调用
export async function examplePromiseQuery(): Promise<void> {
  const filePath: string = '/data/service/el2/test/test.txt';
  await queryFileTagPromise(filePath);
}

/**
 * 主入口函数
 */
@Entry
@Component
struct QueryFileTagPromisePage {
  async build() {
    Column() {
      Button('Query File Tag (Promise)')
        .onClick(async () => {
          await examplePromiseQuery();
        })
        .width('80%')
        .height(50)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}