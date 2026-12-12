# 申请 ACL 和开放能力

ACL 参数见 [commands/provision.md](../commands/provision.md)，开放能力参数见 [commands/open.md](../commands/open.md)。两条申请不要互相代替。`appId` 来自 `publish app-id -p <包名>` 的 `.appids[0].value`。还没取到就不要发控制台入口。

给用户时只输出可点击文字，不要把 URL 原文贴出来，不要写入 token 或 Team ID。两条入口都只拼当前工程的 `appId`，不要拼 `projectId`。路径数字固定：ACL 是 `101653523124950066`，开放能力是 `101653523124950014`。不要改回旧的 `101653523124950145`，也不要用 `#/app/`。审批以天计，给出入口后结束，不要轮询。

## ACL

用户说「申请某个权限」或点名一项受限能力时，就是本节。`module.json5` 的 `requestPermissions` 只是本地声明，没有 `acl-apply` 且 `.ret.code == 0`，这次申请不算完成。

1. `provision acl-eligible -a <appId>`。权限名从返回列表对上，不要凭记忆写死。
2. 用户没给申请理由时先问，不要编造理由后提交。
3. 把 `[{"name":"<权限名>","reason":"<用户给出的理由>"}]` 写成无 BOM 的 `acls.json`，再 `provision acl-apply -a <appId> --acls acls.json`。
4. `acl-status` 的 `status`：`0` 申请中，`1` 通过。不要轮询。
5. 成功后给出 [ACL权限申请](https://developer.huawei.com/consumer/cn/hdc-console/index.html#/home/101653523124950066?appId=<appId>)。

已授予的权限用 `provision acl-query -a <appId>` 查，可在 `profile-create` 时用 `--acls`（逗号分隔权限名，不是 JSON 文件）带入 Profile。`acl-eligible` / `acl-status` / `acl-query` 的空 body HTTP 401 见 [commands/errorcode.md](../commands/errorcode.md)。

## 开放能力

室内高精度定位、位置语义、围栏后台唤醒、获取蓝牙扫描信息等走 `open apply`，不要用 `acl-apply`。字段和取值见 [commands/open.md](../commands/open.md)。

1. 先 `open service-info`。`serviceName` / `capabilityName` 用返回值，禁止编造。还不知道这两个名字时不要调用 `open apply`。
2. 再 `open apply`。成功看 `.ret.code == 0`，申请单号在 `.applyId`。
3. 给出 [开放能力管理申请](https://developer.huawei.com/consumer/cn/hdc-console/index.html#/home/101653523124950014?appId=<appId>)。

定位类能力让开发者先看[开放能力申请准备](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/location-apply-open-capability#开放能力申请准备)，再给这个入口。
