# connect-api-cli 命令参数

命令格式为 `connect-api-cli <分组> <子命令> [参数]`。安装见 [SKILL.md](../SKILL.md#安装并调用-cli)。细节以 `--help` 为准。

- JSON 文件参数是路径，UTF-8 无 BOM：`--devices` / `--body` / `acl-apply` 的 `--acls`。
- 逗号分隔：`--cert-ids` / `--device-ids` / `--fps` / `--pkg-ids` / `--tag-ids` / `--tester-ids` / `profile-create` 的 `--acls`。
- 短选项：`-a` App ID · `-p` 包名 · `-f` 文件 · `-c` 中国大陆标记（upload）· `-v` versionId · `-g` groupId。
- 时间字段是 Unix 毫秒。展示用北京时间，见 SKILL.md。

## test

邀请测试 / 公开测试版本、分组、邀请码、公开链接与测试反馈。多数写操作通过 `--body <JSON文件>` 传参。

### 测试版本

| 子命令 | 必填 | 可选 | 产出 / 备注 |
|--------|------|------|-------------|
| `version-create` | `-a`、`--test-type`、`--test-desc` | `-r`（默认 `6`）、`--onshelf-self-detect` | `.versionId` |
| `version-detect` | `-a`、`-v` | — | 上架自检报告 |
| `pkg-add` | `-a`、`--file-name`、`--object-id` | `--distribute-mode` | 绑定已上传包 |
| `version-update` | `-a`、`--body`（须含 `versionId`） | — | 绑定 pkg/分组/语言，并写测试起止时间。邀请测试再写 `displayArea` 和 `needShareLink` |
| `version-release` | `-a`、`--body`（须含 `versionId`） | — | 生效/发布设置 |
| `version-opentest` | `-a`、`--body`（须含 `versionId`） | — | 仅改**已在测或等待生效**版本的时间、额度、追加分组。提审前的时间不要走这里 |
| `version-submit` | `-a`、`-v` | — | 提交测试版审核 |
| `version-stop` | `-a`、`-v` | — | 停止测试版 |
| `version-delete` | `-a`、`-v` | — | 删除测试版 |

`--test-type`：`3` 邀请测试 · `4` 公开测试。`--test-desc` 最多 50 字。`--onshelf-self-detect`：`0` / `1`。`--distribute-mode`：`1` 测试专区 · `2` AppGallery。

典型链路：`version-create` → `upload file -r 6` → `pkg-add` → 邀请测试按 [scene/inviteTest.md](../scene/inviteTest.md) 弹框复用已有群组或新增群组，成员为空再提示新增成员 → **一次** `version-update`（下面的 body）→ `version-submit`。`version-submit` 只传 `versionId`，包、设备、语言、测试时间和邀请测试的展示区域都要在提交前写进 `version-update`。公开测试不要选群组。

`version-update` 的 `--body`（UTF-8 无 BOM）至少包含：

```json
{
  "versionId": "<version-create 的 versionId>",
  "pkgId": "<pkg-add 的 pkgVersion[0]>",
  "deviceTypes": [{ "deviceType": 4 }],
  "languages": [
    {
      "language": "zh-CN",
      "appName": "应用名称",
      "appDesc": "应用介绍，至少 2 个字符",
      "briefInfo": "一句话简介",
      "newFeatures": "测试说明",
      "deviceMaterials": [
        {
          "deviceType": 4,
          "showType": 0,
          "appIcon": "<upload file --no-bind 的 objectId>"
        }
      ]
    }
  ],
  "distCountryList": "CN",
  "openTestInfo": {
    "startTime": "<Date.now() 的毫秒>",
    "endTime": "<startTime 加 7 天的毫秒>",
    "testTaskInfo": {
      "groupInfos": [{ "groupId": "<弹框选定或本轮 group-add 的 groupId>" }],
      "displayArea": "1",
      "needShareLink": 1
    }
  }
}
```

上面的 `testTaskInfo` 只给邀请测试。公开测试删掉 `testTaskInfo`，不要写 `displayArea`。邀请测试和公开测试都不要 `screenShots`，只要 `appIcon`。正式上架不走这个 body，提交信息到「版本信息」页填写。

| 字段 | 取值 |
|------|------|
| `pkgId` | `test pkg-add` stdout 的 `.pkgVersion[0]`。不是 `upload file` 的 `objectId` |
| `deviceTypes[].deviceType` | `4` 手机 · `5` 平板 · `8` 智慧屏 · `12` 智能手表 · `14` 运动手表 · `19` PC/2in1。对照 `module.json5`：`phone`→4、`tablet`→5、`tv`→8、`2in1`→19。`wearable` 先问用户是智能手表还是运动手表。`deviceType` 为 4 时系统会默认 `appAdapters` 为 5，不必再写 |
| `languages` | `appDesc`、`newFeatures` 必填。`deviceMaterials[].deviceType` 与上面的设备类型一致，并带 `appIcon`。邀请测试不要写 `screenShots` |
| `showType` | 邀请测试的图标可写 `0`。不要为测试版准备介绍截图 |
| `appIcon` | 邀请测试只要这一张。用 `upload file -a <appId> -f <图标> --no-bind` 的 `objectId`，不要加 `-r 1`。不要截手机画面来当图标 |
| `screenShots` | 邀请测试和公开测试不要传。正式上架也不要在 CLI 里写这个字段 |
| `distCountryList` | 字符串，不是数组。大陆写 `"CN"`，多个国家用英文逗号，不能只写 `OTHER`。参数表标了仅公开测试，邀请测试提审仍会报 `version distCountryList can not be null`，同样写上。不要翻 CLI 源码，不要搜接口文档 |
| `extInfo.privacyPolicy` | 提审报 `privacyPolicy is necessary` 时必填，最长 512。先用 `publish app-info` 里已有的 `.appInfo.privacyPolicy`。没有就问用户要真实网址，问到再写入这次 `version-update`。`privacyRightsUrl` 仍是选填。应用负责人不写在 `extInfo` |
| `openTestInfo.startTime` / `endTime` | **提审前必填**，Unix **毫秒**。默认 `startTime = Date.now()`，`endTime = startTime + 7 * 24 * 60 * 60 * 1000`，不要问用户。邀请测试最长 90 天，公开测试最长 30 天。用解释器算，禁止手算、禁止 `toISOString()`。不要把这对时间写进 `version-opentest` |
| `openTestInfo.testTaskInfo.displayArea` | **仅邀请测试**，提审前必填，字符串 `"1"`（应用市场客户端测试专区）。不要问用户，不要写成数字。不是 `pkg-add` 的 `--distribute-mode`。公开测试不要默认写：不填继承上一版本，空字符串表示不在测试专区展示 |
| `openTestInfo.testTaskInfo.groupInfos` | 带上 `testTaskInfo` 时必填。邀请测试在 `version-update` 前按 [scene/inviteTest.md](../scene/inviteTest.md) 弹框：复用 `group-list` 的群组，或 `group-add` 新增。`groupId` 用用户选定的那一个，禁止编造。`group-list` 空 body 401 时不要停，改让用户新增或填写已有 `groupId`。选定后成员为空（`addedTestersNum` 为 0、`.testerInfo` 为空，或刚新建）必须弹框提示新增测试群组成员，用户给出账号再 `group-user-add` |
| `openTestInfo.testTaskInfo.needShareLink` | **仅邀请测试**，默认 `1`（让服务端生成版本分享链接）。不要问用户。`0` 表示不生成。链接本身不在这次响应里。只有 `version-submit` 的 `.ret.code == 0` 之后才用 `publish app-info -r 6 -v` 读取 `.appInfo.shareLink` 并展示。提审未成功不要查、不要展示。公开测试不要默认写。不要改查 `public-link-query` |

`version-submit` 返回 `.ret.code == 204144757`，或 msg 含「请到 HarmonyOS 开发者中心页面 选择 HarmonyOS 分类」、`category information is incorrect`、`select harmony category` 时，HarmonyOS 分类为空或不正确。调用 `publish app-info-update` 更新 `harmonyChildType`、`kindMainTag`，并带上 `publishCountry`、`encrypted`。不要按报错文案打开网站。字段见 [publish.md](publish.md) 的 `app-info-update`。邀请测试的图标仍在本命令的 `deviceMaterials.appIcon`，不要补 `screenShots`。提审未成功不要展示分享链接和「测试版本列表」。

`version-submit` 返回 `.ret.code == 204144692` 且 msg 含 `open test time not exist` 时，缺的是 `openTestInfo` 的起止时间。回到上面的 `version-update`，带上原来的 pkgId / 设备 / 语言，并补上默认 7 天的 `openTestInfo`，然后再 `version-submit`。不要改走 `version-opentest`。

`version-submit` 返回 `.ret.code == 204144692` 且 msg 含 `displayArea is necessary for invite test` 时，缺的是邀请测试的展示区域。回到上面的 `version-update`，保留 pkgId / 设备 / 语言 / 起止时间，在 `openTestInfo.testTaskInfo` 里写 `displayArea` `"1"` 和已选定群组的 `groupInfos`。还没有分组就按 [scene/inviteTest.md](../scene/inviteTest.md) 弹框选定，不要不问就 `group-add`。`displayArea` 不要问用户，不要改走 `version-opentest`。公开测试不要为此补 `displayArea`。

`version-submit` 返回 `.ret.code == 204144692` 且 msg 含 `developer info is necessary` 时，缺的是应用负责人（`appReviewName` / `appReviewEmailInfo.account` / `appReviewPhoneInfo.account`）。邀请测试也调用 `publish app-info-update` 写入。缺值就在对话里问，问到就调用，不要改口让用户去控制台 **应用上架 → 版本信息 → 联系方式**。**应用上架 → 应用信息 → 开发者服务信息**（`customInfo` 客服邮箱/电话、`developerWebsite`）是选填，单独补它清不掉这条错误。开发者名称来自账号实名，接口不能改。只有这次 `app-info-update` 真的返回空 body 的 HTTP 401 才停，见 [errorcode.md](errorcode.md)。不要为此 logout / login。查分享链接的 `publish app-info -r 6 -v` 会返回 JSON。

同一错误码的其他 msg：

| msg | 处理 |
|-----|------|
| `appInfo is null or package list is empty` | 回到这次 `version-update`，补 `pkgId`（`pkg-add` 的 `.pkgVersion[0]`）和 `languages` |
| `version multidevice info is empty` | 补 `deviceTypes`，以及每条 `languages[].deviceMaterials[].deviceType` |
| `privacyPolicy is necessary` | 见上表 `extInfo.privacyPolicy`，写回这次 `version-update` |
| `version distCountryList can not be null` | `distCountryList` 写字符串 `"CN"`，不要写成数组。参数表标仅公开测试，邀请测试提审也要写 |
| `The pkg is not compiled completely` | 包还在解析。`publish compile-status --pkg-ids` 用 `pkg-add` 的 `.pkgVersion[0]`。`0` 再提审，`2` 停。`1` 不要结束本轮：按 [scene/inviteTest.md](../scene/inviteTest.md) 每隔 5 秒再查，到 `0` 再 `version-submit`。不要改包重传 |
| `registeredIdType and registeredIdNumber can not be null` | 备案字段，走 [publish.md](publish.md) 的 `app-info-update`。与应用负责人不是同一件事 |

提审成功之后怎么生成邀请码、读分享链接、给「测试版本列表」，见 [scene/inviteTest.md](../scene/inviteTest.md)。`.ret.code != 0` 时不要展示那些链接。

### 测试分组

| 子命令 | 必填 | 可选 |
|--------|------|------|
| `group-add` | `-a`、`--name` | `--type`（`0` 外部默认 · `1` 内部） |
| `group-list` | `-a` | `--type`、`--current`、`--page-size` |
| `group-edit` | `-a`、`-g`、`--name` | — |
| `group-delete` | `-a`、`-g` | — |
| `group-user-list` | `-a`、`-g` | `--current`、`--page-size` |
| `group-user-add` | `-a`、`--body`（含 `groupId`、`hwAccount`；`nickName` 可选） | — |
| `group-user-delete` | `-a`、`-g`、`--tester-ids` | — |
| `group-notify` | `-a`、`-g`、`--tester-ids` | 向成员发邀请测试通知。成功看 `.ret.code == 0`（publish 风格，不是 `rtnCode`） |

邀请测试在提审前按 [scene/inviteTest.md](../scene/inviteTest.md) 弹框复用或新增群组。选定群组的成员为空时，再弹框提示新增测试群组成员，用户给出账号后才 `group-user-add`。外部群组手机号写 `86-手机号`。成功看 `rtnCode == 0`。禁止编造账号。

### 邀请码

| 子命令 | 必填 | 备注 |
|--------|------|------|
| `invite-code-create` | `-a`、`-g`、`--valid-days`、`--invite-limit` | 邀请测试提审成功后自动调用。`--valid-days 30`（仅支持 30 天），`--invite-limit 1000`（最大 10000）。不要问用户。成功看 `rtnCode == 0` 和 `.invitationCode`。`businessCode == 100` 改 `invite-code-list`。已切换 AppTest 时本接口不可用，改用公开链接里的 `inviteCode` |
| `invite-code-list` | `-a`、`-g` | — |
| `invite-code-stop` | `-a`、`--code-id` | — |
| `invite-code-delete` | `-a`、`--code-id` | — |

### 公开链接

| 子命令 | 必填 | 可选 |
|--------|------|------|
| `public-link-create` | `-a`、`-g`、`--limit` | AppTest 群组公开链接。邀请测试的版本分享链接不要走这里，用 `publish app-info -r 6 -v` 的 `.appInfo.shareLink`。未切换 AppTest 时 `rtnCode` 为 2 |
| `public-link-edit` | `-a`、`-g` | `--limit`、`--status` |
| `public-link-query` | `-a`、`-g` | 查的是 AppTest 公开链接 `.publicLinkInfo.publicLink`，不是 `needShareLink` 生成的版本分享链接。未切换 AppTest 时 `rtnCode` 为 2，msg 含 `permission denied by api permission control`。这是权限不足，不是登录失效 |

### 测试反馈

`--body` 传的是**JSON 文件路径**（不是内联字符串）。`appId` 走 `-a`，**不要**写进 body。

这三条返回的是 **`rtnCode` 风格**（不是 `.ret.code`）：`rtnCode == 0` 才算成功。列表为空且 `rtnCode == 0` 表示该时段无反馈，属于成功。

| 子命令 | 必填 | 产出 / 备注 |
|--------|------|-------------|
| `feedback-dimension` | `-a`、`--body` | `.dimensionData`；按维度聚合 |
| `feedback-query` | `-a`、`--body` | `.feedbackInfos[]`、`.pageInfo` |
| `feedback-delete` | `-a`、`--body` | 不可撤销；body 须含 `delFeedBackInfos` |

#### `feedback-dimension` / `feedback-query` 共用过滤字段

| 字段 | 必填 | 类型 | 说明 |
|------|------|------|------|
| `startTime` | 建议 | number | 起始时间，**Unix 毫秒**（约 13 位） |
| `endTime` | 建议 | number | 结束时间，**Unix 毫秒**；须 ≥ `startTime` |
| `appVersions` | 否 | string[] | 应用版本过滤 |
| `models` | 否 | string[] | 设备型号过滤 |
| `deviceVersions` | 否 | string[] | 系统版本过滤 |
| `machineTypes` | 否 | string[] | 设备类型过滤 |

`feedback-query` **额外**分页字段：

| 字段 | 必填 | 类型 | 说明 |
|------|------|------|------|
| `currentPage` | 建议 | number | 当前页，从 **1** 起 |
| `pageSize` | 建议 | number | 每页条数 |

`feedback-dimension` body 示例（近 30 天维度统计）：

```json
{
  "startTime": 1754006400000,
  "endTime": 1756684800000
}
```

`feedback-query` body 示例（近 30 天第 1 页）：

```json
{
  "startTime": 1754006400000,
  "endTime": 1756684800000,
  "currentPage": 1,
  "pageSize": 10
}
```

带可选过滤时把数组字段一并写入同一文件，例如 `"appVersions": ["1.0.0"]`。

```bash
# 生成近 30 天 body（Unix / Git Bash；毫秒）
node -e 'const e=Date.now(),s=e-30*864e5; require("fs").writeFileSync("feedback-query.json", JSON.stringify({startTime:s,endTime:e,currentPage:1,pageSize:10}))'
connect-api-cli test feedback-query -a "$APP_ID" --body ./feedback-query.json 2>/dev/null | jq '{rtnCode, total: .pageInfo.totalRecord, n: (.feedbackInfos|length)}'

node -e 'const e=Date.now(),s=e-30*864e5; require("fs").writeFileSync("feedback-dim.json", JSON.stringify({startTime:s,endTime:e}))'
connect-api-cli test feedback-dimension -a "$APP_ID" --body ./feedback-dim.json 2>/dev/null | jq '{rtnCode, rtnDesc, n: (.dimensionData|length)}'
```

Windows PowerShell 写 body 时**禁止** `Set-Content -Encoding utf8`（会带 BOM，`JSON.parse` 失败）。用无 BOM UTF-8，或上面的 `node -e`：

```powershell
$end = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$start = [DateTimeOffset]::UtcNow.AddDays(-30).ToUnixTimeMilliseconds()
$body = "{`"startTime`":$start,`"endTime`":$end,`"currentPage`":1,`"pageSize`":10}"
[System.IO.File]::WriteAllText("$pwd\feedback-query.json", $body, (New-Object System.Text.UTF8Encoding $false))
connect-api-cli test feedback-query -a $APP_ID --body .\feedback-query.json
```

成功时 `feedback-query` 典型形态：

```json
{
  "rtnCode": 0,
  "rtnDesc": "success",
  "feedbackInfos": [],
  "pageInfo": { "current": 1, "pageSize": 10, "totalRecord": 0, "totalPage": 0 }
}
```

`feedback-dimension` 成功看 `rtnCode == 0` 与 `.dimensionData`；若 `rtnCode: -1` 且描述含「应用不存在」，而同 appId 的 `feedback-query` / `publish app-info` 正常，多半是该应用未开通维度能力或接口侧限制，**不是** body 字段名写错——不要靠改时间单位（秒/毫秒）反复试。

#### `feedback-delete` body

| 字段 | 必填 | 类型 | 说明 |
|------|------|------|------|
| `delFeedBackInfos` | 是 | array | `[{ "problemId": "<id>", "testerId": "<id>" }]`，值来自 `feedback-query` 的 `.feedbackInfos[]` |
| `deleteMode` | 建议 | number | 删除模式（以 HarmonyOS 开发者中心文档为准；常见传 `1`） |

```json
{
  "deleteMode": 1,
  "delFeedBackInfos": [{ "problemId": "<problemId>", "testerId": "<testerId>" }]
}
```

执行前先问用户；`problemId` / `testerId` **禁止编造**。

---
