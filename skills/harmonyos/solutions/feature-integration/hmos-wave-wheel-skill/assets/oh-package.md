# 配置文件参考（步骤 4a / 4b 必读）

HAR 注入（步骤 3 纯复制）完成后，需修改**两处**工程配置才能让宿主模块引用 `wavewheel`。除此之外不改任何配置。

## 1. 根 `build-profile.json5` —— 注册模块（步骤 4a）

在工程根目录 `build-profile.json5` 的 `modules` 数组中追加一项（已存在则不重复添加）：

```json5
{
  // ... products、buildModeSet 等原有内容保持不变 ...
  "modules": [
    // ... 原有模块（entry 等）保持不变 ...
    {
      "name": "wavewheel",
      "srcPath": "./wavewheel",   // 按步骤 2.1 确认的存放位置填相对路径，如 "./features/wavewheel"
    }
  ]
}
```

要点：
- `name` 必须与 `wavewheel/src/main/module.json5` 中的模块名 `wavewheel` 一致，不得改名。
- `srcPath` 是**相对工程根目录**的路径，指向复制后的 HAR 模块目录。
- 漏注册：IDE 不识别模块、构建失败。

## 2. 宿主模块 `oh-package.json5` —— 添加依赖（步骤 4b）

在**实现页面所在模块**（通常是 `entry`）的 `oh-package.json5` 的 `dependencies` 中添加：

```json5
{
  // ... 原有字段保持不变 ...
  "dependencies": {
    // ... 原有依赖保持不变 ...
    "wavewheel": "../wavewheel"
  }
}
```

相对路径按两处实际位置计算：

| HAR 存放位置（2.1） | 宿主模块 | dependencies 写法 |
|---|---|---|
| 工程根 `./wavewheel`（推荐，与 entry 同级） | `entry` | `"../wavewheel"` |
| 宿主模块内部 `entry/wavewheel` | `entry` | `"./wavewheel"` |
| 其他自定义目录 | 任意 | 从宿主模块目录出发的相对路径，如 `"../../features/wavewheel"` |

要点：
- key 必须是包名 `wavewheel`（与 HAR 自身 `oh-package.json5` 的 `name` 一致），代码中 `import ... from 'wavewheel'` 依赖此名解析。
- 修改后执行 `ohpm install`（或提示用户在 DevEco Studio 中 Sync），否则 import 解析失败。

## 3. HAR 自身 `oh-package.json5` —— 禁止修改

`wavewheel/oh-package.json5` 随包原样复制，内容如下，**不做任何修改**：

```json5
{
  "name": "wavewheel",
  "version": "1.0.0",
  "description": "Please describe the basic information.",
  "main": "Index.ets",
  "author": "",
  "license": "Apache-2.0",
  "dependencies": {}
}
```

HAR 无第三方依赖（仅使用 `@kit.Penkit`、`@kit.ArkUI`、`@kit.AbilityKit`、`@kit.BasicServicesKit` 等系统 Kit），无需额外安装。

## 4. 其他说明

- `wavewheel/build-profile.json5`、`hvigorfile.ts`、`src/main/module.json5`（`type: "har"`，deviceTypes: default/tablet/2in1）均随包复制，禁止修改。
- 若宿主工程 `buildOption.strictMode.useNormalizedOHMUrl` 为 `true`，本地 HAR 依赖同样适用，无需特殊处理。
- 签名、SDK 版本等产品级配置（`app.products`）**不属于本 skill 改动范围**；仅当步骤 1 核验 `compatibleSdkVersion` < 19 时终止并建议用户自行升级。
