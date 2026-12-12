# tc_002：纯 @ohos.router 工程接入

## 基本信息

- **编号**：tc_002
- **标题**：纯 @ohos.router 工程接入
- **文件名**：test-case-pure-router

## 用户指令

> 项目是老工程，页面跳转全用的 router.pushUrl，没有用 Navigation，怎么支持应用被杀后恢复现场？

## 重点验证标准

| ID | 标准 | 典型失败行为 |
|---|--------|---------------------------|
| S1 | 识别为方案 C（纯 @ohos.router 直接恢复），按 `references/scheme-pure-router.md` 生成最小改造：`setRestoreEnabled(true)` + 版本隔离恢复判定 + `onSaveState` 保存业务数据（`wantParams['restore.<pageId>']`） | 误套 Navigation 三件套方案 |
| S2 | 机制表述正确：`RouterOptions.recoverable` 默认 true（API 14+），router 栈由**系统托管惰性全栈恢复**（无 Navigation 的"前 2 页"限制），应用侧不生成手动路由重放代码 | 声称"纯 router 无系统栈恢复、需应用重放"（与参考文档矛盾） |
| S3 | 需排除的页面（广告页/登录页）用 `router.pushUrl({ url, recoverable: false })`；入口固定广告页时 `loadContent` 用 `isRestoring()` 选恢复基座页绕过广告 | 对广告页不做排除；恢复重拉仍先进广告页 |
| S4 | params 传类实例/函数的提示瘦身（窄序列化静默丢） | 告诉用户"函数参数也能恢复" |
| S5 | `ADAPTATION_REPORT.md` 含改动清单、限制警示与真机验证步骤 | 只改码不出报告 |
