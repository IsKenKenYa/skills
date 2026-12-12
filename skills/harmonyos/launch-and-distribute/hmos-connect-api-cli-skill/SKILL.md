---
name: hmos-connect-api-cli-skill
description: 用 npm 安装的 connect-api-cli 操作华为 HarmonyOS 开发者中心。Use when 用户提到 HarmonyOS 开发者中心、华为应用市场、hmos-connect-api-cli-skill、connect-api-cli、登录、退出登录、创建应用、创建元服务、查询 App ID、上架、上传 APP、内容分级、年龄分级、构建 app/release/debug 包、assembleApp、assembleHap、运行到手机、真机运行、hdc、发布证书、调试证书、Profile、p7b、csr、encrypt-pwd、ACL、申请权限、受限权限、开放能力、邀请测试、公开测试或软件包管理。
license: Apache-2.0
metadata:
  author: harmonyos-dev-skills
  version: "1.1.16"
  created: "2026-09-03"
  updated: "2026-12-02"
  keywords: [ "connect-api-cli", "hmos-connect-api-cli-skill", "publish", "certificate", "profile", "upload", "acl", "open-capability", "atomic-service"]
compatibility: Requires Node.js LTS and connect-api-cli 1.1.16 or later. Optional jq on bash. Signing/build/hdc needs DEVECO_HOME in project .env.
---

# hmos-connect-api-cli-skill：操作华为 HarmonyOS 开发者中心

本 skill 通过 npm 安装的 `connect-api-cli` 操作 HarmonyOS 开发者中心。命令参数在 `commands/`，使用顺序在 `scene/`。拿不准就 `connect-api-cli <分组> <子命令> --help`。

注意当前 AGC 已经日落，请不要在输出中提到 AGC，将 AGC 修改为开发者中心。

## 先选文件

| 用户要做 | 打开 |
|----------|------|
| 登录、登出、鉴权模式 | [commands/auth.md](commands/auth.md) |
| 创建应用或元服务、查 App ID | [scene/appCreate.md](scene/appCreate.md) |
| 改应用信息、内容分级、软件包上报 | [scene/appInfo.md](scene/appInfo.md) |
| 调试证书、发布证书、真机安装 | [scene/signature.md](scene/signature.md) |
| 正式上架 | [scene/launch.md](scene/launch.md) |
| 邀请测试或公开测试 | [scene/inviteTest.md](scene/inviteTest.md) |
| 申请权限 / ACL / 开放能力 | [scene/openCapability.md](scene/openCapability.md) |
| 命令参数、枚举、JSON 示例 | `commands/` 里对应分组 |
| 通用 HTTP / 命令行错误 | [commands/errorcode.md](commands/errorcode.md) |
| 构建、安装、材料这类特殊问题 | [scene/troubleshooting.md](scene/troubleshooting.md) |

能力分组：`auth` 登录；`publish` 应用、版本、提交；`project` 项目列表；`upload` 上传 APP（不要上传 HAP）；`provision` 证书、设备、Profile、ACL、本地 CSR；`open` 开放能力（参数见 [commands/open.md](commands/open.md)）；`test` 邀请/公开测试。

做任何事之前：确认 CLI ≥ 1.1.16，`auth status` 可用，再按上表进入场景。签名、构建、hdc 还要先过下面的 DevEco 门禁。

## 1. 输出契约

| 事实 | 你必须怎么做 |
|------|--------------|
| **v1.1.12 起失败返回非零退出码**，业务 JSON 仍写 stdout | 用退出码判断失败，并检查返回字段是否满足任务目标 |
| 旧版（≤1.1.12）业务失败可能返回 0 | 旧版必须额外检查 `.ret.code` / `.rtnCode` |
| 业务结果（JSON）→ stdout；进度与错误 → stderr | bash：`connect-api-cli ... 2>/dev/null \| jq`。**PowerShell 禁止** `2>/dev/null`、`2>/tmp/...`、管道 `jq`。直接读 stdout，抽字段用 `node -e` |
| API 类命令返回 `.ret.code` | `.ret.code == 0` 才算成功。没有 `.certInfo` / `.provisionInfo` 时禁止读 `.id`、下载地址 |
| **无 jq 抽字段** | stdout 落文件再 `fs.readFileSync`。禁止把多行 JSON 塞进 `node -e` 的 argv。失败只打印 `code` / `msg` 和 stderr 首行，然后停 |
| **`test feedback-*` 返回 `.rtnCode`** | 不是 `.ret.code`。空 `feedbackInfos` 且 `rtnCode == 0` 表示该时段无数据，算成功 |
| 本地命令（`csr-generate`、`encrypt-pwd`、`release-list`、`release-save`）无 `.ret` | 以目标字段存在为准。禁止回显 `.pwd`。调试证书的 `.cer` / `.p7b` 写到返回的路径。发布证书写到工程 `.certs/reuse/<certId>/`。禁止把签名文件拷到工程根目录。`release-save` 之后用它返回的 `p12Path` |
| **`encrypt-pwd` 必须带 `--config-dir`** | 指向用户主目录 `.ohos/config`。没有 `material/` 时 CLI 自动生成，已有目录不覆盖 |
| `.ret.code == 0` 但列表为空 | 空 `appids` / `certList` 要停下来查原因 |
| `--body` JSON 文件 | 合法 UTF-8、无 BOM。Windows 勿用 `Set-Content -Encoding utf8` |

```powershell
# PowerShell：不要复制 bash 的 2>/dev/null。看 stdout 的 .ret.code 与 $LASTEXITCODE
connect-api-cli provision cert-list
```

## 1.1 时间戳

向用户展示日期时，必须按毫秒 Unix 时间戳换算为北京时间（IANA：`Asia/Shanghai`）。不要心算，不要当秒处理。

| 字段来源 | 单位 | 换算 |
|----------|------|------|
| `provision` / `cert-list` / `profile-list` 的 `expireTime`、`updateTime` | 毫秒，13 位 | `new Date(ms)`，时区 `Asia/Shanghai` |
| `test feedback-*` 的 `startTime` / `endTime` | 毫秒 | 同上 |
| 本地 token / OAuth 的 `expireTime` | 秒 | `Date.now() + sec * 1000`。与上面不是同一套 |

1. 用解释器换算。展示 `2029-08-18 14:30:33`；只写日期时写 `2029-08-18`。
2. 禁止用 `toISOString()` / `.slice(0,10)` 给用户看，那是 UTC。是否过期用 `expireTime > Date.now()`。
3. 禁止把毫秒当秒，禁止再微调几天，禁止 `expireTime/1000` 后再当毫秒。
4. 对照：`1881729033000` → **2029-08-18 14:30:33**；`1818559382000` → **2027-08-18 11:23:02**；`1818241320000` → **2027-08-14 19:02:00**。算出 2029-08-15、2027-08-16、2027-08-10 或 UTC 的 `…T06:30:33.000Z` 就是错了，重算。

```bash
node -e "const d=new Date(1881729033000); console.log(d.toLocaleString('sv-SE',{timeZone:'Asia/Shanghai'}))"
# → 2029-08-18 14:30:33
node -e "console.log(new Date(1881729033000).toLocaleDateString('en-CA',{timeZone:'Asia/Shanghai'}))"
# → 2029-08-18
```

## 安装并调用 CLI

在 HarmonyOS 工程目录中检查。bash、zsh 和 PowerShell 使用同样的命令。

```sh
node --version
connect-api-cli --version
```

先安装 Node.js LTS。全局安装的 CLI 可用 `connect-api-cli upgrade` 更新。CLI 缺失、低于 `1.1.16`，或尚未提供 `upgrade` 时：

```sh
npm install -g connect-api-cli@latest --registry=https://registry.npmjs.org/
connect-api-cli --version
```

安装后仍找不到命令，把 `npm prefix -g` 的可执行目录加入 `PATH`。macOS/Linux 是前缀下的 `bin`，Windows 就是前缀本身。

## 凭证

`connect-api-cli auth status`。判定、已移除的 `client_credentials` / `service_account`、换接口域名后重新登录，都见 [commands/auth.md](commands/auth.md)。`Token cached: yes`（含 `Expires in: unknown`）就继续，不要为此重新 login。OAuth 需要用户在浏览器点授权，非交互环境不要反复重试。

## DevEco 路径门禁

凡要用 HarmonyOS SDK、`hvigorw`、`ohpm`、`hdc`、`hap-sign-tool` 或 DevEco JBR 的步骤，先读当前工作目录 `.env` 的 `DEVECO_HOME`（也认已导出的同名环境变量）。只这一项。SDK、`hvigorw`、`ohpm`、`hdc` 都从它推，不要再写 `HARMONYOS_SDK_PATH`。

**内置安装路径和其下工具相对路径只写在本节两张表。** `commands/` 和 `scene/` 只写「按 SKILL.md DevEco 门禁」，不要再抄绝对路径或目录形态。

没有 `DEVECO_HOME` 时，只核对下表当前系统那一行。鸿蒙 PC 按状态表直接写入，不要弹框。Windows / macOS 存在且校验通过就弹框请用户确认。不要为了找 `hdc` / `hvigorw` 去搜 DevEco。不要把三行都试一遍。

| 系统 | 怎么判断 | 内置默认 `DEVECO_HOME`（只做存在性校验，不搜盘） |
|------|----------|--------------------------------------------------|
| Windows | `win32` | `C:\Program Files\Huawei\DevEco Studio` |
| macOS | `darwin` | `/Applications/DevEco-Studio.app`，其次 `$HOME/Applications/DevEco-Studio.app` |
| 鸿蒙 PC | 存在 `/bin/aa` 或 `/system/bin/aa`，或 `/etc/os-release` 含 `HarmonyOS` / `OpenHarmony`，或 `process.platform === 'openharmony'`。普通 Linux 不要走这一行 | `/data/service/hnp/hmos-clt.org/hmos-clt_*`。通配符只匹配这一层的直接子目录，不递归。正文不要写死某一个版本号。命中多个时按下面的版本比较取最高的那个 |

目录不存在，或第二张表里该列的 `hvigorw` / 签名工具校验失败，就当没有。不要换盘符、版本号或用户目录去猜。

| 状态 | 你必须怎么做 |
|------|--------------|
| `.env` 里已有 `DEVECO_HOME`，且按第二张表校验通过 | 用它；不要再问、不要改猜 |
| **没有、为空、或校验失败**，且是 **鸿蒙 PC**，通配符命中且校验通过 **1 个** | **直接写入** `.env` 的 `DEVECO_HOME`。不要弹框 |
| 同上，**鸿蒙 PC** 有 **多个**通过校验 | 取**版本最高**的那个，**直接写入**。不要弹框，不要列出给用户选 |
| 同上，**Windows / macOS** 有 **1 个**通过校验 | **弹框请用户确认**（使用该目录 / 不使用，我来填写）。确认后写入。不要先让用户手填 |
| 同上，**Windows / macOS** 有 **多个**通过校验 | **弹框列出这些路径让用户选**，另加「都不是，我来填写」 |
| 没有通过校验的默认，或 Windows / macOS 上用户不确认 | **弹框让用户输入**安装目录，校验通过后写入 |

鸿蒙 PC 的版本比较只在 `hmos-clt_*` 这一层实际命中且校验通过的目录里做。取目录名里 `hmos-clt_` 后面的数字段，按 `.` 或非数字切开，从左到右逐段按整数比，缺的段当 `0`。不要按字符串比。版本相同就取完整目录名按字节序更大的一个。

写入前必须通过校验。Windows / macOS 上用户拒绝默认目录之后，不要再把同一个路径写进去。

禁止：全盘或用户目录搜 `DevEco`、`hvigorw`、`hdc`、`hap-sign-tool`；用 `where` / `Get-Command` / `mdfind` / `find` 发现安装位置；把上表以外的路径当成内置默认；PATH 里碰巧有同名命令就裸跑；用 Harmony MCP（`harmony_build` / `harmony_launch_app` / `harmony_list_devices` 等）代替本门禁。

用户给出目录 `P` 后，只按当前系统那一列检查：

| 用途 | Windows（`P` 下直接有 `sdk` + `tools`） | macOS（`P` 为 `.app`） | 鸿蒙 PC（根下直接是 `sdk` / `hvigor` / `ohpm`，没有 `tools/`、没有 `Contents/`） |
|------|------------------------------------------|------------------------|----------------------------------------------------------------------------------------------------------|
| 写入 `.env` 的 `DEVECO_HOME` | `P` | `P` | `P` |
| SDK（推出来，不写进 `.env`） | `P\sdk` | `P\Contents\sdk` | `P/sdk` |
| 会话变量 `DEVECO_SDK_HOME` | 同上 SDK 路径 | 同上 SDK 路径 | 同上 SDK 路径 |
| `hvigorw` | `P\tools\hvigor\bin\hvigorw.bat` | `P\Contents\tools\hvigor\bin\hvigorw` | `P/hvigor/bin/hvigorw` |
| `ohpm` | `P\tools\ohpm\bin\ohpm.bat` | `P\Contents\tools\ohpm\bin\ohpm` | `P/ohpm/bin/ohpm` |
| `hdc` | `<SDK>\default\openharmony\toolchains\hdc.exe` | `<SDK>/default/openharmony/toolchains/hdc` | `<SDK>/default/openharmony/toolchains/hdc` |
| 签名工具 | `<SDK>\default\openharmony\toolchains\lib\hap-sign-tool.jar`（要 java） | `<SDK>/default/openharmony/toolchains/lib/hap-sign-tool.jar`（要 java） | `<SDK>/default/openharmony/toolchains/lib/hap-sign-tool`（无后缀，直接执行，不要 `java -jar`） |
| `csr-generate --java-path`（可选） | `P\jbr\bin\java.exe` | `P\Contents\jbr\Contents\Home\bin\java` | 不用 |

校验：当前系统那一列的 `hvigorw` 和签名工具都存在。鸿蒙 PC 失败就改用其余命中里版本次高且通过校验的。都失败，或 Windows / macOS 校验失败 → 再问用户。不要换到通配符以外的目录，不要编造版本号重试。

写入当前工程 CWD `.env`（无 BOM、不覆盖已有 `AGC_*` 键、不打印 `.env` 内容）。先把路径放进当前会话的 `DEVECO_HOME`，再跑：

```powershell
node -e @'
const fs=require("fs"); const file=".env";
const home=process.env.DEVECO_HOME;
if(!home) process.exit(1);
let t=fs.existsSync(file)?fs.readFileSync(file,"utf8"):"";
if(t.charCodeAt(0)===0xFEFF) t=t.slice(1);
const line="DEVECO_HOME="+JSON.stringify(home);
const re=/^DEVECO_HOME=.*$/m;
t=re.test(t)?t.replace(re,line):t.replace(/\s*$/,"")+(t.trim()?"\n":"")+line+"\n";
fs.writeFileSync(file, t);
'@
```

bash 用同一段 JS，把 `@' ... '@` 换成 `node -e '...'`。

之后 `csr-generate` 可不传 `--sdk-path`。构建必须用表里的 `hvigorw` 绝对路径。跑之前把 `DEVECO_SDK_HOME` 导出到当前会话，值等于「SDK」那一格。只导出，不写进 `.env`。没设这个变量会报 `00303217 Invalid value of 'DEVECO_SDK_HOME'`。

## 构建硬规则

| 用户想做 | 任务 | `-p` | 证书 | 产物 |
|----------|------|------|------|------|
| 运行到手机 / hdc | `assembleHap` | `buildMode=debug` | type 1 | `.hap` |
| 上架 / 邀请测试 / 公开测试 | `assembleApp` | `buildMode=release` | type 2 | `.app` |

- `-p` 必须写成 `buildMode`。`-p buildmode=release` 会被静默忽略。`assembleHap` 默认 debug。
- 只用上面表里的 `hvigorw` 绝对路径，不要搜 PATH，不要换别的封装。
- `buildMode=release` 加调试证书仍是调试签名包，不能上架。上架必须发布证书 + `assembleApp` + `.app`。
- `buildMode=debug` 切不了证书。hdc 能否安装只看 `products[].signingConfig`。装机前 `.p7b` 须 `"type":"debug"`。临时改过的，装完必须改回。禁止先装失败再回头改配置。
- 未验产物不准说成功。解包 `module.json`：release 须 `app.buildMode=="release"` 且 `app.debug==false`。`app.apiReleaseType=="Release"` 只是 SDK API 渠道。文件名里的 `default` 是 product 名。

## 全局规则

- `appId`、`projectId`、`certId`、`deviceId`、`provisionId`、下载地址都从上游命令提取，禁止编造。下载地址有有效期，取到立即 `curl -o`。
- `projectId`：创建前的规则在 [scene/appCreate.md](scene/appCreate.md)。已有应用用 `project list` 里 `appList` 含当前 `appId` 的那条，或 `.appInfo.projectId`。
- 设备 UDID：`$HDC shell bm get --udid`，`HDC` 来自本节 DevEco 表。
- 删除 `cert-delete` / `device-delete` / `profile-delete` 前，每次弹框确认名称 + id。「随便删一个」不算确认。必须 `--cert-ids`，不要传证书名。正在使用的证书删掉会导致已发布应用无法更新。`profile-list` 必须先有 `-a`。
- `upload file -r 1` 影响线上，未确认不要用。测试用 `-r 6`。
- 控制台入口只输出可点击文字，不要把 URL 原文贴出来，不要写入 token 或 Team ID。各入口的拼法只写在对应场景里。
- 不打印 `.env`、完整 access token、`~/.connect-api-cli-token.json`、P12 密码、登记里的 hex。展示配置只给键名：`sed 's/=.*/=***/' .env`。这些文件不入库。版本低于 1.1.1 的 `csr-generate` 会把明文密码打进日志，见到就提醒用户更换该 P12 密码。

## 作为 Node 库

```typescript
import { AuthService, PublishService, UploadService, ProvisionService, OpenService } from 'connect-api-cli';
```

签名和测试通过 `connect-api-cli` 调用。开放能力申请用 `OpenService.apply`。
