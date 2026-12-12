# 应用信息和软件包管理

字段表在 [commands/publish.md](../commands/publish.md)，上传参数在 [commands/upload.md](../commands/upload.md)。这里只排使用顺序。正式上架见 [launch.md](launch.md)，邀请测试见 [inviteTest.md](inviteTest.md)。

## 改哪条信息走哪条命令

| 要改的内容 | 命令 |
|------------|------|
| HarmonyOS 分类、应用负责人、备案、发布国家 | `publish app-info-update`。分类 ID 查[应用游戏分类](https://developer.huawei.com/consumer/cn/doc/doccenter-connect-api/agc-help-connect-api-appendix-apptype-0000002271160689)，没有分类查询接口。写完用 `publish app-info -a -l zh-CN` 回读 |
| 内容分级 / 年龄分级 | 先 `publish age-rating-capture`，等用户在问卷页作答，再用生成的 body 调 `publish age-rating`。不要手写 `feedback`，不要用 `{}`。问卷行为见 [commands/publish.md](../commands/publish.md) |
| 版本说明、图标、介绍截图（正式上架） | 不在 CLI 代填。上传成功后按 launch.md 把用户带到「版本信息」 |
| 邀请测试图标 | 不在 `app-info`。见 inviteTest.md，写在 `test version-update` 的 `deviceMaterials.appIcon` |
| 测试提审报的分类、负责人、备案 | 错误码在 [commands/test.md](../commands/test.md)，修复仍调用上面的 `app-info-update` 或重写同一次 `version-update` |

`app-info-update` 先调用。只有这次调用真的返回空 body 的 HTTP 401 才停，见 [commands/errorcode.md](../commands/errorcode.md)。不要预判而不调用。

## 软件包

HarmonyOS 商店和测试分发只上传 `.app`，不要上传 `.hap`。

- `upload file` 且未使用 `-r 6` / `--no-bind`：CLI 会接着上报。成功看 stdout `.bound == true` 且有 `.packageId`。只有 OBS 成功、未上报时，控制台软件包管理是空的。旧流程或 `--no-bind` 之后再跑 `publish package-update`。
- `-r 6`：`.bound == false` 是预期，用返回的 `objectId` 再 `test pkg-add`。
- 图标等非软件包：`upload file --no-bind`，不要加 `-r 1`。
- 上报成功后的解析状态用 `publish compile-status`。正式上架只查一次，不要 `Start-Sleep`。邀请测试和公开测试在 `successStatus` 为 `1` 时按 [inviteTest.md](inviteTest.md) 每隔 5 秒再查。状态含义写在 publish.md 该命令上。正式上架的 `--pkg-ids` 用本次上传的 `.packageId`；测试包用 `pkg-add` 的 `.pkgVersion[0]`。
- `submit` / `shelf-off` / `cancel-review` 先问用户。正式提交走 launch.md 的 `publish submit -r 1`，邀请测试不要用这条。

下载地址有有效期的是证书和 Profile，见 [signature.md](signature.md)，不要和软件包上传混在一次等待里。
