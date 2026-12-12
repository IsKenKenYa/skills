# connect-api-cli 命令参数

命令格式为 `connect-api-cli <分组> <子命令> [参数]`。安装见 [SKILL.md](../SKILL.md#安装并调用-cli)。细节以 `--help` 为准。

- JSON 文件参数是路径，UTF-8 无 BOM：`--devices` / `--body` / `acl-apply` 的 `--acls`。
- 逗号分隔：`--cert-ids` / `--device-ids` / `--fps` / `--pkg-ids` / `--tag-ids` / `--tester-ids` / `profile-create` 的 `--acls`。
- 短选项：`-a` App ID · `-p` 包名 · `-f` 文件 · `-c` 中国大陆标记（upload）· `-v` versionId · `-g` groupId。
- 时间字段是 Unix 毫秒。展示用北京时间，见 SKILL.md。

## open

申请开放能力：`POST /api/cgw-cpms/project-service/v1/open/services/order/apply`。`projectId`、`appId` 是 query，其余字段是 JSON body。申请顺序和「开放能力管理申请」入口见 [scene/openCapability.md](../scene/openCapability.md)。不要用 `provision acl-apply` 提交开放能力。

| 子命令 | 必填 | 可选 | 产出 |
|--------|------|------|------|
| `service-info` | `--project-id`、`-a` | `--service-name` | `.ret` 和服务聚合信息 |
| `apply` | `--project-id`、`-a`、`--service-name`、`--capability-name`、`--reason` | `--product-name`、`--enable-api true\|false`、`--service-config`、`--attachment` | `.ret`、`.applyId` |

`service-info`：`GET /api/cpms/project-service/v1/services-aggregate-info`。`projectId`、`appId` 是 query，`serviceName` 不传则返回全量。申请前先查这条。

申请 body 的取值：

- `serviceName`：`.services[].serviceName`
- `capabilityName`：同一条 `languages` 里 `language == zh_CN` 的 `name`（服务中文名称）。不要用 `capabilityKey`
- `sceneKey`：暂不传
- `reqSource`：CLI 固定写 `IDE`，不要另传

`--enable-api` 不传时不写入 body，服务端默认开通 API 开关。`--attachment` 是附件 objectId。`projectId`、`appId` 同时放在申请接口的 query 上。

```bash
connect-api-cli open service-info --project-id "$PROJECT_ID" -a "$APP_ID"
connect-api-cli open apply --project-id "$PROJECT_ID" -a "$APP_ID" \
  --service-name "<.services[].serviceName>" \
  --capability-name "<zh_CN 的 name>" \
  --reason "<申请理由>"
```

成功看 `.ret.code == 0`，申请单号在 `.applyId`。`serviceName` / `capabilityName` 必须来自 `open service-info`，禁止编造。
