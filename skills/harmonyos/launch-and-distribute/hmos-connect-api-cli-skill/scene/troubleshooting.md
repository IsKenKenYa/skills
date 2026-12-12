# 特殊问题

通用错误码在 [commands/errorcode.md](../commands/errorcode.md)。测试提审错误码在 [commands/test.md](../commands/test.md)。证书 `204144765` / `204144766` / `204144767` 和 Profile `204144761` 在 [commands/provision.md](../commands/provision.md)。登录态在 [commands/auth.md](../commands/auth.md)。同一条命令不要重试。

| 症状 | 处理 |
|------|------|
| `encrypt-pwd` 报「无法读取加密材料」 | `material/` 在，但缺 `fd` / `ac` / `ce` 或文件坏了。CLI 只在目录不存在时生成，不覆盖已有目录。确认 `--config-dir` 是用户主目录 `.ohos/config`，且和 `.p12` 旁那份是同一套。不要删掉已有 `material/` 再生成 |
| `csr-generate` 留下空的 `.certs/<随机数>/` | 旧版本在校验失败前就建了目录。空目录可手动删。当前版本失败会清掉这次建的目录 |
| `hap-sign-tool not found` / `sdkPath is required` | 按 SKILL.md 的 DevEco 门禁。鸿蒙 PC 认的是无后缀可执行文件，不是 jar。禁止搜盘 |
| `csr-generate` 报 java 相关错误 | Windows / macOS 用 `--java-path` 指向用户已经提供的 DevEco JBR。鸿蒙 PC 直接执行无后缀签名工具，不要 `java -jar` |
| 下载 `.cer` / `.p7b` 得到空文件或 403 | 地址过期。用 `cert-list` / `profile-list` 重取，取到立即下载 |
| 上架或测试分发要传 HAP | 官方上传格式是 APP。走 [launch.md](launch.md) 或 [inviteTest.md](inviteTest.md) |
| `hdc install`：`not trusted app source` | 装的是发布证书签的包。不要重试 install。按 [signature.md](signature.md) 切到调试 Profile 后重构建，装完改回 |
| hvigor `00303217 Invalid value of 'DEVECO_SDK_HOME'` | 当前 shell 没导出该变量。按 SKILL.md 只导出到会话，不要写进 `.env`，不要搜盘 |
| `hdc install` 失败或装完闪退 | 先对 `bundleName`，再看 UDID 是否在该 Profile 里，再看证书和 Profile 是否都是 type 1，最后看 `hdc list targets` |
| hvigor 报密码错误或 `ENOENT .../material` | 配置里必须是 hex，不能是明文。`material/` 在 `.p12` 同级。调试在工程 `.certs/<随机数>/`，发布在用户目录登记的 `p12Path` 旁边 |
| 构建产物找不到 | 上架找 `build/outputs/**/*.app`。本地调试找 `*/build/*/outputs/*/*-signed.hap` |
| 命令写了 release，解包仍是 debug | `-p buildmode` 全小写会被静默忽略。或跑了 `assembleHap` 而不是 `assembleApp`。或 `signingConfig` 仍指向调试套。判定见 SKILL.md 的构建硬规则 |
| 「release 模式 + debug 证书」仍不能上架 | 编译模式和签名类型独立。上架必须发布证书 + `assembleApp` + `.app` |
| 云上已有发布证书，本工程没有 `.p12` | 不要搜盘，不要 `cert-create`。按 [signature.md](signature.md) 的复用顺序 |
| 用户要运行到手机，却去搜 `hdc` 或调用 Harmony MCP | 先过 SKILL.md 的 DevEco 门禁，再用该目录下的绝对路径走 signature.md |
| `publish age-rating` 返回 `questionnaireId is empty`，或问卷页提示未知错误 | 按 [commands/publish.md](../commands/publish.md) 的 `age-rating-capture`。不要手写 `feedback`。鸿蒙用无痕窗口。仍失败再退出开发者中心登录后重开问卷 |
| `feedback-dimension` 的 `rtnCode: -1`「应用不存在」，同 appId 的 `feedback-query` 却正常 | 维度能力未开通或后端限制。不要改时间单位重试 |
| `upload file` 成功但软件包管理没有记录 | 只传到了 OBS。看 `.bound`。非 `-r 6` 应自动上报；`--no-bind` 后再 `publish package-update`。`-r 6` 再 `test pkg-add` |
