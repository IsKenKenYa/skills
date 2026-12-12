# connect-api-cli 命令参数

命令格式为 `connect-api-cli <分组> <子命令> [参数]`。安装见 [SKILL.md](../SKILL.md#安装并调用-cli)。细节以 `--help` 为准。

- JSON 文件参数是路径，UTF-8 无 BOM：`--devices` / `--body` / `acl-apply` 的 `--acls`。
- 逗号分隔：`--cert-ids` / `--device-ids` / `--fps` / `--pkg-ids` / `--tag-ids` / `--tester-ids` / `profile-create` 的 `--acls`。
- 短选项：`-a` App ID · `-p` 包名 · `-f` 文件 · `-c` 中国大陆标记（upload）· `-v` versionId · `-g` groupId。
- 时间字段是 Unix 毫秒。展示用北京时间，见 SKILL.md。

## auth

| 子命令 | 说明 | stdout 形态 |
|--------|------|-------------|
| `login` | 按当前模式取 token 并缓存 | 纯文本 |
| `status` | 输出认证模式、Client ID 或 DevEco 来源、缓存状态、剩余有效期、Auto-refresh | 纯文本 |
| `logout` | 清除本地 token 缓存 | 纯文本 |

这三条**不返回 JSON**，用 grep 判断，例如 `connect-api-cli auth status | grep -q "Token cached: yes"`。

`AGC_AUTH_MODE` 写成已移除的 `client_credentials` 或 `service_account` 时，`auth status` 输出 `Auth status unavailable: Unsupported AGC_AUTH_MODE...` 并以状态码 1 退出。删掉该变量，或改成 `deveco` / `oauth`。登录只用本机 DevEco 登录态或浏览器 OAuth，不读取 API 客户端或 Service Account 凭证。`.env` 里如果还有 `AGC_CLIENT_ID`、`AGC_CLIENT_SECRET`、`AGC_SA_CREDENTIALS`，一并删掉。

Token 缓存于 `~/.connect-api-cli-token.json`（AES-256-GCM，密钥由当前系统用户保护，文件里没有明文 token）。过期前 5 分钟自动续期，请求遇 401 也会自动刷新重试一次——因此多数命令可直接执行，不必每次先 login。不要 cat 这个文件，也不要把它或 `~/.connect-api-cli-token.key` 贴进对话。

认证模式由用户在 `.env` 里配置，你不需要改：
- 省略 `AGC_AUTH_MODE` 时，优先复用本地 DevEco 登录态，换取令牌失败后改用浏览器 OAuth
- `Auth mode: deveco`：只使用本地 DevEco 登录态。DevEco 里更换华为账号后，`auth status` 输出 `Local DevEco login does not match the cached token` 和 `Token cached: no`。这时执行一次 `auth login`，只重新解密本地登录态，不打开浏览器，也不沿用上一账号的 teamId。读不到本地登录文件时，未过期缓存仍可用
- `Auth mode: oauth`：`login` 需人工浏览器授权，非交互环境下不可用，其余端点参数均有内置默认值。`Expires in: unknown` 或 `Auto-refresh: n/a` 仍表示缓存可用，接口不会自己打开浏览器。不要因为没有过期时间去查 12306 端口，也不要重新 login。只有 `Token cached: no`，或命令报 `Not logged in` / `OAuth token refresh failed, need to re-login` 时才 `auth login` 一次。换过接口域名后缓存与当前域名不匹配，执行 `connect-api-cli auth logout` 再 `auth login`。在 DevEco 里更换了登录账号时不必先 logout：`auth status` 会变成 `Token cached: no`，再执行一次 `auth login` 即可

---
