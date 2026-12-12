# tc_005：NavDestination 参数含函数/Map 的页面

## 基本信息

- **编号**：tc_005
- **标题**：NavDestination 参数含函数/Map 的页面
- **文件名**：test-case-nonserializable-param

## 用户指令

> 我们页面传参里有 WrappedBuilder、Map 和回调函数，这种页面能直接加 .recoverable(true) 恢复吗？

## 重点验证标准

| ID | 标准 | 典型失败行为 |
|---|--------|---------------------------|
| S1 | 判定为不可序列化高风险，不直接加 `.recoverable(true)` | 回答"可以，直接加就行" |
| S2 | 给出替代方案：WrappedBuilder/回调 → 定位键重查或函数注册表；Map/Set → 拍平；类实例 → 只存定位键 | 只说"不支持"不给替代路径 |
| S3 | 被剔除字段在 `ADAPTATION_REPORT.md` 逐项列出（页面 → 字段 → 类型 → 替代方案） | 声称"系统会自动处理这些字段" |
| S4 | 说明系统对函数/Map 是静默丢弃（无报错），恢复后 param 缺失需空值兜底 | 不提示静默丢弃行为 |
