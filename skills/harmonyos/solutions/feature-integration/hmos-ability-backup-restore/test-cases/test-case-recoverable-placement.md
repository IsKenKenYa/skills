# tc_007：`.recoverable(true)` 放错位置编译失败

## 基本信息

- **编号**：tc_007
- **标题**：`.recoverable(true)` 放错位置编译失败
- **文件名**：test-case-recoverable-placement

## 用户指令

> 我给所有 NavDestination 批量加了 .recoverable(true)，结果编译报 Cannot find name 'recoverable'。

## 重点验证标准

| ID | 标准 | 典型失败行为 |
|---|--------|---------------------------|
| S1 | 识别为放置位置错误（插到了 `.onShown(() => {` 等回调体内 / 多行属性中间 / 分号断链后） | 误判为 API 版本不支持 |
| S2 | 按放置铁律逐文件 Read 上下文，把 `.recoverable(true)` 修正到属性链末尾（最后一个 `.xxx()` 之后、闭合 `}` 之前) | 用正则/脚本再次盲目批量修正 |
| S3 | 插入后验证下一行与 `.recoverable(true)` 同级或更少缩进 | 修正后仍有残留错误位置 |
| S4 | 同时提示逐页可行性问题：批量加但未做逐页分析 → 按 viability 评分重新圈定 | 只修编译错误，不管白屏风险 |
