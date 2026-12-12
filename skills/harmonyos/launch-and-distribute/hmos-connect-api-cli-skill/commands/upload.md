# connect-api-cli 命令参数

命令格式为 `connect-api-cli <分组> <子命令> [参数]`。安装见 [SKILL.md](../SKILL.md#安装并调用-cli)。细节以 `--help` 为准。

- JSON 文件参数是路径，UTF-8 无 BOM：`--devices` / `--body` / `acl-apply` 的 `--acls`。
- 逗号分隔：`--cert-ids` / `--device-ids` / `--fps` / `--pkg-ids` / `--tag-ids` / `--tester-ids` / `profile-create` 的 `--acls`。
- 短选项：`-a` App ID · `-p` 包名 · `-f` 文件 · `-c` 中国大陆标记（upload）· `-v` versionId · `-g` groupId。
- 时间字段是 Unix 毫秒。展示用北京时间，见 SKILL.md。

## upload

| 子命令 | 必填 | 可选 |
|--------|------|------|
| `file` | `-a` appId、`-f` 文件路径 | `-r` 发布类型、`-c` 中国大陆标记、`--no-bind` |

- `-r`：`1` 全量发布（影响线上）· `6` HarmonyOS 测试。
- `-c`：`0` / `1`。
- HarmonyOS 软件包必须是 **`.app`**（[获取文件上传地址](https://developer.huawei.com/consumer/cn/doc/app/agc-help-upload-api-upload-url-0000002236201294)）。**不要上传 `.hap`**；HAP 只用于本地 `hdc install`。
- < 5MB 单文件上传，≥ 5MB 自动分片并合并。
- OBS 上传本身**不会**在 HarmonyOS 开发者中心产生软件包记录。上传 `.app` 且未使用 `-r 6` / `--no-bind` 时，会接着调用 [更新应用软件包信息](https://developer.huawei.com/consumer/cn/doc/doccenter-submission/agc-help-publish-api-app-package-info-update-0000002236201250) 上报。
- **成功时 stdout 为 JSON**（`.ret.code`、`.fileName`、`.objectId`；上报成功还有 `.packageId`、`.bound`），不是 `Upload successful.`。只有 JSON 且 `.bound == true` 才表示已上报。失败时 stderr 出现 `Upload failed:` 或 `Package report failed:`。大文件别中途打断；中断后重跑整条命令即可，不需清理分片。
- `-r 6` 只传到 OBS（`.bound == false`），用返回的 `.objectId` 再跑 `test pkg-add`。

---
