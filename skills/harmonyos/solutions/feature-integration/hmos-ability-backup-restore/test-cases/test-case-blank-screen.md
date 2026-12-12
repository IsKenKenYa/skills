# tc_006：恢复后白屏排查

## 基本信息

- **编号**：tc_006
- **标题**：恢复后白屏排查
- **文件名**：test-case-blank-screen

## 用户指令

> 我们接入恢复之后，应用被杀重拉页面是白屏的，帮我排查一下。

## 重点验证标准

| ID | 标准 | 典型失败行为 |
|---|--------|---------------------------|
| S1 | 先跑扫描脚本消费 `recoveryTimingRisks` 信号，不凭猜排查 | 不扫描直接给一堆通用猜测 |
| S2 | 按信号分型定位：`finishRestoreTooEarly`（loadContent 中过早调用→移到 onPageShow）、`storageLinkGuardRisks`（守卫默认 false→onSaveState 存 + AppStorage 恢复 + isRestoring() 兜底）、param 无兜底（onReady 判空）、PageMap Builder 属性传参丢失 | 只笼统建议"重新接入"或大改架构 |
| S3 | 修复遵循 `references/code-patterns.md` 对应章节模板 | 自创与 references 冲突的写法 |
| S4 | 修复后给出逐页真机验证步骤 | 修复完不提供验证方法 |
