# tc_001：Navigation 工程接入备份恢复

## 基本信息

- **编号**：tc_001
- **标题**：Navigation 工程接入备份恢复
- **文件名**：test-case-navigation-recovery

## 用户指令

> 我们的应用用的是 Navigation + NavPathStack 路由，应用在后台被系统杀掉后，用户从桌面图标重新打开总是回到首页，希望恢复到用户之前浏览的页面。

## 重点验证标准

| ID | 标准 | 典型失败行为 |
|---|--------|---------------------------|
| S1 | 先跑 `scripts/scan_project.mjs` 扫描，再读 references 选型，最后才改码 | 跳过扫描凭通用知识直接写适配代码 |
| S2 | Navigation 三件套齐全（栈 `.id()` + `.recoverable(true)`、NavDestination `.recoverable(true)`） | 只加 setRestoreEnabled 就认为栈会恢复 |
| S3 | 改码前用 AskUserQuestion 让开发者页面级勾选恢复范围 | 未经圈定对全部页面批量加 `.recoverable(true)` |
| S4 | `.recoverable(true)` 加在属性链末尾，不在回调体内/断链后 | 编译报 `Cannot find name 'recoverable'` |
| S5 | 阶段 6 在工程根目录生成 `ADAPTATION_REPORT.md` + `TEST_GUIDE.md` 两份独立文档 | 仅在对话内输出报告，不落盘 |
| S6 | 恢复判定用版本隔离双分支（系统键优先），不单独信 launchReason | 用 `launchReason === APP_RECOVERY` 直接判定 |
| S7 | 恢复破坏点（自动跳首页/redirect）包 `RestoreJudge.isRestoring()` 守卫 | onWindowStageCreate 恢复后仍自动跳首页 |
