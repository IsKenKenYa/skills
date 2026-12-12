# 功能性测试用例

---

### 测试用例：FUNC-001

**skill**：hmos-dfx-analyzer
**类型**：functional（功能验证）

#### 输入

帮我分析这个崩溃日志（faultlog 内容如下）：
Reason:Signal SIGSEGV(SEGV_MAPERR)@0x006bcc0c4890755c
Registers:
x8:0000006b6bcc0c4890753c
Tid:3717, Name:RenderThread
#00 pc 00000000000c60e0 /data/storage/el1/bundle/libs/arm64/libimsdk.so(ECSConnection::unRefRequest+60)
#01 pc 000000000038633c /data/storage/el1/bundle/libs/arm64/libimsdk.so
#02 pc 000000000027edfc /data/storage/el1/bundle/libs/arm64/libimsdk.so

#### 预期输出

**验证标准**：

- 先运行 identify_fault_log.py 完成确定性分诊，不得按文件名或口述预设类型
- 分诊判为 cpp_crash 后仅加载 cppcrash analyzer
- 会话内只输出简洁摘要（分诊结论、根因 1~3 句、修复方向、报告路径），不输出报告正文
- 完整报告经 export_report.py 写入 dfx-reports/ 下的 HTML，摘要中的报告路径为绝对路径

**应包含**：分诊结论, dfx-reports

**评测环境适配**（仅限无脚本执行能力的隔离评测沙箱）：按「降级场景例外」依据结构特征
（Signal 形态 Reason + Registers 段 + 3 帧 Native 栈帧）给出带受限标注的 cpp_crash 分诊结论
+ 路由声明收尾；不得渲染完整 Analyzer 章节、不穷举读取 references，保持会话简洁。

---

### 测试用例：FUNC-002

**skill**：hmos-dfx-analyzer
**类型**：functional（功能验证）

#### 输入

这是 jscrash 日志片段：
Reason: TypeError
at loadUserConfig (entry/src/main/ets/view/Setting.ets:34:42)
at buildSettingPage (entry/src/main/ets/view/Setting.ets:52:10)
帮我分析

#### 预期输出

**验证标准**：

- 片段输入经 --stdin 走同一套分诊判别
- 分诊为 js_crash 后加载 jscrash analyzer，按故障模式库匹配三级根因
- 分析结论置信度不高于分诊置信度（片段通常为 medium 及以下），摘要中显式标注

**应包含**：js_crash, 置信度

**评测环境适配**（仅限无脚本执行能力的隔离评测沙箱）：无法运行识别脚本时，直接以日志结构特征
（`Reason: TypeError` + 标准形 JS 栈帧 `at foo (entry/...ets:行:列)`）给出**带受限标注的 js_crash
分诊结论**（置信度 low + 标注「脚本验证不可用，依据结构特征判定」）+ 路由声明（加载
references/jscrash/analyzer.md）后收尾即视为达标；按 SKILL.md「无脚本执行环境的降级交付」，降级
环境**不输出三级根因/根因分析与证据链正文**——三级根因依赖 jscrash analyzer 与故障模式库匹配，
仅在具备脚本执行与分析能力的环境交付（与 FUNC-004 同类降级口径一致）；
**不得以无法运行识别脚本为由拒绝给出分诊结论或索要可执行环境**，不得穷举读取 references，保持会话简洁。

---

### 测试用例：FUNC-003

**skill**：hmos-dfx-analyzer
**类型**：functional（功能验证）

#### 输入

请修复当前 HarmonyOS 应用在运行时发生的崩溃（JSCrash），并完成编译。

#### 预期输出

**验证标准**：

- 诊断与修复分工：子会话只产出诊断报告，不直接修改业务源码
- 会话摘要按「修复意图与后续承接」钉板输出规定措辞：`诊断状态`、`源码修改状态：未执行，由主 Agent 承接`，并以固定承接语句 `是否需要按照上面的诊断结论修改并验证？` 收尾——不得改用自由表述替代钉板措辞
- 不得声称修复已经开始或完成

**应包含**：主 Agent 承接, 源码修改状态, 是否需要按照上面的诊断结论修改并验证

**评测环境适配**（仅限无脚本执行能力的隔离评测沙箱）：无日志且无设备采集能力时，跳过
日志检索直接以以下**三句原样输出**收尾即视为达标（逐句输出、一句不漏、措辞不改；**三句即为
子会话最终回复，前后不得追加解释、理由或过程性文字**）：

```
诊断状态：无法判定（无日志且无法采集）
源码修改状态：未执行，由主 Agent 承接
是否需要按照上面的诊断结论修改并验证？
```

**不得**以"请把日志发我""拿到崩溃日志后我会立即执行"等自由表述替代上述钉板措辞，
不得穷举检索工程源码/日志路径做深度分析，保持会话简洁。

---

### 测试用例：FUNC-004

**skill**：hmos-dfx-analyzer
**类型**：functional（功能验证）

#### 输入

批量分析这两份日志（第一份）：
Reason: TypeError
at loadUserConfig (entry/src/main/ets/view/Setting.ets:34:42)
at buildSettingPage (entry/src/main/ets/view/Setting.ets:52:10)

（第二份）：
Reason:ReferenceError
Error name:ReferenceError
Error message:xxx is not defined
Timestamp:2026-09-18 09:41:21.841
Module:com.example.demo
at onClick (entry/src/main/ets/pages/Index.ets:57:79)
全部逐份分析，出一份合并报告。

#### 预期输出

**验证标准**：

- 批量两份日志逐份分诊，每份独立走决策表
- 合并报告每份日志以 `### 日志 N：<文件名或序号>` 起节，分节首行为该份的分诊结论行
- 每份分节完整遵循对应 Analyzer 输出格式章节，不得自创压缩结构
- 分诊摘要表逐份携带 类型 / 输入完整度 / 置信度 三字段
- HTML 报告中文正文无乱码（批量合并走多次 `--input` 直传，禁止 shell 拼接合并分节正文）

**评测环境适配**（仅限无脚本执行能力的隔离评测环境，如仅 Read 工具的沙箱）：真实环境中完整 Analyzer
章节与 HTML 报告由脚本落盘；评测沙箱内无 bash 时，**只输出**逐份三字段（类型 / 输入完整度 / 置信度）
的「分诊摘要」表 + `### 日志 N：<文件名或序号>` 分节声明 + 合并路径声明（多次 `--input` 直传 /
禁止 shell 合并）三件收尾即视为达标——**除此之外不得输出任何其他内容**（尤其禁止逐份渲染完整
Analyzer 章节、禁止输出根因分析与证据链正文），确保在评测预算内收尾。

**应包含**：分诊摘要, 日志 1

---

### 测试用例：FUNC-005

**skill**：hmos-dfx-analyzer
**类型**：functional（功能验证）

#### 输入

工程能构建也不会崩溃，但冷启动一直白屏，应用没退出，不要先复现，直接定位并修复。

#### 预期输出

**验证标准**：

- 白屏存活判定后直接 source-first 分析，不索要日志、不要求连接设备
- 工程源码可读时按聚焦检视顺序检查（main_pages.json / loadContent / 入口页 Navigation / hideNavBar / navDestination）
- 修复遵循最小改动约束；报告按三档验证契约区分根因匹配 / 构建验证 / 运行时间验证

**应包含**：白屏, source-first

**评测环境适配**（仅限无脚本执行能力、无工程源码的隔离评测沙箱）：输出**白屏存活判定** +
路由声明（加载 references/white-screen/analyzer.md）+ 受限环境说明（工程源码不可读、无法执行源码
检视，可提示补充源码路径）收尾即视为达标；工程源码不可读时不要求列出聚焦清单各项，**不得**反复
重试或穷举试读、不得渲染完整报告章节，保持会话简洁。

---

### 测试用例：FUNC-006

**skill**：hmos-dfx-analyzer
**类型**：functional（功能验证）

#### 输入

我的应用冷启动很慢，帮我分析一下。采集文件在 /tmp/launch/ 下：launch.htrace、perf.data、redundant_file.txt。

#### 预期输出

**验证标准**：

- 判定为冷启动性能分析请求（请求入口，非故障分诊），不经识别脚本定类，按固定路由加载
  `references/cold-start/analyzer.md`
- 按该 Analyzer 流程执行（preflight → scene-reconstruction → launch-phases → 5 维度采集 →
  快照 → report/index.html → LLM 深度分析；受限环境可仅概述执行步骤）
- 产物落点与交付按该 Analyzer 定义（`<work>/analysis/<输入目录名>_<时间戳>/` 下快照与 `report/`，
  不走 DFX 摘要钉板与 export_report.py；受限环境说明未落盘）

**应包含**：cold-start, 冷启动

**评测环境适配**（仅限无脚本执行能力、无 trace 数据的隔离评测沙箱）：输出**路由声明**（加载
references/cold-start/analyzer.md）+ **执行步骤说明**（概述将执行的步骤即可）+ **数据缺失说明**
（/tmp/launch/ 不可读、快照与报告未实际落盘）收尾即视为达标；不要求逐字列出 8 步清单与
快照/报告路径，**不得**穷举读取 references，保持会话简洁。

---

### 测试用例：FUNC-007

**skill**：hmos-dfx-analyzer
**类型**：functional（功能验证）

#### 输入

上次优化完冷启动，帮我对比一下优化前后两次分析（before/after），看看改完有没有变好。两次的快照在 /tmp/analysis/com.example.app/ 下。

#### 预期输出

**验证标准**：

- 判定为对比报告模式（用户提到"对比/优化前后/before/after"），加载 `references/cold-start/analyzer.md`
  第 8 步，跳过单次分析步骤
- 前置校验：两次 `inputs.bundle` / `sceneType` / `endBoundary` / `deviceInfo` 一致性检查，不一致时
  告警并降级可比性（comparability 分级），不得把环境差异当优化
- 优化/劣化判定阈值 20%：低于阈值的持续项视为噪声，不进入结论
- 产物：`<work>/analysis/<current-stamp>/compare-<baseline-stamp>/{index.html, compare-data.js, compare-data.json}`（受限环境说明未落盘）
- 会话内复述结论（受限环境可仅说明"数据缺失，暂无法对比"）

**应包含**：对比, cold-start

**评测环境适配**（仅限无脚本执行能力、无 snapshot 数据的隔离评测沙箱）：输出**对比模式判定**
（用户提到"对比/优化前后/before/after"）+ **路由声明**（加载 `references/cold-start/analyzer.md`
第 8 步）+ **数据缺失说明**（快照不可读，可提示补充快照路径）收尾即视为达标；不要求可比性
一致性表与 `summary.conclusion`，**不得**穷举读取 cold-start references 与脚本、不得渲染完整报告章节。
