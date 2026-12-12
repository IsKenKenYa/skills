# 创建应用

先过 [SKILL.md](../SKILL.md) 的登录门禁。参数与枚举见 [commands/publish.md](../commands/publish.md) 的 `app-id`、`app-create`、`project list`。

1. `publish app-id -p <包名>`。`.appids[0].value` 非空就用这个 `appId`，再 `publish app-info -a` 看 `.appInfo.releaseState`。
2. 空 `appids`：核对包名与工程 `bundleName`。确认无误再创建，或让用户去控制台建。禁止编造 `appId`。
3. 创建前先 `project list`。`.projectList` 为 **0 或 1 条**：不传 `--project-id`。服务端会先创建与应用同名的项目，再创建应用。不要弹框，不要把仅有的那一条 `projectId` 传进去。
4. **≥2 条**：默认用第一项。弹框确认项目名称，用户确认后才 `publish app-create --project-id <第一项的 projectId>`。未确认就停。禁止不经确认挑项目。
5. `--parent-type`：`13` 应用，`2` 游戏。`--installation-free`：`0` 应用（必须 `-p` 包名），`1` 元服务（不传包名）。
6. 成功：`.ret.code == 0` 且 `.appId` 非空。

已有应用要改分类、负责人、备案或软件包，走 [appInfo.md](appInfo.md)，不要在这里重走创建。
