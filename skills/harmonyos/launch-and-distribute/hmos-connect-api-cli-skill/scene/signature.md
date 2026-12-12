# 调试证书和发布证书签名

证书、设备、Profile 的参数见 [commands/provision.md](../commands/provision.md)。DevEco 路径只按 [SKILL.md](../SKILL.md) 的门禁，这里不写绝对路径。构建模式的硬规则也在 SKILL.md。时间戳按 SKILL.md 换算成北京时间。

前置：已有 `appId`（见 [appCreate.md](appCreate.md)）。签名、构建、hdc 之前先过 `DEVECO_HOME`。

| 用途 | 证书 / Profile | `--device-ids` | 产物 |
|------|----------------|----------------|------|
| 真机调试 | type `1` | 必须 | 签 HAP，走下面的调试段 |
| 上架 / 邀请测试 / 公开测试 | type `2` | 不要带 | 签 APP，构建见 [launch.md](launch.md) 或 [inviteTest.md](inviteTest.md) |

调试证书的 `--pwd` 按 provision.md 的 `csr-generate` 用 CSPRNG 生成后传入，不要问用户，禁止 `Math.random`，禁止回显。发布证书新建，或用户提供已有 `.p12`，才弹框问密码。下载地址有有效期，拿到立刻 `curl -o`。一律用命令返回的路径，不要手写，不要拷到工程根目录。没有 `certInfo` 就不要下载，错误码见 provision.md。

## 发布证书：先复用

每个账号最多 3 张（`cert-list -t 2` 的全部张数，含已过期、尚未废除）。`.p12` 和 `.cer` 跨应用共用。Profile（`.p7b`）跟包名绑定，每个应用各一份。开发者中心不下发私钥。登记在用户主目录 `.ohos/release-signing`（`release-list` 的 `.rootDir`）。只读这个目录，禁止搜盘，禁止到其他工程里找 `.p12`。调试证书不写这里。

按这个顺序，命中就停，不要 `csr-generate` / `cert-create`：

1. `release-list`，再 `cert-list -t 2`。登记项 `p12Exists == true`，且 `certId` 在云上未过期（`expireTime > Date.now()`，毫秒）→ 复用。不要问密码。多张命中时弹框让用户选（名称 + id + 北京时间过期时间）；只有一张就用它，并在回复里写明这三项。本工程已有这份 `.cer`，且 `.p7b` 已是当前 `appId` 的发布 Profile → 直接去构建 APP。
2. 登记没有可用项，但本工程 `build-profile.json5` 的发布 `signingConfigs` 已有存在的 `storeFile`、`keyAlias` 和加密密码，且 `.p12` 同级有 `material/` → `release-save --key-password --store-password`（不要 `--pwd`）。未过期发布证书只有一张就用它的 id 和名称；多张弹框。然后复用。
3. 云上有未过期发布证书，登记和本工程都没有私钥 → 弹框问 `.p12` 绝对路径、别名和密码。文件存在则 `release-save --pwd`，再复用。禁止自己搜这个文件。
4. 用户没有这把私钥：总数小于 3 才新建。已经 3 张就停。要空出名额须先废除一张确认没有任何应用在用的证书（每次弹框确认名称 + id）。不要自动 `cert-delete`。`204144765` 同样停，见 provision.md。

复用时不要 `csr-generate`、`cert-create`、`encrypt-pwd`。`.p12` 留在用户目录。`.cer` 和 `.p7b` 下载到工程 `.certs/reuse/<certId>/`。`profile-list -a` 里已有 `provisionType == 2`、证书名相同且未过期的 Profile 就下载那份，不要 `profile-create`。否则只新建发布 Profile，不要 `--device-ids`。`204144761` 回到 `profile-list`。

`build-profile.json5` 的 `storeFile` 用登记的 `p12Path`（绝对路径），`keyAlias` 用登记的 `alias`，两个密码用登记里的 hex，`certpath` / `profile` 指向刚落到工程里的文件。`signingConfigs.name` 须与 `products[].signingConfig` 一致。回复里不要贴出 hex。构建 APP 前确认 `products[].signingConfig` 指向发布套（`.p7b` 明文 `"type":"release"`），不要用调试段临时留下的 `default`。

```json5
{
  "name": "release",
  "type": "HarmonyOS",
  "material": {
    "certpath": "./.certs/reuse/<certId>/cert_<certId>.cer",
    "keyAlias": "<登记的 alias>",
    "keyPassword": "<登记的 hex>",
    "profile": "./.certs/reuse/<certId>/profile_<appId>.p7b",
    "signAlg": "SHA256withECDSA",
    "storeFile": "<登记的 p12Path 绝对路径>",
    "storePassword": "<登记的 hex>"
  }
}
```

新建只在第 4 步允许时做。先弹框收集密码。`--out-dir` 用 `release-list` 的 `.rootDir`，不要把发布 `.p12` 写进工程 `.certs/`。`cert-create --cert-type 2` 成功后下载 `.cer`，`profile-create --type 2` 下载 `.p7b`，再 `release-save --pwd`。响应没有 `certName` 时，用这次 `cert-create` 传入的名字。之后以 `release-save` 的 `p12Path` 为准，不要再跑 `encrypt-pwd`。`204144767` 不要换名再申请，回到复用。

下载 `.cer` / `.p7b` 时 PowerShell 用 `curl.exe`，不要用 `curl` 别名。对照已有 Profile 时用 `.provisionList[].certName` 和所选证书对齐。

## 调试证书和真机安装

用户说「运行到手机 / 装到真机 / hdc 安装」走这里。上架不要走这里。

调试只认本工程。`.certs/` 或 `build-profile.json5` 里已有完整调试套（同目录 `.p12` + `.cer` + `.p7b`，密码已是 `encrypt-pwd` hex）→ 直接构建安装。没有、或缺 `.p12` → 下面新建。禁止搜云侧签名，禁止在整盘、其他工程、Downloads 找旧 `.p12`。

1. 按 provision.md 生成调试密码，再 `csr-generate`（不传 `--filename`）。用返回的 `.csrPath` `.p12Path` `.storePath` `.cerPath` `.p7bPath` `.pwd`。
2. `cert-create --cert-type 1`。有 `certInfo` 才把 `.cer` 下载到 `.cerPath`。
3. 真机才注册设备。UDID 用 SKILL.md 推出的 `hdc`：`hdc shell bm get --udid`。已在 `device-list` 里就用那条 `.id`。否则 `device-add`，`deviceType` 用 provision.md 的设备枚举，不要用应用/测试的那套。`.ret.code == 0` 也要看 `failedCount`，重复添加计入失败，id 回查 `device-list`。
4. `profile-create --type 1 --device-ids <deviceId>`，把 `.p7b` 下载到 `.p7bPath`。
5. `encrypt-pwd` 必须带 `--config-dir`（用户主目录 `.ohos/config`，Windows 即 `%USERPROFILE%\.ohos\config`）。把返回的 hex 写入 `build-profile.json5`，不能填明文。材料在 `.p12` 同级。目录不存在时 CLI 会生成；报「无法读取加密材料」不要删掉已有 `material/`。

```json5
{
  "name": "default",
  "type": "HarmonyOS",
  "material": {
    "certpath": "./.certs/<随机数>/cert_<随机数>.cer",
    "keyAlias": "mykey",
    "keyPassword": "<encrypt-pwd 输出>",
    "profile": "./.certs/<随机数>/profile_<随机数>.p7b",
    "signAlg": "SHA256withECDSA",
    "storeFile": "./.certs/<随机数>/key_<随机数>.p12",
    "storePassword": "<encrypt-pwd 输出>"
  }
}
```
6. 构建前核对 `AppScope/app.json5` 的 `bundleName` 与开发者中心包名、`.p7b` 内包名完全一致。
7. `buildMode=debug` 只改编译模式，不改证书。hdc 看 `products[].signingConfig`。发布 Profile 无设备绑定，装真机必报 `signature verification failed due to not trusted app source`。hvigor 没有 `-p signingConfig=...`。
   - 调试套的 `.p7b` 明文 `"type":"debug"`，且 `debug-info.device-ids` 含当前 UDID。
   - 当前 product 已指向这套 → 不要改配置。
   - 指向发布套：已有调试套就记下原值，临时改成调试套的 `name`，安装结束（成功或失败）立刻改回。没有调试套就追加，不要覆盖发布套。
   - 禁止先装失败再回头改配置。
8. 当前会话导出 `DEVECO_SDK_HOME`（只导出，不写进 `.env`）。用 SKILL.md 的 `ohpm` / `hvigorw` 绝对路径：

```bash
"$OHPM" install
"$HVIGORW" assembleHap --mode module -p module=entry@default -p product=default -p buildMode=debug --no-daemon
```

未校验不要 `hdc install`。解包 `module.json`：本地调试预期 `app.buildMode=="debug"` 且 `app.debug==true`；`.p7b` 为 `"type":"debug"`。已有 hap 三项都满足且源码未改，可跳过重建。`"type":"release"` 回到上一步，不要装。

```bash
"$HDC" install ./entry/build/default/outputs/default/entry-default-signed.hap
"$HDC" shell aa start -a EntryAbility -b <包名>
```

临时改过 `signingConfig` 的，本步结束后立刻改回。`not trusted app source` 不要重试 install。安装失败按 bundleName、设备是否在 Profile 里、证书和 Profile 是否都是 type 1 的顺序排查。
