/**
 * 前台应用沉浸模式示例
 * 本示例演示前台应用如何设置编辑框的沉浸模式属性
 */

import { TextArea, KeyboardAppearance, TextInput, Column, Button } from '@kit.ArkUI';

@Entry
@Component
struct ForegroundAppExample {
  @State textContent: string = '';
  @State isImmersive: boolean = true;

  build() {
    Column({ space: 20 }) {
      // 沉浸模式示例
      TextArea({ placeholder: '沉浸模式编辑框', text: this.textContent })
        .width('100%')
        .height(100)
        .keyboardAppearance(KeyboardAppearance.IMMERSIVE)  // 设置沉浸模式
        .onChange((value: string) => {
          this.textContent = value;
          console.info(`Text changed: ${value}`);
        });

      // 非沉浸模式示例
      TextInput({ placeholder: '非沉浸模式输入框' })
        .width('100%')
        .keyboardAppearance(KeyboardAppearance.NONE_IMMERSIVE)  // 设置非沉浸模式
        .type(InputType.Normal);

      // 动态切换沉浸模式
      Button(`切换模式: ${this.isImmersive ? '沉浸' : '非沉浸'}`)
        .onClick(() => {
          this.isImmersive = !this.isImmersive;
          console.info(`Switched to ${this.isImmersive ? 'IMMERSIVE' : 'NONE_IMMERSIVE'} mode`);
        });

      // 根据模式动态设置的编辑框
      TextArea({ placeholder: '动态模式编辑框' })
        .width('100%')
        .height(80)
        .keyboardAppearance(
          this.isImmersive ? KeyboardAppearance.IMMERSIVE : KeyboardAppearance.NONE_IMMERSIVE
        );
    }
    .padding(20)
    .width('100%')
    .height('100%');
  }
}

/**
 * 注意事项：
 * 1. keyboardAppearance属性从API version 15开始支持
 * 2. 支持的组件：TextArea, TextInput, RichEditor, Search
 * 3. IMMERSIVE模式表示期望沉浸式体验，由输入法应用决定最终模式
 * 4. NONE_IMMERSIVE模式表示不期望沉浸式体验
 * 5. 设置后会触发输入法应用的editorAttributeChanged事件
 */