/**
 * 输入法应用沉浸模式示例
 * 本示例演示输入法应用如何创建面板、订阅事件并设置沉浸模式
 */

import { inputMethodEngine } from '@kit.IMEKit';
import { InputMethodExtensionAbility } from '@kit.IMEKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { ConfigurationConstant } from '@kit.AbilityKit';

export default class InputMethodAppExample extends InputMethodExtensionAbility {
  private panel: inputMethodEngine.Panel | undefined = undefined;
  private keyboardDelegate: inputMethodEngine.KeyboardDelegate | undefined = undefined;

  /**
   * 输入法应用创建时调用
   */
  onCreate(want: Want): void {
    console.info('InputMethodExtensionAbility onCreate');
    
    // 获取KeyboardDelegate实例
    this.keyboardDelegate = inputMethodEngine.getKeyboardDelegate();
    
    // 订阅编辑框属性变化事件
    this.subscribeEditorAttributeChanged();
    
    // 创建输入法面板
    this.createInputMethodPanel();
  }

  /**
   * 创建输入法面板
   */
  private async createInputMethodPanel(): Promise<void> {
    const panelInfo: inputMethodEngine.PanelInfo = {
      type: inputMethodEngine.PanelType.SOFT_KEYBOARD,
      flag: inputMethodEngine.PanelFlag.FLG_FIXED
    };

    try {
      // 使用Promise方式创建Panel
      this.panel = await inputMethodEngine.getInputMethodAbility()
        .createPanel(this.context, panelInfo);
      
      console.info('Succeed in creating panel');
      
      // 设置面板UI内容
      await this.panel.setUiContent('pages/Index');
      
    } catch (error) {
      const err = error as BusinessError;
      console.error(`Failed to create panel. Code: ${err.code}, Message: ${err.message}`);
      
      // 错误处理
      switch (err.code) {
        case 401:
          console.error('参数错误：必要参数未指定或参数类型不正确');
          break;
        case 12800004:
          console.error('非输入法应用调用：仅支持输入法应用调用此接口');
          break;
        default:
          console.error(`未知错误：${err.message}`);
      }
    }
  }

  /**
   * 订阅编辑框属性变化事件
   */
  private subscribeEditorAttributeChanged(): void {
    if (!this.keyboardDelegate) {
      console.error('KeyboardDelegate instance is null');
      return;
    }

    this.keyboardDelegate.on(
      'editorAttributeChanged',
      (attr: inputMethodEngine.EditorAttribute) => {
        console.info(`Received editorAttributeChanged event`);
        console.info(`  immersiveMode: ${attr.immersiveMode}`);
        console.info(`  inputPattern: ${attr.inputPattern}`);
        console.info(`  enterKeyType: ${attr.enterKeyType}`);
        
        // 处理沉浸模式
        this.handleImmersiveMode(attr);
      }
    );
  }

  /**
   * 处理沉浸模式
   */
  private handleImmersiveMode(attr: inputMethodEngine.EditorAttribute): void {
    if (!this.panel) {
      console.warn('Panel instance is null, cannot set immersive mode');
      return;
    }

    // immersiveMode: 1表示IMMERSIVE，0表示NONE_IMMERSIVE
    if (attr.immersiveMode === 1) {
      console.info('Foreground app expects IMMERSIVE mode');
      
      // 获取系统主题模式
      const systemTheme = this.getSystemTheme();
      
      // 根据系统主题决定沉浸模式类型
      const immersiveMode = systemTheme === 'dark' 
        ? inputMethodEngine.ImmersiveMode.DARK_IMMERSIVE 
        : inputMethodEngine.ImmersiveMode.LIGHT_IMMERSIVE;
      
      // 设置沉浸模式
      this.panel.setImmersiveMode(immersiveMode);
      
      const currentMode = this.panel.getImmersiveMode();
      console.info(`Set immersive mode: ${currentMode}`);
      
    } else {
      console.info('Foreground app expects NONE_IMMERSIVE mode');
      
      // 设置非沉浸模式
      this.panel.setImmersiveMode(inputMethodEngine.ImmersiveMode.NONE_IMMERSIVE);
    }
  }

  /**
   * 获取系统主题模式
   */
  private getSystemTheme(): 'light' | 'dark' {
    // 从系统配置获取主题模式
    const config = this.context.config;
    
    if (config && config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK) {
      return 'dark';
    }
    
    return 'light';
  }

  /**
   * 输入法应用销毁时调用
   */
  onDestroy(): void {
    console.info('InputMethodExtensionAbility onDestroy');
    
    // 取消订阅事件
    if (this.keyboardDelegate) {
      this.keyboardDelegate.off('editorAttributeChanged');
    }
    
    // 销毁面板
    if (this.panel) {
      inputMethodEngine.getInputMethodAbility().destroyPanel(this.panel)
        .then(() => {
          console.info('Succeed in destroying panel');
        })
        .catch((err: BusinessError) => {
          console.error(`Failed to destroy panel. Code: ${err.code}, Message: ${err.message}`);
        });
    }
  }
}

/**
 * 注意事项：
 * 1. 必须在InputMethodExtensionAbility.onCreate中创建Panel
 * 2. Panel只能创建一个软键盘类型
 * 3. editorAttributeChanged事件必须订阅才能收到前台应用的沉浸模式信息
 * 4. 收到IMMERSIVE模式时，不能直接设置IMMERSIVE给输入法框架
 * 5. 必须根据系统主题选择LIGHT_IMMERSIVE或DARK_IMMERSIVE
 * 6. Panel实例必须在createPanel成功后才能使用
 * 7. onDestroy中需要取消订阅和销毁面板
 */