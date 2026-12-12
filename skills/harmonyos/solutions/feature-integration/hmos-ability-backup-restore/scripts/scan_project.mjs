#!/usr/bin/env node
/**
 * scan_project.mjs — HarmonyOS 三方工程备份恢复适配信号扫描（确定性，零依赖）
 * 用法: node scan_project.mjs <工程根目录> [--pretty]
 * 输出: JSON（stdout）。信号字段与 references/decision-tree.md 对应。
 */
import fs from 'node:fs';
import path from 'node:path';

const root = process.argv[2] ? path.resolve(process.argv[2]) : process.cwd();
if (!fs.existsSync(root)) {
  console.error(`工程目录不存在: ${root}`); process.exit(1);
}
const pretty = process.argv.includes('--pretty');

// ---------- 工具 ----------
function walk(dir, out, pred, skipDirs) {
  let entries;
  try { entries = fs.readdirSync(dir, { withFileTypes: true }); } catch { return; }
  for (const e of entries) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) {
      if (skipDirs.includes(e.name)) continue;
      walk(p, out, pred, skipDirs);
    } else if (pred(p)) { out.push(p); }
  }
}
const SKIP = ['node_modules', '.hvigor', 'oh_modules', '.git', 'build', '.idea', '.cxx', 'libs'];
const read = f => { try { return fs.readFileSync(f, 'utf8'); } catch { return ''; } };
// 剥离注释后的代码视图（正则信号判定用，防注释误报）
const code = t => t.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/[^\n]*/g, '');

const srcFiles = [];
walk(root, srcFiles, p => /\.(ets|ts|json5|json)$/.test(p), SKIP);

const notes = [];

// ---------- 1. API 版本（build-profile.json5 + module.json5） ----------
function extractSdkVer(text, key) {
  const m = text.match(new RegExp(`"${key}"\\s*:\\s*"?([A-Za-z0-9.()_]+)"?`));
  return m ? m[1] : null;
}
let buildProfile = '', moduleJson5 = '', moduleJson5Path = '';
for (const f of srcFiles) {
  const base = path.basename(f);
  if (base === 'build-profile.json5') buildProfile ||= read(f);
  if (base === 'module.json5') { const t = read(f); if (!moduleJson5 || t.length > moduleJson5.length) { moduleJson5 = t; moduleJson5Path = f; } }
}
const apiVersion = {
  compatible: extractSdkVer(buildProfile, 'compatibleSdkVersion') || extractSdkVer(buildProfile, 'compileSdkVersion'),
  compile: extractSdkVer(buildProfile, 'compileSdkVersion'),
  target: extractSdkVer(buildProfile, 'targetSdkVersion') || extractSdkVer(moduleJson5, 'targetSdkVersion'),
  raw: (extractSdkVer(buildProfile, 'compatibleSdkVersion') || '')
};
// 归一化数字 API 级别：`6.0.0(20)` → 20；`20` → 20；解析失败 → null（决策树据此判 null 时需人工确认）
function apiNum(v) {
  if (!v) return null;
  const paren = /\((\d+)\)/.exec(v);
  if (paren) return parseInt(paren[1], 10);
  const pure = /^\s*(\d+)/.exec(v);
  if (pure) return parseInt(pure[1], 10);
  return null;
}
apiVersion.compatibleApiNum = apiNum(apiVersion.compatible);
apiVersion.compileApiNum = apiNum(apiVersion.compile);

// module.json5 结构（宽松 JSON5 提取，失败不致命）
function mj(key) {
  const m = moduleJson5.match(new RegExp(`"${key}"\\s*:\\s*"?([\\w-]+)"?`));
  return m ? m[1] : null;
}
const mainElement = mj('mainElement');
const launchType = mj('launchType');
const hasUIExtension = /"extensionAbilities"\s*:/.test(moduleJson5) &&
  /UIExtensionAbility|EmbeddedUIExtensionAbility/.test(moduleJson5);
const onlyExtension = hasUIExtension && !/"abilities"\s*:/.test(moduleJson5);

// ---------- 2. Ability 文件 ----------
const abilityFiles = srcFiles.filter(f => /\.ets$/.test(f) && /extends\s+UIAbility/.test(read(f)));
const abilities = abilityFiles.map(f => {
  const t = read(f);
  return {
    file: path.relative(root, f).replace(/\\/g, '/'),
    callsSetRestoreEnabled: /setRestoreEnabled\s*\(/.test(t),
    hasOnSaveState: /onSaveState\s*\(/.test(t) && !/onSaveStateAsync/.test(t.slice(t.indexOf('onSaveState'), t.indexOf('onSaveState') + 40)),
    hasOnSaveStateAsync: /onSaveStateAsync\s*\(/.test(t),
    hasOnCreate: /onCreate\s*\(/.test(t),
    hasOnWindowStageCreate: /onWindowStageCreate\s*\(/.test(t),
    usesWantParameters: /want\s*\??\.?\s*parameters|wantParam/.test(t),
    autoRedirectRisk: /(?:router\.(pushUrl|replaceUrl)|pathStack\.(pushPath|pushPathByName|replacePath)|loadContent)/.test(t),
  };
});

// ---------- 3. 路由框架识别 ----------
let usesNavigation = false, usesRouter = false, usesHMRouter = false;
const pageFiles = srcFiles.filter(f => /\.ets$/.test(f));
for (const f of pageFiles) {
  const t = code(read(f));
  if (/(?<!HM)NavPathStack|(?<!HM)NavDestination|(?<!HM)Navigation\s*\(/.test(t)) usesNavigation = true;
  if (/(?:from\s+)?['"]@ohos\.router['"]|router\.(?:pushUrl|replaceUrl|back)/.test(t)) usesRouter = true;
  if (/@hadss\/hmrouter|@HMRouter\b|HMPathStack|HMNavigation/.test(t)) usesHMRouter = true;
}
const frameworks = [usesHMRouter && 'hmrouter', usesNavigation && 'navigation', usesRouter && 'router'].filter(Boolean);
const routing = {
  type: frameworks.length === 1 ? frameworks[0] : (frameworks.length > 1 ? 'mixed' : 'unknown'),
  frameworks,
};

// Navigation 三件套检查
let navHasId = false, navHasRecoverable = false, navDestRecoverableCount = 0, navDestCount = 0;
const recoverablePlacementWarnings = [];
for (const f of pageFiles) {
  const raw = read(f);
  const t = code(raw);
  if (/(?<!HM)Navigation\s*\(/.test(t)) {
    navHasId ||= /\.id\s*\(\s*['"][^'"]+['"]\s*\)/.test(t);
    navHasRecoverable ||= /\.recoverable\s*\(\s*true\s*\)/.test(t);
  }
  const dests = t.match(/NavDestination\s*\(/g);
  if (dests) navDestCount += dests.length;
  // 检测 NavDestination 的 .recoverable(true)：必须在属性链上，不能在回调体内
  const rec = t.match(/NavDestination[\s\S]{0,800}?\.recoverable\s*\(\s*true\s*\)/g);
  if (rec) navDestRecoverableCount += rec.length;
  // 检测错位的 .recoverable(true)：在回调函数体内的
  // 判定规则：前一行不是属性链（不以 . 开头，不以 ) 或 } 结尾），或者前一行以 ; 结尾（分号断链），或者前一行以 { 结尾（回调 opener）
  const lines = raw.split('\n');
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].trim() !== '.recoverable(true)') continue;
    let prevIdx = i - 1;
    while (prevIdx >= 0 && lines[prevIdx].trim() === '') prevIdx--;
    if (prevIdx >= 0) {
      const prev = lines[prevIdx].trim();
      const isAttribute = prev.startsWith('.');
      const endsWithClose = prev.endsWith(')') || prev.endsWith('}');
      const endsWithSemicolon = prev.endsWith(';');
      const isCallbackOpener = prev.endsWith('{') || prev.endsWith('=>{') || prev.endsWith('=> {');
      if (isCallbackOpener || endsWithSemicolon || (!isAttribute && !endsWithClose)) {
        recoverablePlacementWarnings.push({
          file: path.relative(root, f).replace(/\\/g, '/'),
          line: i + 1,
          issue: endsWithSemicolon ? 'after_semicolon_breaks_chain' : 'inside_callback_body',
          prevLine: prev,
        });
      }
    }
  }
}
routing.navigation = { navHasId, navHasRecoverable, navDestCount, navDestRecoverableCount };
if (recoverablePlacementWarnings.length > 0) {
  notes.push('recoverablePlacementWarnings: .recoverable(true) 错位（在回调函数体内或分号断链后），编译会报错，必须移到属性链末尾');
}

// ---------- 4. 页面清单 ----------
const mainPagesFile = srcFiles.find(f => path.basename(f) === 'main_pages.json');
let routerPages = [];
try {
  if (mainPagesFile) routerPages = JSON.parse(read(mainPagesFile)).src || [];
} catch { /* ignore */ }
const hmPages = [], navPages = [];
const navPageFiles = []; // NavDestination 文件列表（供逐页分析用）
for (const f of pageFiles) {
  const t = read(f);
  const rel = path.relative(root, f).replace(/\\/g, '/');
  const hm = t.match(/@HMRouter\s*\(\s*\{[\s\S]*?pageUrl\s*:\s*['"]([^'"]+)['"]/);
  if (hm) hmPages.push({ pageUrl: hm[1], file: rel });
  if (/NavDestination\s*\(/.test(t)) { navPages.push({ file: rel }); navPageFiles.push(f); }
}

// ---------- 5. 存储现状 ----------
const storage = { appStorage: 0, persistentStorage: 0, localStorage: 0, preferences: 0, relationalStore: 0, fileIo: 0 };
for (const f of pageFiles) {
  const t = read(f);
  if (/AppStorage\.(set|get|link|setOrCreate)/.test(t)) storage.appStorage++;
  if (/PersistentStorage\./.test(t)) storage.persistentStorage++;
  if (/LocalStorage\./.test(t)) storage.localStorage++;
  if (/@ohos\.data\.preferences|getPreferences/.test(t)) storage.preferences++;
  if (/@ohos\.data\.relationalStore|relationalStore|RdbStore/.test(t)) storage.relationalStore++;
  if (/@ohos\.file\.fs|fs\.(open|write|read)Sync/.test(t)) storage.fileIo++;
}

// ---------- 6. 恢复破坏点（自动跳首页/初始化覆盖） ----------
const redirectSpots = [];
for (const f of pageFiles) {
  const t = read(f);
  const rel = path.relative(root, f).replace(/\\/g, '/');
  const lines = t.split('\n');
  lines.forEach((line, i) => {
    if (/router\.(pushUrl|replaceUrl)\s*\(|pathStack\.(pushPath|pushPathByName|replacePath|pop)\s*\(|setTabIndex|changeTab|currentIndex\s*=/.test(line)
      && !/\/\/\s*/.test(line.trim().slice(0, 2))) {
      redirectSpots.push({ file: rel, line: i + 1, code: line.trim().slice(0, 120) });
    }
  });
}

// ---------- 7. 不可序列化参数风险（启发式，精确判定交给模型读文件） ----------
const paramRiskFiles = [];
for (const f of pageFiles) {
  const t = read(f);
  if (/pushPathByName|pushDestination|pushUrl|HMPathStack.*push/.test(t)
    && /(new\s+Map\s*\(|new\s+Set\s*\(|=>\s*\{|function\s*\(|callback\s*:)/.test(t)) {
    paramRiskFiles.push(path.relative(root, f).replace(/\\/g, '/'));
  }
}

// ---------- 8. 逐页数据依赖分析（恢复可行性评估核心） ----------
// 对每个 NavDestination 页面分析：onReady/aboutToAppear 读什么 param、数据是否可序列化、是否有空值兜底
const pageAnalysis = [];
for (const f of navPageFiles) {
  const raw = read(f);
  const t = code(raw);
  const rel = path.relative(root, f).replace(/\\/g, '/');

  // 8a. onReady 中读取的 param 字段
  const onReadyMatch = t.match(/onReady\s*\(\s*(?:ctx|context|data)\s*[:\)]/);
  const readsParam = /(?:ctx|context|data)\??\.?\s*(?:pathInfo\??\.?)?(?:param|getParamByName|getParamByIndex)/.test(t);
  const paramFields = [];
  // 提取 param.xxx 或 params.get<XXX>('key') 模式
  const getFieldMatches = t.matchAll(/(?:param|params|p)\??\.?\s*(?:get<[^>]+>\s*\(\s*['"]([^'"]+)['"]|\.([a-zA-Z_]\w+))/g);
  for (const m of getFieldMatches) {
    const field = m[1] || m[2];
    if (field && !paramFields.includes(field)) paramFields.push(field);
  }

  // 8b. aboutToAppear 中读取的数据源
  const hasAboutToAppear = /aboutToAppear\s*\(/.test(t);
  const readsAppStorage = /AppStorage\.(get|setOrCreate|link)/.test(t);
  const readsLocalStorage = /LocalStorage\.getShared\(\)\??\.?\s*get/.test(t);
  const readsRouterCache = /RouterCache|routerCache/.test(t);

  // 8c. 参数中是否含不可序列化类型（启发式）
  const hasFunctionParam = /(?:get<Function|get<\w*Callback|get<JumpCbFunc|callback)/.test(t);
  const hasMapParam = /get<Map\s*<|get<\w*Map/.test(t);
  const hasClassInstanceParam = /get<MediaItem|get<PhotoAsset|get<PhotoBrowserController|get<BroadCast|get<MediaDataSource|get<EditorController/.test(t);
  const hasNonSerializableParam = hasFunctionParam || hasMapParam || hasClassInstanceParam;

  // 8d. 是否有异步数据加载
  const hasAsyncLoad = /(?:async\s+|await\s+|\.then\s*\(|Promise\s*<|setTimeout)/.test(t);

  // 8e. 是否有空值/兜底处理
  const hasEmptyParamCheck = /(?:!\s*(?:param|p|ctx)|param\s*===?\s*(?:null|undefined)|\.param\s*===?\s*undefined|param\s*\?\?|if\s*\(\s*!p\b)/.test(t);

  // 8f. 是否已有 .recoverable(true)
  const hasRecoverable = /\.recoverable\s*\(\s*true\s*\)/.test(t);

  // 8f2. PageMap Builder 属性传参模式风险检测
  // 如果页面没有 onReady 但有 aboutToAppear 读取组件属性（非 ctx.pathInfo.param），且 param 含不可序列化字段
  const hasOnReady = /(?:^|\s)\.onReady\s*\(/.test(t);
  const pagemapBuilderRisk = !hasOnReady && hasNonSerializableParam && hasRecoverable;

  // 8g. 页面文件名（用于识别页面类型）
  const fileName = path.basename(f, '.ets');

  // 8h. 恢复可行性评分
  let viability = 'unknown';
  let viabilityReason = '';
  if (!readsParam && !readsRouterCache) {
    // 不读 param 的页面：可能首页或自加载页面
    viability = 'high';
    viabilityReason = '不依赖 param，自行加载数据，恢复风险低';
  } else if (hasNonSerializableParam && !hasEmptyParamCheck) {
    viability = 'low';
    viabilityReason = '依赖不可序列化参数且无空值兜底，恢复后大概率白屏';
  } else if (hasNonSerializableParam && hasEmptyParamCheck) {
    viability = 'medium';
    viabilityReason = '依赖不可序列化参数但有空值检查，需补数据通道';
  } else if (readsParam && !hasNonSerializableParam && hasEmptyParamCheck) {
    viability = 'high';
    viabilityReason = '参数可序列化且有空值兜底';
  } else if (readsParam && !hasNonSerializableParam && !hasEmptyParamCheck) {
    viability = 'medium';
    viabilityReason = '参数可序列化但无空值兜底，需补 onReady 判空';
  } else {
    viability = 'medium';
    viabilityReason = '需模型读文件确认';
  }

  pageAnalysis.push({
    file: rel,
    pageName: fileName,
    viability,
    viabilityReason,
    hasRecoverable,
    readsParam,
    paramFields: paramFields.slice(0, 20),
    hasNonSerializableParam,
    nonSerializableTypes: {
      function: hasFunctionParam,
      map: hasMapParam,
      classInstance: hasClassInstanceParam,
    },
    hasAboutToAppear,
    hasAsyncLoad,
    hasEmptyParamCheck,
    readsAppStorage,
    readsLocalStorage,
    readsRouterCache,
    pagemapBuilderRisk,
  });
}

// 恢复可行性汇总
const viabilitySummary = {
  high: pageAnalysis.filter(p => p.viability === 'high').length,
  medium: pageAnalysis.filter(p => p.viability === 'medium').length,
  low: pageAnalysis.filter(p => p.viability === 'low').length,
  unknown: pageAnalysis.filter(p => p.viability === 'unknown').length,
  total: pageAnalysis.length,
  withRecoverable: pageAnalysis.filter(p => p.hasRecoverable).length,
  lowWithRecoverable: pageAnalysis.filter(p => p.viability === 'low' && p.hasRecoverable).length,
  lowWithoutFallback: pageAnalysis.filter(p => p.viability === 'low' && p.hasRecoverable && !p.hasEmptyParamCheck).length,
  pagemapBuilderRisk: pageAnalysis.filter(p => p.pagemapBuilderRisk).length,
};

// ---------- 9. 恢复时序风险检测（finishRestore 位置 / @StorageLink 守卫 / 双路径冲突） ----------

// 9a. finishRestore() 调用位置检测
// 正确位置：onPageShow 中；错误位置：loadContent 回调中
const finishRestorePlacements = [];
for (const f of srcFiles) {
  const raw = read(f);
  const t = code(raw);
  if (!/finishRestore\s*\(/.test(t)) continue;
  const rel = path.relative(root, f).replace(/\\/g, '/');
  const lines = raw.split('\n');
  for (let i = 0; i < lines.length; i++) {
    if (!/finishRestore\s*\(/.test(lines[i])) continue;
    // 回溯查找所属函数/回调上下文
    let ctx = '';
    for (let j = i; j >= Math.max(0, i - 30); j--) {
      ctx = lines[j] + '\n' + ctx;
      if (/loadContent\s*\(/.test(lines[j])) { ctx = 'loadContent'; break; }
      if (/onPageShow\s*\(/.test(lines[j])) { ctx = 'onPageShow'; break; }
      if (/aboutToAppear\s*\(/.test(lines[j])) { ctx = 'aboutToAppear'; break; }
      if (/onWindowStageCreate\s*\(/.test(lines[j])) { ctx = 'onWindowStageCreate'; break; }
    }
    const isLoadContentCallback = ctx === 'loadContent' ||
      /loadContent[\s\S]{0,200}finishRestore/.test(t.slice(Math.max(0, t.indexOf('finishRestore') - 300), t.indexOf('finishRestore') + 50));
    finishRestorePlacements.push({
      file: rel,
      line: i + 1,
      context: ctx || 'unknown',
      risk: isLoadContentCallback ? 'too_early' : (ctx === 'onPageShow' ? 'ok' : 'check_needed'),
      issue: isLoadContentCallback
        ? 'finishRestore 在 loadContent 回调中调用，早于 restoreNavigationStacks，守卫过早失效'
        : ctx === 'onPageShow' ? '正确：在 onPageShow 中调用' : '需确认调用时机是否在恢复流程完整结束后',
    });
  }
}
const finishRestoreRisk = finishRestorePlacements.filter(p => p.risk === 'too_early');

// 9b. @StorageLink 守卫变量在 @Builder 中使用检测
// 检测模式：@StorageLink('xxx') varName: boolean = false → @Builder 中 if (this.varName && ...)
// 这类守卫变量在恢复时默认 false → @Builder 短路 → 白屏
const storageLinkGuardRisks = [];
for (const f of pageFiles) {
  const raw = read(f);
  const t = code(raw);
  const rel = path.relative(root, f).replace(/\\/g, '/');

  // 提取所有 @StorageLink boolean 变量名
  const storageLinkVars = [];
  const slMatches = t.matchAll(/@StorageLink\s*\(\s*['"]([^'"]+)['"]\s*\)\s+(\w+)\s*:\s*boolean/g);
  for (const m of slMatches) {
    storageLinkVars.push({ storageKey: m[1], varName: m[2] });
  }
  if (storageLinkVars.length === 0) continue;

  // 检查是否在 @Builder 内用作 if 守卫
  const builderBlocks = t.matchAll(/@Builder\s*\n?\s*(\w+)\s*\(\s*\)\s*\{([\s\S]*?)\n\s*\}/g);
  for (const bm of builderBlocks) {
    const builderName = bm[1];
    const builderBody = bm[2];
    for (const v of storageLinkVars) {
      // 检测 if (this.varName 或 this.varName && 模式
      const guardPattern = new RegExp(`if\\s*\\(\\s*this\\.${v.varName}\\b`);
      if (guardPattern.test(builderBody)) {
        // 检查是否已有 isRestoring 兜底
        const hasRestoringFallback = new RegExp(`\\|\\|\\s*RestoreJudge\\.isRestoring`).test(builderBody);
        storageLinkGuardRisks.push({
          file: rel,
          builderName,
          storageKey: v.storageKey,
          varName: v.varName,
          hasRestoringFallback,
          issue: hasRestoringFallback
            ? '已有 isRestoring 兜底'
            : `@Builder ${builderName} 中 if (this.${v.varName} && ...) 守卫在恢复时默认 false → 白屏。需：onSaveState 存该状态 + onCreate 恢复到 AppStorage + 守卫加 || RestoreJudge.isRestoring()`,
        });
      }
    }
  }
}
const storageLinkGuardUnfixed = storageLinkGuardRisks.filter(r => !r.hasRestoringFallback);

// 9c. 双路径冲突检测：setRestoreEnabled (系统默认恢复) + 手动栈恢复
// 检测：Ability 有 setRestoreEnabled(true)，且页面有 restoreNavigationStacks / isRecoveryPreparing / 手动 pushPath 恢复
const hasSetRestoreEnabled = abilities.some(a => a.callsSetRestoreEnabled);
let hasManualStackRestore = false;
const manualRestoreFiles = [];
for (const f of pageFiles) {
  const t = code(read(f));
  const rel = path.relative(root, f).replace(/\\/g, '/');
  if (/restoreNavigationStacks|isRecoveryPreparing|preloadBuildersForRecovery/.test(t)) {
    hasManualStackRestore = true;
    manualRestoreFiles.push(rel);
  }
}
const dualRecoveryPath = hasSetRestoreEnabled && hasManualStackRestore;

// ---------- 输出 ----------
const result = {
  tool: 'harmonyos-backup-restore scan v2',
  projectRoot: root,
  scannedAt: new Date().toISOString(),
  model: 'stage',
  apiVersion,
  module: { moduleJson5Path: moduleJson5Path ? path.relative(root, moduleJson5Path).replace(/\\/g, '/') : null, mainElement, launchType, hasUIExtension, onlyExtension },
  abilities,
  routing,
  pages: { routerPages, navPages, hmPages },
  storage,
  redirectSpots: redirectSpots.slice(0, 40),
  paramRiskFiles,
  pageAnalysis,
  viabilitySummary,
  recoveryTimingRisks: {
    finishRestoreTooEarly: finishRestoreRisk.length > 0 ? finishRestoreRisk : undefined,
    finishRestorePlacements: finishRestorePlacements.length > 0 ? finishRestorePlacements : undefined,
    storageLinkGuardRisks: storageLinkGuardRisks.length > 0 ? storageLinkGuardRisks : undefined,
    storageLinkGuardUnfixedCount: storageLinkGuardUnfixed.length,
    dualRecoveryPath: dualRecoveryPath ? {
      hasSetRestoreEnabled,
      hasManualStackRestore,
      manualRestoreFiles,
      issue: 'setRestoreEnabled(系统默认恢复) + 手动 restoreNavigationStacks 双路径叠加，需用 isRecoveryPreparing 延迟 Navigation 渲染协调时序',
    } : undefined,
  },
  notes: [
    'paramRiskFiles 是启发式命中，精确的不可序列化参数判定需模型阅读文件',
    'redirectSpots 含正常业务导航，需模型结合上下文区分"自动跳首页"类恢复破坏点',
    'pageAnalysis.viability 是启发式评估，low 的页面加 .recoverable(true) 大概率白屏——必须先补数据通道和空值兜底',
    'viabilitySummary.lowWithRecoverable 表示已加 .recoverable(true) 但可行性低的页面数——这些是白屏风险点',
    '禁止对 viability=low 且无空值兜底的页面加 .recoverable(true)，除非先补全恢复数据通道',
    'pagemapBuilderRisk: 页面无 onReady 但 param 含不可序列化字段且已加 .recoverable(true)——PageMap Builder 属性传参模式恢复后白屏，需按 §pagemap-builder-recovery 修复',
    'recoveryTimingRisks.finishRestoreTooEarly: finishRestore 在 loadContent 回调中调用，早于手动栈恢复，守卫过早失效 → 必须移到 onPageShow。见 §finish-restore-timing',
    'recoveryTimingRisks.storageLinkGuardRisks: @StorageLink 守卫变量在 @Builder 中做 if 守卫，恢复时默认 false → 白屏。需 onSaveState 存状态 + onCreate 恢复到 AppStorage + 守卫加 || RestoreJudge.isRestoring()。见 §storage-link-guard',
    'recoveryTimingRisks.dualRecoveryPath: 系统默认恢复 + 应用手动恢复双路径叠加，需 isRecoveryPreparing 延迟渲染协调。见 §dual-recovery-path',
  ],
  recoverablePlacementWarnings: recoverablePlacementWarnings.length > 0 ? recoverablePlacementWarnings : undefined,
};
console.log(JSON.stringify(result, null, pretty ? 2 : 0));
