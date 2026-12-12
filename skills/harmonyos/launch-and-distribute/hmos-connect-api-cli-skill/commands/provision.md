# connect-api-cli 命令参数

命令格式为 `connect-api-cli <分组> <子命令> [参数]`。安装见 [SKILL.md](../SKILL.md#安装并调用-cli)。细节以 `--help` 为准。

- JSON 文件参数是路径，UTF-8 无 BOM：`--devices` / `--body` / `acl-apply` 的 `--acls`。
- 逗号分隔：`--cert-ids` / `--device-ids` / `--fps` / `--pkg-ids` / `--tag-ids` / `--tester-ids` / `profile-create` 的 `--acls`。
- 短选项：`-a` App ID · `-p` 包名 · `-f` 文件 · `-c` 中国大陆标记（upload）· `-v` versionId · `-g` groupId。
- 时间字段是 Unix 毫秒。展示用北京时间，见 SKILL.md。

## provision

### 证书与本地密钥

| 子命令 | 必填 | 可选 | 产出 / 备注 |
|--------|------|------|-------------|
| `csr-generate` | `--alias`、`--pwd`（调试用 CSPRNG 生成后传入，不要问用户；发布新建才弹框收集） | `--out-dir`（默认 `./.certs`）、`--filename`（默认 CSPRNG hex，用作子目录名；文件另加 `key_` / `cert_` / `profile_` 前缀）、`--sdk-path`、`--java-path` | `.filename` `.storePath` `.csrPath` `.p12Path` `.pwd`；**无 `.ret`** |
| `encrypt-pwd` | `--pwd` | `--config-dir`（**Windows 必填**；macOS/Linux 建议也填 `"$HOME/.ohos/config"`）、`--beside <p12>`（调试或尚未登记的私钥） | `.keyPassword` `.storePassword`；带 `--beside` 还有 `.materialPath`；**无 `.ret`** |
| `release-list` | — | — | `.rootDir` `.certs[]`（`.certId` `.certName` `.alias` `.p12Path` `.keyPassword` `.storePassword` `.materialPath` `.p12Exists`）。文件不存在时 `.certs` 为空。**无 `.ret`**。只读用户目录，不搜盘 |
| `release-save` | `--cert-id`、`--cert-name`、`--alias`、`--p12`，以及 `--pwd` **或** `--key-password` + `--store-password` | `--config-dir`（同级还没有 `material/` 且用 `--pwd` 时） | `.certId` `.alias` `.p12Path` `.keyPassword` `.storePassword` `.materialPath`。明文不入库。**无 `.ret`** |
| `cert-create` | `--csr`、`--cert-name`、`--cert-type` | — | `.certInfo.id`、`.certInfo.certName`、`.certInfo.certDownloadUrl`。发布证书最多 3 张；已有未过期发布证书时不要调用，见下方复用 |
| `cert-list` | — | `-t` 类型、`--cert-ids` | `.certList[]`（`.id` `.certName` `.certType` `.expireTime` **毫秒**、`.certDownloadUrl`） |
| `cert-delete` | `--cert-ids` | — | **不可撤销**；每次执行前弹框确认具体名称 + id（「随便删一个」不算） |

`--cert-type` / `--type`：`1` 调试 · `2` 发布 · `3` 企业内部 · `4` 二进制。

`cert-create` 没有 `certInfo` 时不要读 `.id`，不要写下载地址，不要 `curl`。先看 `.ret.code`：

| `.ret.code` | 处理 |
|-------------|------|
| `204144767` | 证书名重复。发布证书改走复用，不要换名再申请 |
| `204144765` | 发布证书数量到顶（最多 3 张，含已过期、未废除）。停，复用已有证书，不要换名重试 |
| `204144766` | CSR 无效 |

`profile-create` 返回 `204144761` 表示名字重复，回到 `profile-list` 用已有的那份。

`encrypt-pwd` 说明：
- 每次调用都显式传绝对路径 `--config-dir`。Windows 用用户主目录，**不是** `~`、**不是** CWD：
  ```powershell
  $cfg = Join-Path $env:USERPROFILE ".ohos\config"
  $P12_PWD = ($CSR_JSON | ConvertFrom-Json).pwd   # 来自 csr-generate JSON，不要 echo
  connect-api-cli provision encrypt-pwd --pwd $P12_PWD --config-dir $cfg
  ```
  ```bash
  # macOS / Linux（不要 echo "$P12_PWD"）
  P12_PWD=$(jq -r '.pwd' <<<"$CSR_JSON")
  connect-api-cli provision encrypt-pwd --pwd "$P12_PWD" --config-dir "$HOME/.ohos/config"
  ```
- `<config-dir>/material` **可以不存在**。不存在时 CLI 自动生成 `material/{fd,ac,ce}`（算法与 devecocli `generateMaterial` 相同，hvigor 能解）。已有目录不覆盖，不要删掉重生成。**不要**再让用户安装 DevEco 来准备这份密钥。
- 成功：stdout JSON 含 `keyPassword` 与 `storePassword`（hex）。失败信息只在 stderr。
- 发布证书不要靠 `encrypt-pwd` 跨工程复用。先 `release-list`。没有登记时：已有加密密码用 `release-save --key-password --store-password`；用户刚给出明文密码用 `release-save --pwd`。`cert-list` 的 `certDownloadUrl` 可重新下载 `.cer` 到工程 `.certs/reuse/<certId>/`；`profile-create --cert <已有 id>` 只给当前应用新建 Profile。
- `--beside` 仍用于调试，或给一份还没登记、需要当场加密的 `.p12`。`.p12` 同级已有 `material/` 时用那一份，不覆盖。

调试，或一份还没登记的 `.p12`，才用 `--beside`：

```bash
connect-api-cli provision encrypt-pwd --pwd "$P12_PWD" \
  --config-dir "$HOME/.ohos/config" --beside "$P12_PATH"
```

```powershell
connect-api-cli provision encrypt-pwd --pwd $P12_PWD --config-dir "$env:USERPROFILE\.ohos\config" --beside $P12_PATH
```

发布私钥登记（明文不回显）。登记完成后新工程不要再跑这条：

```bash
connect-api-cli provision release-save --cert-id "$CERT_ID" --cert-name "$CERT_NAME" \
  --alias "$ALIAS" --p12 "$P12_PATH" --pwd "$P12_PWD"
```

```powershell
connect-api-cli provision release-save --cert-id $CERT_ID --cert-name $CERT_NAME --alias $ALIAS --p12 $P12_PATH --pwd $P12_PWD
```

`csr-generate` 说明：
- 调试材料在 **`.certs/<随机数>/`** 下：`key_<随机数>.p12`、`key_<随机数>.csr`、`cert_<随机数>.cer`、`profile_<随机数>.p7b`。`<随机数>` 默认是 CSPRNG 32 hex；`--filename` 只改这串 id（目录名与各文件共用），类型前缀固定。`--out-dir` 只改根目录。发布私钥的 `--out-dir` 用 `release-list` 的 `.rootDir`，不要用工程 `.certs/`。
- 不传 `--sdk-path` 时读 `.env` 的 `DEVECO_HOME`。SDK、签名工具、要不要 `java` 只认 [SKILL.md §3.1](../SKILL.md) 的表。没有 `DEVECO_HOME` → 按该节。鸿蒙 PC：通过校验的默认直接写入，多个取版本最高，不要弹框。Windows / macOS：校验通过再弹框确认，否则再问安装目录。**禁止搜盘**。表里签名工具写「要 java」时才用 `--java-path`；写「直接执行」就不要 `java -jar`。
- `--pwd` 必填。P12 与 key 用同一密码。只出现在 JSON `.pwd`，**不写文件**。**禁止** CLI 自己弹对话框，**禁止**把 `.pwd` 明文回显。调试证书用 CSPRNG 生成后传入，不要问用户：`node -e "process.stdout.write(require('crypto').randomBytes(32).toString('hex'))"`。禁止 `Math.random`。调试后续把这份 `.pwd` 传给 `encrypt-pwd`。发布证书新建或用户提供已有 `.p12` 时仍弹框让用户输入，再传给 `release-save`。
- 会把用户主目录 `.ohos/config/material` 放到 `.storePath/material`（JSON `.materialPath`）。该目录不存在时先自动生成，已有目录不覆盖。hvigor 在 `.p12` 同级解密密码。**不要**把 `.p12` / `.cer` / `.p7b` 拷到工程根目录。
- 重跑会新建子目录，失败重试前先看 `.certs/` 是否已有产物。
- 返回里的 `cerPath` / `p7bPath` 是**约定的目标路径，文件此时还不存在**。调试证书下载到这两个路径。发布证书下载到工程 `.certs/reuse/<certId>/`，不要下到用户目录的私钥旁边。
- 发布证书新建时 `--out-dir` 用 `release-list` 的 `.rootDir`。随后 `release-save` 会把该子目录改放到 `<certId>/`，之后以 `release-save` 的 `p12Path` 为准。

`release-list` / `release-save` 说明：

- 登记目录是用户主目录 `.ohos/release-signing`，由 `release-list` 的 `.rootDir` 给出。每个 `certId` 一个子目录：`.p12` 和同级 `material/`。`index.json` 记录 `certId`、`certName`、`alias`、`p12Path` 和已加密的两个密码。
- `release-list` 不创建目录。`.certs` 为空表示还没登记。`p12Exists == false` 的项不能用来签名。
- `release-save --pwd` 在最终 `.p12` 同级加密，明文不写入文件、不出现在 stdout。`--key-password` 和 `--store-password` 必须是同一套 `material/` 加密出来的 hex，且 `.p12` 同级已经有 `material/`。
- 登记成功后，新工程只下载 `.cer`、为当前应用新建或下载 Profile，把登记里的 `p12Path` / `alias` / 两个 hex 写入 `build-profile.json5`。不要把 `.p12` 拷进工程。回复里不要贴出 hex。

### 设备

| 子命令 | 必填 | 可选 | 产出 |
|--------|------|------|------|
| `device-add` | `--devices <JSON文件>` | — | `.successedCount` / `.failedCount` / `.failedAddDeviceDetail` |
| `device-list` | — | `--device-name`、`--from`、`--max`、`--order` | `.deviceList[]`（`.id` `.deviceName` `.udid`）、`.totalCount` |
| `device-delete` | `--device-ids` | — | **不可撤销**；每次执行前弹框确认具体名称 + id |

`--order`：`1` 创建时间降序 · `2` 名称升序。

`devices.json`：

```json
[{ "deviceName": "MyPhone", "udid": "<UDID>", "deviceType": 4 }]
```

`deviceType`：`1` 运动手表 · `2` 智能手表 · `4` 手机 · `5` 平板 · `8` 智慧屏 · `19` PC/2in1。

UDID 取自 `"$HDC" shell bm get --udid`（`HDC` 来自 [SKILL.md §3.1](../SKILL.md)）。`device-add` 即使 `.ret.code == 0` 也要检查 `.failedCount`，重复添加会计入失败。

### Profile

| 子命令 | 必填 | 可选 | 产出 |
|--------|------|------|------|
| `profile-create` | `--name`、`--type`、`--cert` certId、`-a` appId | `--device-ids`、`--acls` | `.provisionInfo.id`、`.provisionInfo.provisionDownloadUrl` |
| `profile-list` | `-a` | `--profile-id`、`--from`、`--max` | `.provisionList[]`（`.expireTime` / `.updateTime` 为 **毫秒**，见 SKILL §1.1） |
| `profile-update` | `--id`、`--device-ids` | — | `.provisionInfo`；device 列表为**整体覆盖**，不是追加 |
| `profile-delete` | `--id` | — | **不可撤销**；每次执行前弹框确认具体名称 + id |

`--type`：`1` 调试 · `2` 发布 · `3` 企业内部 · `6` 指定设备。调试类型必须带 `--device-ids`。

`profile-create` 的 `--acls` 是**逗号分隔的已授予权限名**（如 `ohos.permission.XXX,ohos.permission.YYY`），不是 JSON 文件。

### 证书指纹

| 子命令 | 必填 | 产出 |
|--------|------|------|
| `fp-add` | `-a`、`--fps` | `.ret` |
| `fp-list` | `-a` | `.ret` + 指纹列表 |
| `fp-delete` | `-a`、`--fps` | `.ret` |

### ACL 受限权限

| 子命令 | 必填 | 可选 | 产出 |
|--------|------|------|------|
| `acl-eligible` | `-a` | `-l` 语言（`zh`/`en`/`ru`）、`--start`、`--page-size` | 可申请权限列表 |
| `acl-apply` | `-a`、`--acls <JSON文件>` | `--attachment` | `.ret` |
| `acl-status` | `-a` | — | `.aclPermissionList[]`（`.name` `.status`）；**无 `.ret`** |
| `acl-query` | `-a` | — | `.userPermission` |

`acl-status` 的 `status`：`0` 申请中 · `1` 审核通过。审批以天计，**不要轮询**。

申请顺序、权限名来源和控制台入口见 [scene/openCapability.md](../scene/openCapability.md)。

`acls.json`（用于 `acl-apply`）：

```json
[{ "name": "ohos.permission.XXX", "reason": "用户给出的使用理由" }]
```

已授予的权限可在 `profile-create` 时用 `--acls`（逗号分隔权限名）带入 Profile。开放能力参数见 [open.md](open.md)，申请顺序见 [scene/openCapability.md](../scene/openCapability.md)。

---
