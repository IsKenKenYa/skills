/**
 * 完整流程示例
 * 本示例演示前台应用和输入法应用之间完整的沉浸模式通信流程
 */

// ========== 前台应用部分 ==========

import { TextArea, KeyboardAppearance, Column, Row, Button, Text, Slider } from '@kit.ArkUI';

@Entry
@Component
struct ForegroundAppComplete {
  @State textContent: string = '';
  @State immersiveLevel: number = 0; // 0: NONE_IMMERSIVE, 1: IMMERSIVE
  @State messageCount: number = 0;

  build() {
    Column({ space: 15 }) {
      Text('前台应用沉浸模式演示')
        .fontSize(24)
        .fontWeight(FontWeight.Bold);

      // 沉浸模式控制
      Row({ space: 10 }) {
        Text('沉浸模式:');
        Button('非沉浸')
          .onClick(() => {
            this.immersiveLevel = 0;
            console.info('Set to NONE_IMMERSIVE mode');
          });
        Button('沉浸')
          .onClick(() => {
            this.immersiveLevel = 1;
            console.info('Set to IMMERSIVE mode');
          });
      };

      // 消息计数器
      Text(`输入消息数: ${this.messageCount}`)
        .fontSize(16);

      // 主编辑框
      TextArea({ 
        placeholder: '请输入内容...', 
        text: this.textContent 
      })
        .width('100%')
        .height(150)
        .keyboardAppearance(
          this.immersiveLevel === 1 
            ? KeyboardAppearance.IMMERSIVE 
            : KeyboardAppearance.NONE_IMMERSIVE
        )
        .onChange((value: string) => {
          this.textContent = value;
          this.messageCount++;
          console.info(`Message #${this.messageCount}: ${value}`);
        });

      // 滑块控制沉浸程度
      Row({ space: 10 }) {
        Text('沉浸程度:');
        Slider({
          value: this.immersiveLevel,
          min: 0,
          max: 1,
          step: 1,
          style: SliderStyle.OutSet
        })
          .blockColor('#007DFF')
          .onChange((value: number) => {
            this.immersiveLevel = value;
            console.info(`Immersive level: ${value}`);
          });
      };
    }
    .padding(20)
    .width('100%')
    .height('100%');
  }
}

// ========== 输入法应用部分 ==========

import { inputMethodEngine } from '@kit.IMEKit';
import { InputMethodExtensionAbility, Want } from '@kit.IMEKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { ConfigurationConstant } from '@kit.AbilityKit';
import { Column, Text, Grid, GridItem } from '@kit.ArkUI';

export default class InputMethodAppComplete extends InputMethodExtensionAbility {
  private panel: inputMethodEngine.Panel | undefined = undefined;
  private keyboardDelegate: inputMethodEngine.KeyboardDelegate | undefined = undefined;
  private currentImmersiveMode: inputMethodEngine.ImmersiveMode = 
    inputMethodEngine.ImmersiveMode.NONE_IMMERSIVE;

  onCreate(want: Want): void {
    console.info('=== InputMethodExtensionAbility onCreate ===');
    
    // 步骤1: 获取KeyboardDelegate
    this.keyboardDelegate = inputMethodEngine.getKeyboardDelegate();
    console.info('Step 1: KeyboardDelegate obtained');
    
    // 步骤2: 订阅编辑框属性变化
    this.subscribeEditorAttributeChanged();
    console.info('Step 2: EditorAttributeChanged event subscribed');
    
    // 步骤3: 创建输入法面板
    this.createInputMethodPanel();
    console.info('Step 3: InputMethodPanel creation initiated');
  }

  private async createInputMethodPanel(): Promise<void> {
    const panelInfo: inputMethodEngine.PanelInfo = {
      type: inputMethodEngine.PanelType.SOFT_KEYBOARD,
      flag: inputMethodEngine.PanelFlag.FLG_FIXED
    };

    try {
      this.panel = await inputMethodEngine.getInputMethodAbility()
        .createPanel(this.context, panelInfo);
      
      console.info('✓ Panel created successfully');
      
      // 设置键盘UI
      await this.panel.setUiContent('pages/KeyboardPage');
      
      // 设置默认沉浸模式
      this.panel.setImmersiveMode(inputMethodEngine.ImmersiveMode.NONE_IMMERSIVE);
      this.currentImmersiveMode = this.panel.getImmersiveMode();
      
      console.info(`✓ Default immersive mode: ${this.currentImmersiveMode}`);
      
    } catch (error) {
      const err = error as BusinessError;
      console.error(`✗ Panel creation failed. Code: ${err.code}`);
      this.handlePanelCreationError(err);
    }
  }

  private handlePanelCreationError(err: BusinessError): void {
    switch (err.code) {
      case 401:
        console.error('Error: Invalid parameters (context or PanelInfo)');
        break;
      case 12800004:
        console.error('Error: Not an input method application');
        break;
      default:
        console.error(`Error: Unknown error - ${err.message}`);
    }
  }

  private subscribeEditorAttributeChanged(): void {
    if (!this.keyboardDelegate) {
      console.error('✗ KeyboardDelegate not available');
      return;
    }

    this.keyboardDelegate.on(
      'editorAttributeChanged',
      (attr: inputMethodEngine.EditorAttribute) => {
        console.info('=== EditorAttributeChanged Event Received ===');
        console.info(`  immersiveMode: ${attr.immersiveMode} (${attr.immersiveMode === 1 ? 'IMMERSIVE' : 'NONE_IMMERSIVE'})`);
        console.info(`  inputPattern: ${attr.inputPattern}`);
        console.info(`  enterKeyType: ${attr.enterKeyType}`);
        
        // 步骤4: 处理沉浸模式
        this.handleImmersiveMode(attr);
      }
    );
  }

  private handleImmersiveMode(attr: inputMethodEngine.EditorAttribute): void {
    if (!this.panel) {
      console.warn('✗ Panel not available, cannot set immersive mode');
      return;
    }

    console.info('=== Handling Immersive Mode ===');

    if (attr.immersiveMode === 1) {
      // 前台应用期望沉浸模式
      console.info('Step 4a: Foreground app expects IMMERSIVE mode');
      
      // 步骤5: 获取系统主题
      const systemTheme = this.getSystemTheme();
      console.info(`Step 5: System theme detected: ${systemTheme}`);
      
      // 步骤6: 选择沉浸模式类型
      const immersiveMode = systemTheme === 'dark' 
        ? inputMethodEngine.ImmersiveMode.DARK_IMMERSIVE 
        : inputMethodEngine.ImmersiveMode.LIGHT_IMMERSIVE;
      
      console.info(`Step 6: Selected immersive mode: ${immersiveMode}`);
      
      // 步骤7: 设置沉浸模式
      this.panel.setImmersiveMode(immersiveMode);
      this.currentImmersiveMode = this.panel.getImmersiveMode();
      
      console.info(`✓ Step 7: Immersive mode set to: ${this.currentImmersiveMode}`);
      
    } else {
      // 前台应用不期望沉浸模式
      console.info('Step 4b: Foreground app expects NONE_IMMERSIVE mode');
      
      this.panel.setImmersiveMode(inputMethodEngine.ImmersiveMode.NONE_IMMERSIVE);
      this.currentImmersiveMode = this.panel.getImmersiveMode();
      
      console.info(`✓ Immersive mode set to: NONE_IMMERSIVE`);
    }

    // 步骤8: 输出最终状态
    this.reportFinalStatus();
  }

  private getSystemTheme(): 'light' | 'dark' {
    const config = this.context.config;
    
    if (config && config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK) {
      console.info('System is in dark mode');
      return 'dark';
    }
    
    console.info('System is in light mode');
    return 'light';
  }

  private reportFinalStatus(): void {
    const status = {
      panelCreated: this.panel !== undefined,
      currentImmersiveMode: this.currentImmersiveMode,
      systemTheme: this.getSystemTheme(),
      timestamp: new Date().toISOString()
    };

    console.info('=== Final Status Report ===');
    console.info(JSON.stringify(status, null, 2));
  }

  onDestroy(): void {
    console.info('=== InputMethodExtensionAbility onDestroy ===');
    
    // 清理资源
    if (this.keyboardDelegate) {
      this.keyboardDelegate.off('editorAttributeChanged');
      console.info('✓ EditorAttributeChanged event unsubscribed');
    }
    
    if (this.panel) {
      inputMethodEngine.getInputMethodAbility().destroyPanel(this.panel)
        .then(() => {
          console.info('✓ Panel destroyed successfully');
        })
        .catch((err: BusinessError) => {
          console.error(`✗ Panel destruction failed. Code: ${err.code}`);
        });
    }
  }
}

/**
 * 完整流程步骤总结：
 * 
 * 前台应用：
 * 1. 设置编辑框keyboardAppearance属性（IMMERSIVE或NONE_IMMERSIVE）
 * 2. 用户输入触发输入法拉起
 * 3. 输入法框架将前台应用期望的沉浸模式传递给输入法应用
 * 
 * 输入法应用：
 * 1. onCreate中获取KeyboardDelegate实例
 * 2. 订阅editorAttributeChanged事件
 * 3. 创建输入法Panel（createPanel）
 * 4. 收到editorAttributeChanged事件，获取immersiveMode
 * 5. 获取系统主题模式（light或dark）
 * 6. 根据immersiveMode和系统主题选择最终沉浸模式
 * 7. 调用Panel.setImmersiveMode设置最终沉浸模式
 * 8. 输出最终状态报告
 * 
 * 关键约束：
 * - IMMERSIVE模式不能直接设置给输入法框架
 * - 必须根据系统主题选择LIGHT_IMMERSIVE或DARK_IMMERSIVE
 * - Panel实例必须在createPanel成功后才能使用
 * - 必须在InputMethodExtensionAbility中调用createPanel
 */