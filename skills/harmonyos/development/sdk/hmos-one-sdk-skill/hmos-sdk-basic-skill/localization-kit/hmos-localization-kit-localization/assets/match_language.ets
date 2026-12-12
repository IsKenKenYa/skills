import { i18n } from '@kit.LocalizationKit';
import { BusinessError } from '@kit.BasicServicesKit';

function matchLanguageBySimplified(): string {
  try {
    // getSimplifiedLanguage()：获取系统语言的简化表示（如zh-Hans-CN简化为zh）
    const systemLanguage = i18n.System.getSimplifiedLanguage();
    console.info(`Simplified system language: ${systemLanguage}`);
    
    // languagesList：根据应用实际支持的语言配置，不需要区分繁体中文变体时可合并
    const languagesList = ['zh-Hans', 'zh-Hant-HK', 'zh-Hant-TW', 'en', 'ja', 'ko'];
    // getBestMatchLocale(language, list)：从应用支持的语言列表中匹配最佳语言，避免硬编码比较语言码
    // 不要通过硬编码方式直接比较语言码（如 if (lang === 'zh')），getBestMatchLocale会根据语言、脚本、地区进行智能匹配
    const matchedLanguage = i18n.I18NUtil.getBestMatchLocale(systemLanguage, languagesList);
    
    console.info(`Matched language: ${matchedLanguage}`);
    return matchedLanguage;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to match language, error code: ${err.code}, message: ${err.message}`);
    // 匹配失败时返回list中的最后一项或触发default逻辑
    return 'default';
  }
}

function matchLanguageWithCustomList(customLanguages: string[]): string {
  try {
    const systemLanguage = i18n.System.getSimplifiedLanguage();
    const matchedLanguage = i18n.I18NUtil.getBestMatchLocale(systemLanguage, customLanguages);
    
    console.info(`Matched language from custom list: ${matchedLanguage}`);
    return matchedLanguage;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to match language with custom list, error code: ${err.code}, message: ${err.message}`);
    return 'default';
  }
}

function getLanguageInfo(): void {
  try {
    const simplifiedLanguage = i18n.System.getSimplifiedLanguage('zh-Hans-CN');
    console.info(`Simplified language for zh-Hans-CN: ${simplifiedLanguage}`);
    
    const simplifiedLanguageDefault = i18n.System.getSimplifiedLanguage();
    console.info(`Simplified system language: ${simplifiedLanguageDefault}`);
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to get language info, error code: ${err.code}, message: ${err.message}`);
  }
}

export { matchLanguageBySimplified, matchLanguageWithCustomList, getLanguageInfo };
