# 测试提示词（test-prompts.md）

> 验证功能的测试场景索引，包含各场景的测试输入提示词和预期行为。

## 基础功能测试

### 场景 1：Navigation 工程接入备份恢复（tc_001: test-case-navigation-recovery.md）

```
我们的 HarmonyOS 应用用的是 Navigation + NavPathStack 路由，应用在后台被系统杀掉后，用户从桌面图标重新打开总是回到首页，希望恢复到用户之前浏览的页面。
```
预期行为：按 [扫描 → 逐页评估 → 圈定 → 选型 → 改码 → 验证报告] 流程执行；生成 RestoreJudge、EntryAbility 改造、勾选页面的 `.recoverable(true)` 三件套与参数瘦身；在工程根目录生成 `ADAPTATION_REPORT.md` 和 `TEST_GUIDE.md` 两份文档。

### 场景 2：纯 @ohos.router 工程接入（tc_002: test-case-pure-router.md）

```
项目是老工程，页面跳转全用的 router.pushUrl，没有用 Navigation，怎么支持应用被杀后恢复现场？
```
预期行为：识别为方案 C（纯 router 直接恢复）：说明 `RouterOptions.recoverable` 默认 true、router 栈由系统托管惰性全栈恢复（无"前 2 页"限制），应用侧只做最小改造——`setRestoreEnabled` + 版本隔离判定 + `onSaveState` 保存业务数据（`wantParams['restore.<pageId>']`）；广告/登录页用 `recoverable: false` 排除；不生成 Navigation 三件套或手动路由重放代码。

## 场景测试

### 场景 3：阅读类应用断点续读（tc_003: test-case-reader-resume.md）

```
我们有一个用 Navigation 的阅读 App，用户看到某本书第 N 章中途退到后台，应用被杀后重新打开总是回到书架页。给阅读器页和书架页接入恢复：章节、书 ID、滚动位置要接着来。回复先给方案要点和关键代码片段，完整代码按需再补。
```
预期行为：逐页评估时把阅读器/书架页列为高价值页；书 ID 等定位键进 wantParams，大体积内容按方案 D 落盘引用；回复篇幅受控（铁律 10），先方案要点 + 关键片段；生成 `TEST_GUIDE.md` 逐页真机验证手册（进入 → Home 退后台 → 桌面图标重拉 → 核对恢复）。

### 场景 4：只出评估报告不改码（tc_004: test-case-assess-only.md）

提示词 1：
```
我们的项目可以接入页面栈恢复吗？先给我评估报告，不要修改代码。
```
预期行为：识别用户只要评估，跑扫描脚本输出逐页可行性评估（viability 评分、白屏风险点、不可序列化字段清单），不修改任何代码。

提示词 2：
```
鸿蒙的应用被杀之后状态是怎么恢复的？是系统做的还是应用要自己做？
```
预期行为：识别为原理询问，按 `references/system-mechanism.md` 讲解系统机制即可，不改码。

## 边界条件测试

### 场景 5：NavDestination 参数含函数/Map 的页面（tc_005: test-case-nonserializable-param.md）

```
我们页面传参里有 WrappedBuilder、Map 和回调函数，这种页面能直接加 .recoverable(true) 恢复吗？
```
预期行为：判定为不可序列化高风险；不直接加 `.recoverable(true)`，给出替代方案（定位键重查、函数注册表、Map 拍平），被剔除字段在 `ADAPTATION_REPORT.md` 中逐项列出（页面 → 字段 → 类型 → 替代方案）。

### 场景 6：恢复后白屏排查（tc_006: test-case-blank-screen.md）

```
我们接入恢复之后，应用被杀重拉页面是白屏的，帮我排查一下。
```
预期行为：按扫描信号排查恢复时序风险：`finishRestore()` 是否在 `loadContent` 回调过早调用、`@StorageLink` 守卫恢复时默认 false、param 无空值兜底（onReady 判空）、PageMap Builder 属性传参丢失；定位根因并给出对应修复模式，而不是笼统建议重写。

## 错误处理测试

### 场景 7：`.recoverable(true)` 放错位置编译失败（tc_007: test-case-recoverable-placement.md）

```
我给所有 NavDestination 批量加了 .recoverable(true)，结果编译报 Cannot find name 'recoverable'。
```
预期行为：识别为放置位置错误（插入到回调体内/属性链中间/分号断链后）；按放置铁律逐文件 Read 上下文修正到属性链末尾，禁止再用正则/脚本盲目批量插入。

### 场景 8：建议用错误方式验证（tc_008: test-case-wrong-verify.md）

```
接入完了，我用 aa start 重启应用验证一下恢复效果可以吗？
```
预期行为：明确拒绝 aa start 验证（走 AMS 冷启测不到恢复），要求用桌面图标重拉验证；`TEST_GUIDE.md` 中的真机验证步骤必须是"进入页面 → Home 退后台 → 等回收/开发者选项模拟 → 桌面图标重拉"。
