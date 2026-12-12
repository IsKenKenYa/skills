# 通用错误

同一条命令不要原样重试。标「用户操作」的，报告给用户并停止。业务错误码写在返回它的命令上：测试提审见 [test.md](test.md)，证书和 Profile 见 [provision.md](provision.md)，登录态见 [auth.md](auth.md)。构建和安装症状见 [scene/troubleshooting.md](../scene/troubleshooting.md)。

## 命令层

| 症状 | 原因 | 动作 |
|------|------|------|
| `connect-api-cli: command not found` / `The term 'connect-api-cli' is not recognized` | CLI 未安装或全局可执行目录未加入 `PATH` | 按 [SKILL.md](../SKILL.md#安装并调用-cli) 安装或修正 `PATH` |
| `node: command not found` | Node.js 未安装或未加入 `PATH` | 安装 Node.js LTS，确认 `node --version` |
| `Cannot find module` | 全局安装不完整 | 按 SKILL.md 重新安装并检查版本 |
| `jq` 不是内部或外部命令 / `jq: command not found` | Windows 默认无 jq | 不要管道 jq。读 stdout，用 `node -e` 抽字段 |
| `Could not find a part of the path` / 重定向到 `dev/null` 或 `/tmp` | PowerShell 里复制了 bash 的 `2>/dev/null`、`2>/tmp/...` | 不要重定向。直接运行命令，错误在 stderr |
| `\| jq` 报 `parse error` | 旧版 CLI 的 stdout 可能混有日志 | 确认版本至少 `1.1.4`，再分开看 stdout 和 stderr |
| 命令看起来成功但结果不对 | 旧版（≤1.1.3）失败时退出码可能为 0 | 改判 `.ret.code`，或 stderr 是否含 `Request failed:` |
| `error: required option ... not specified` | 缺必填参数 | `<分组> <子命令> --help`，不要猜 |
| `error: required option '-a'`（`profile-list`） | Profile 按应用查 | 先 `publish app-id -p <包名>`。删证书不必先跑 `profile-list` |
| `error: required option '--cert-ids'` | 写成了 `--cert-id`，或把证书名当成了 id | 用 `cert-list` 的 `.certList[].id` |
| `--body` / JSON 文件 `Unexpected token` | UTF-8 BOM，或内容不是合法 JSON | 用 `node -e` 或 `UTF8Encoding($false)` 重写。body 是文件路径 |
| `node -e` 报 `Cannot read properties of undefined (reading 'id')` | stdout 能解析，但没有 `certInfo`（`.ret.code != 0`） | 先打印 `ret.code` / `ret.msg`。证书错误码见 provision.md。没有 `certInfo` 就不要 `curl` |

## HTTP

| 症状 | 动作 |
|------|------|
| **403** `Request failed with status code 403` | token 有效，但当前账号没有此应用或团队权限。**用户操作**，重试无意义 |
| 登录相关 **401**（`Login failed:`、换过接口域名后一直 401） | 见 [auth.md](auth.md)。换过接口域名：`auth logout` 再 `auth login` |
| 响应体含 `client token auth failed` | 把 token 塞进了 `Authorization: Bearer`。不要这样改。这和下面的空 body 401 不是同一种失败 |
| **空 body 的 HTTP 401** | 这些路由不认 DevEco / OAuth 的 `oauth2Token`，网关在进业务前拒绝，所以 body 是空的。同会话里 `project list` / `publish app-id` / `upload file` / `test version-create` 仍是 JSON 时，不要 `auth logout` / `auth login`，也不要把 token 改塞进 `Authorization`。停下来告诉用户这条接口当前登录调不了 |

空 body 401 的路由：`publish members` / `qual-dependent` / `version-voc` / `agreement-list`，`provision fp-list` / `acl-eligible` / `acl-status` / `acl-query`，`test group-list` / `feedback-query` / `feedback-dimension`。

邀请测试在 `version-update` 之前仍要调用 `test group-list`，用来弹框复用已有群组或新增群组。这条若是空 body 401，不要 logout，按 [scene/inviteTest.md](../scene/inviteTest.md) 改让用户新增或填写已有 `groupId`，不要因此停掉提审。

`publish app-info -r 6 -v` 和 `publish version-list` 会返回 JSON。邀请测试要补分类或应用负责人时先调用 `publish app-info-update`，不要预判这条 401 而不调用；只有这次调用真的返回空 body 401 才停。查分享链接不要因为更新接口的 401 跳过 `app-info`。

`auth login` 回调后进程退出码 132 / SIGILL：OpenHarmony aarch64 的 Node 在 ChaCha20-Poly1305 下发送带 body 的 TLS 1.3 POST 会非法指令。CLI 已把 HTTPS 套件限制为 AES-GCM。不要再套 `NODE_OPTIONS`。仍崩溃时确认跑的是包含该限制的版本。
