# 路由索引（DFX Skill）

本文件包含本目录收录的全部技能的功能路径映射。路径相对于 `hmos-sdk-dfx-skill/` 目录。

与其他 Skill 目录不同，DFX Skill 不按 Kit 分组，技能目录直接放在顶层。

使用方式：当用户提到某个功能需求时，在下方表格中查找对应的技能目录路径。

## 目录

- [故障诊断领域](#故障诊断领域)
- [多设备适配领域](#多设备适配领域)

## 故障诊断领域

| 技能 | 功能模块 | 路径 |
|------|---------|------|
| hmos-apifault-analysis | API 调用失败/报错诊断、错误码映射（5400xxx、801、9200 等）、crash/freeze 日志分析（hilog、HiviewDFX）、根因定位、结构化诊断报告。覆盖 ArkData、CoreFileKit、CameraKit、RemoteCommunicationKit 等 20 个子系统的 API 链路分析、错误码、常见问题与故障案例 | `hmos-apifault-analysis/` |

## 多设备适配领域

| 技能 | 功能模块 | 路径 |
|------|---------|------|
| hmos-multidevice-scenario-entry | 多设备适配总入口（Master Skill/大路由），按阶段和场景类型分类后路由到具体场景技能。触发：广泛涉及多设备适配、折叠屏验证、场景不明确时 | `hmos-multidevice-scenario-entry/` |
| hmos-multidevice-avoid-areas | 避让区/安全区适配：状态栏/导航栏避让、挖孔屏/刘海屏/cutout 处理、沉浸式全屏布局、软键盘遮挡处理 | `hmos-multidevice-avoid-areas/` |
| hmos-multidevice-fold-state | 折叠屏适配：FoldStatus 折展状态检测、悬停态分屏布局、折痕避让、开合连续性、内外屏切换、双折/三折 F/M/G 态映射 | `hmos-multidevice-fold-state/` |
| hmos-multidevice-hardware-access | 硬件能力适配：canIUse/SysCap 检测、相机选择与旋转适配、stride 花屏、硬件降级策略、多设备硬件行为差异 | `hmos-multidevice-hardware-access/` |
| hmos-multidevice-interaction-methods | 交互方式适配：触摸/鼠标/键盘/手写笔多输入方式、交互归一化、鼠标悬停、右键菜单、焦点导航、键盘快捷键、手写笔压感 | `hmos-multidevice-interaction-methods/` |
| hmos-multidevice-natural-orientation | 屏幕方向与旋转：setPreferredOrientation、屏幕旋转/方向、自然方向、折叠屏方向、三折叠 G 态、follow_desktop、视频横竖屏切换、方向监听、module.json5 方向配置 | `hmos-multidevice-natural-orientation/` |
| hmos-multidevice-screen-window-size | 屏幕窗口尺寸适配：响应式/自适应布局、断点（GridRow/GridCol/WidthBreakpoint）、平行视界/分栏、比价分屏、窗口监听、组件自适应、多设备尺寸适配、布局异常修复 | `hmos-multidevice-screen-window-size/` |

---

## 功能路由速查

当用户描述功能需求但未明确技能名称时，按以下映射定位：

| 用户需求关键词 | 推荐技能 |
|-------------|---------|
| API 调用失败、错误码、5400xxx、801、9200、crash、freeze、hilog、HiviewDFX、根因定位、诊断报告 | hmos-apifault-analysis |
| 多设备适配、鸿蒙多设备、折叠屏适配、平板适配、大屏适配、多设备验证、场景不明确 | hmos-multidevice-scenario-entry |
| 避让区、安全区、safe area、avoid area、状态栏避让、导航栏避让、挖孔屏、刘海屏、cutout、沉浸式布局、全屏适配、软键盘遮挡、键盘顶起 | hmos-multidevice-avoid-areas |
| 折叠屏、FoldStatus、foldStatus、foldDisplayMode、悬停态、hover mode、折痕避让、crease、开合连续性、内外屏切换、双折、三折、F态、M态、G态 | hmos-multidevice-fold-state |
| 硬件调用适配、硬件能力检测、SysCap、canIUse、相机选择、相机枚举、相机旋转、预览旋转、拍照旋转、stride花屏、硬件降级、能力降级 | hmos-multidevice-hardware-access |
| 交互方式适配、多输入方式、触摸、鼠标、键盘、手写笔、交互归一、鼠标悬停、右键菜单、焦点导航、键盘快捷键、手写笔压感、拖拽归一 | hmos-multidevice-interaction-methods |
| 自然方向、屏幕旋转、屏幕方向、orientation、rotation、setPreferredOrientation、follow_desktop、横竖屏切换、视频横屏、短视频旋转、方向监听、旋转检测、窗口方向、折叠屏方向 | hmos-multidevice-natural-orientation |
| 自适应布局、响应式布局、屏幕窗口尺寸、窗口尺寸变化、双折、三折、平板、大屏、GridRow、GridCol、WidthBreakpoint、HeightBreakpoint、windowSizeChange、平行视界、分栏、比价分屏、多窗口、断点、布局异常、截断、溢出、遮挡 | hmos-multidevice-screen-window-size |
