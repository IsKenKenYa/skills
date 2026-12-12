# 邀请测试

正式上架不要进这里，走 [launch.md](launch.md)。本节包含邀请测试和公开测试。发布证书和 release `.app` 的构建与 launch.md 相同，上传改用 `-r 6`。不要为素材去装机截图。字段和 `version-submit` 错误码以 [commands/test.md](../commands/test.md) 为准，分类和负责人的字段在 [commands/publish.md](../commands/publish.md)。

## 缺的资料一次弹框

提审前先读 `publish app-info`。隐私政策网址和应用负责人放进**同一次弹框**，用户提交后立刻写入并继续。不要在对话里逐项追问，不要结束本轮。分类仍按 [commands/publish.md](../commands/publish.md)：查应用游戏分类附录，对不上再问用户要哪一类，不要按报错文案打开网站。

| 缺什么 | 弹框要什么 | 写到哪里 |
|--------|------------|----------|
| `.appInfo.privacyPolicy` 为空 | 真实隐私政策网址 | 这次 `version-update` 的 `extInfo.privacyPolicy` |
| 没有应用负责人 | 姓名、邮箱、手机，三项一起要 | `publish app-info-update` 的 `appReviewName`、`appReviewEmailInfo.account`、`appReviewPhoneInfo.account` |

## 邀请测试先选群组

只对邀请测试（`--test-type 3`）。公开测试不要选群组，不要 `group-add`。在 `version-update` 之前做完。`groupInfos` 只用这里确定的 `groupId`，禁止编造，不要默认新建。

1. `test group-list -a`。成功看 `rtnCode == 0`，群组在 `.groups[]`（`groupId`、`groupName`、`addedTestersNum`）。
2. **弹框**让用户选：复用已有群组，或新增群组。已有群组列出名称、`groupId` 和成员数。列表为空时只给新增，并说明当前没有可复用的群组。
3. 空 body 401（见 [commands/errorcode.md](../commands/errorcode.md)）：不要 logout，不要停掉提审。弹框改为「新增群组」或「填写已有 groupId」。
4. 复用：用用户选中的 `groupId`，不要再 `group-add`。新增：同一次弹框收集群组名称，再 `test group-add -a --name`。`groupId` 用返回的 `.groupId`（成功看 `rtnCode == 0`）。用户没选就停，不要自己起名新建。
5. 选定后看成员。复用用该组的 `addedTestersNum`。没有这个字段，或 `groupId` 是用户手填的，再 `test group-user-list -a -g`，看 `.testerInfo`。下面任一情况都算空：`addedTestersNum` 为 0、`.testerInfo` 为空、或刚 `group-add` 的新群组。
6. 成员为空就再弹框，提示「该测试群组还没有成员，请新增测试群组成员」。要华为账号：外部群组手机号写成 `86-手机号`，或邮箱；昵称可选。用户提交后立刻 `group-user-add`，每个账号一次。成功看 `rtnCode == 0`。禁止编造账号。只有用户明确说稍后用邀请码添加，才继续提审。不要静默跳过这次提示。

`group-user-add` 的 `--body`（UTF-8 无 BOM）：

```json
{
  "groupId": "<上面确定的 groupId>",
  "hwAccount": "<用户给的华为账号>",
  "nickName": "<可选>"
}
```

## 顺序

1. `test version-create -a --test-type <3 邀请 / 4 公开> --test-desc -r 6`。`.versionId` 为空就停。
2. `upload file -a -f <release .app> -r 6`。必须有 `.objectId`。`.bound == false` 是预期。不要传 `.hap`，不要用 `-r 1`。
3. `test pkg-add`。`file-name` 和 `objectId` 用上一步的返回，禁止编造。后面的 `pkgId` 是 `.pkgVersion[0]`，不是 `objectId`。
4. 邀请测试（`--test-type 3`）按上面的「邀请测试先选群组」：弹框复用已有群组或新增群组；成员为空再提示新增测试群组成员。`groupId` 用用户选定的那一个。公开测试跳过。
5. **一次** `test version-update` 写完再提审。不要先 `version-submit` 再按报错逐项补。这次 body 直接带上：
   - `pkgId`、`deviceTypes`、`languages`（`appDesc`、`newFeatures`、`deviceMaterials.appIcon`）
   - `distCountryList` 字符串 `"CN"`
   - `extInfo.privacyPolicy` 用上面弹框得到的真实网址，或 `app-info` 里已有的网址
   - `openTestInfo.startTime` 用当前毫秒，`endTime` 加 7 天。不要问用户。邀请测试最长 90 天，公开测试最长 30 天。提审前不要调用 `version-opentest`
   - 邀请测试再写 `openTestInfo.testTaskInfo`：`displayArea` 字符串 `"1"`，`needShareLink` 为 `1`，`groupInfos` 为上面选定的 `groupId`。`displayArea` 和 `needShareLink` 不要问用户。公开测试不要默认写 `testTaskInfo`
6. 图标：`upload file -a -f <图标> --no-bind`，把 `objectId` 填进 `appIcon`。不要加 `-r 1`。不要写 `screenShots`，不要截手机画面，不要把图标复制成截图。
7. `publish compile-status`，`--pkg-ids` 用 `pkg-add` 的 `.pkgVersion[0]`。不要用 `package-info`，不要搜状态含义。
   - `0`：再 `version-submit`。
   - `2`：停。不要改包重传。
   - `1`：包还在解析。告诉用户一次「软件包解析中，每 5 秒再查，解析完成再提审」，然后继续。每隔 5 秒再查同一条 `compile-status`，直到变成 `0` 或 `2`。PowerShell 用 `Start-Sleep -Seconds 5`，bash 用 `sleep 5`。不要每 5 秒再报一次进度，不要说「本次不提」就结束本轮。`version-submit` 的 msg 含 `The pkg is not compiled completely` 时同样进入这个轮询，到 `0` 再提审。
8. `version-submit` 的请求体只有 `versionId`。`.ret.code == 204144692` 的具体原因在 msg 里，按 test.md 回到这次 `version-update` 或 `publish app-info-update`，不要改提交命令。`204144757` 按 publish.md 更新分类，不要按报错文案打开网站。`developer info is necessary` 用上面的弹框补负责人，不要改口让用户去控制台「版本信息 → 联系方式」。客服邮箱和官网清不掉这条错误。负责人或隐私政策还缺时，用上面同一次弹框收齐后立刻再提审。提审未成功不要查询、也不要展示分享链接、邀请码和「测试版本列表」。

版本已经是「正在测试」或「等待生效」之后，才用 `version-opentest` 改时间、额度或追加分组。

## 提审成功之后

只有邀请测试 `version-submit` 的 `.ret.code == 0` 之后，才做下面这些。不要问用户要不要生成。禁止编造，不要轮询审核结论。生成和查询都没有的项写「暂无」。

```bash
connect-api-cli test invite-code-create -a "$APP_ID" -g "$GROUP_ID" --valid-days 30 --invite-limit 1000
connect-api-cli publish app-info -a "$APP_ID" -r 6 -v "$VERSION_ID"
```

| 告诉用户 | 取值 |
|----------|------|
| 审核状态 | 本次提交成功即「已提交审核」。不要写成审核通过 |
| 测试者 | `test group-user-list` 的 `.testerInfo`。空列表写暂无 |
| 邀请码 | `invite-code-create` 的 `.invitationCode`。成功看 `rtnCode == 0`。`businessCode == 100` 改 `invite-code-list`，不要再创建。仍然没有才写暂无 |
| 分享链接 | `publish app-info -a -r 6 -v` 的 `.appInfo.shareLink`。空则暂无。不要用 `public-link-query` |
| 一并带上 | `versionId`、上面选定的群组名称，以及下面的入口 |

`--valid-days` 文档仅支持 30 天，`--invite-limit` 默认 1000，最大 10000。`needShareLink` 为 `1` 只负责让服务端生成，地址不在 `version-update` 的响应里。`public-link-query` 返回 `rtnCode` 2 是 AppTest 权限，不是登录失效。已切换 AppTest 时 `invite-code-create` 不可用，改用公开链接里的 `inviteCode`。

`projectId` 优先从 `project list` 里 `appList` 含当前 `appId` 的那条取。新建应用后 `appList` 仍可能是空的，这时用 `publish app-info` 的 `.appInfo.projectId`，或这次 `app-create` 已经确认过的 `projectId`。缺 `appId` 或 `projectId` 就不要发。路径 `172249065903122945` 不变。只输出可点击文字，不要把 URL 原文贴出来，也不要把 `.appInfo.shareLink` 当成这个入口：

[测试版本列表](https://developer.huawei.com/consumer/cn/hdc-console/index.html#/app/172249065903122945?appId=<appId>&projectId=<projectId>)

公开测试提审成功只报审核状态和 `versionId`。不要生成邀请码或公开链接，也不给「测试版本列表」。
