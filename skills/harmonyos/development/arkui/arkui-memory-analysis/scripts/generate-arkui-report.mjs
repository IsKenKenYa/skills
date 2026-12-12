#!/usr/bin/env node
/**
 * ArkUI 内存分析报告生成器
 *
 * 消费 dump 分析和/或源码分析的 schema 输出，
 * 生成 Markdown 格式的分析报告（含问题诊断、修改建议、严重度分级）。
 *
 * 用法:
 *   node generate-arkui-report.mjs --dump-schema <path> [--source-schema <path>] --output-dir <dir>
 *   node generate-arkui-report.mjs --source-schema <path> --output-dir <dir>
 *
 * 注意：本脚本输出目录参数为 --output-dir（与外部 arkui-dump-viewer CLI 的 --output 不同）。
 */

import { readFileSync, writeFileSync, mkdirSync, existsSync, cpSync, readdirSync, statSync, unlinkSync } from 'node:fs';
import { resolve, join, basename, dirname, extname, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

// ─── 严重度图标 ─────────────────────────────────────────────────

const SEVERITY_ICON = {
  high: '🔴',
  medium: '🟡',
  low: '🟢',
};

const SEVERITY_LABEL = {
  high: '高',
  medium: '中',
  low: '低',
};

// ─── 热点分布规则行（按 H 编号升序，固定稳定顺序）────────────────
// 与官方 ArkUI 内存优化清单 11 条对应的规则带官方原文描述，其余用 skill 规则名。
// 报告「热点分布」全量渲染，未命中计 0；兜底类型按名称排序追加在末尾。

const RULE_ROWS = [
  { h: 'H-01', types: ['invisible_page'] },
  { h: 'H-02', label: 'Tabs缓存数量不建议过大（建议cachedMaxCount<2）', types: ['tabs_cache_not_released'] },
  { h: 'H-03', label: '不推荐预加载不可见的Tab页面，合理使用preloadItem', types: ['tabs_preload_invisible'] },
  { h: 'H-04', label: '低端机建议关闭Tabs滑动默认动画（animationMode设置为NO_ANIMATION或者animationDuration为0）', types: ['tabs_animation_midpage'] },
  { h: 'H-05', label: '长列表建议使用lazyforeach/Repeat替代foreach加载列表数据', types: ['list_non_lazy'] },
  { h: 'H-06', label: '滚动预加载CachedCount不建议设置过大（建议<2）', types: ['list_cachedcount_too_large'] },
  { h: 'H-07', label: '不应该过多嵌套容器组件（建议嵌套层级<10）', types: ['layout_redundant_nesting'] },
  { h: 'H-08', label: '多层页面场景，页面数量保留需要设置限制（建议页面层级<5）', types: ['nav_stack_too_deep'] },
  { h: 'H-09', label: '退入后台时，滚动列表组件缓存池应该及时释放', types: ['detached_cache_excessive', 'cache_pool_not_released'] },
  { h: 'H-10', types: ['xcomponent_not_released'] },
  { h: 'H-11', label: '图片大小尽量和组件大小保持一致，图片过大场景，建议对图片降采样', types: ['large_images_excessive'] },
  { h: 'H-12', types: ['imperative_node_cached'] },
  { h: 'H-13', types: ['canvas_gradient'] },
  { h: 'H-14', types: ['image_animator_excessive'] },
  { h: 'H-15', types: ['video_resident'] },
  { h: 'H-16', label: '根据不同机型限制Web组件预创建数量（建议离线缓存数量<2）', types: ['arkweb_excessive'] },
  { h: 'H-17', types: ['builder_node_dispose_flow'] },
  { h: 'H-18', label: '退入后台时，滚动列表组件缓存池应该及时释放', types: ['cache_pool_opt_not_set'] },
  { h: 'H-19', label: 'WEB离线组件渲染完成后应设置为onInactive/onActive', types: ['web_not_set_inactive'] },
];

// type → 统一热点分类（H 编号 + 描述），与「热点分布」表口径一致；
// 详细问题诊断的分组标题与每条 finding 的「匹配热点」行均使用该口径。
const TYPE_RULE = {};
for (const r of RULE_ROWS) {
  for (const t of r.types) TYPE_RULE[t] = r;
}
function unifiedHotspot(type) {
  const r = TYPE_RULE[type];
  if (r) return { h: r.h, label: r.label || HOTSPOT_LABELS[type] || type };
  return { h: '—', label: HOTSPOT_LABELS[type] || type };
}

// ─── 热点类型中文映射 ───────────────────────────────────────────

const HOTSPOT_LABELS = {
  invisible_page: '不可见页面冗余加载',
  tabs_cache_not_released: 'Tabs 缓存数量过多',
  tabs_preload_invisible: '预加载不可见 Tab 页面',
  tabs_animation_midpage: '冗余加载 Tabs 中间页面',
  list_non_lazy: '长列表滚动不懒加载',
  list_cachedcount_too_large: '滚动预加载 CachedCount 不合理',
  layout_redundant_nesting: '布局写法冗余低效',
  nav_stack_too_deep: '页面栈过深',
  cache_pool_not_released: '缓存池/复用池未释放',
  xcomponent_not_released: 'XComponent 未释放',
  large_images_excessive: 'Image 不合理超大图',
  imperative_node_cached: '命令式节点缓存',
  canvas_gradient: 'Canvas 替代原生渐变',
  image_animator_excessive: 'ImageAnimator 帧集过量',
  video_resident: 'Video 组件常驻',
  detached_cache_excessive: '游离缓存过多',
  pixelmap_not_released: 'PixelMap 未释放',
  arkweb_excessive: 'ArkWeb 预渲染/预热过多',
  builder_node_dispose_flow: 'BuilderNode 销毁流程不完整',
  cache_pool_opt_not_set: '缓存池清空使能未设置',
};

// ─── 可视化工具查看建议 ─────────────────────────────────────────

const VIZ_TIPS = {
  invisible_page: '在 ArkUIDumpViewer 中打开「隐藏态」视图，自动展开通往每个 🟠 在树隐藏节点的路径，直观查看该不可见子树的层级和内存占用；点击节点在详情面板查看 `VisibleAndActive=0` 字段确认',
  tabs_cache_not_released: '在 ArkUIDumpViewer 中点击工具栏「游离根」开关，查看 Tabs 切换后是否有大量 TabContent 子树残留；切换数据源对比不同页签状态下的组件树节点数变化',
  tabs_preload_invisible: '在 ArkUIDumpViewer 中搜索 `TabContent`，查看当前可见页签之外的 TabContent 子树是否已构建；对比「游离根」面板中缓存根的数量',
  list_non_lazy: '在 ArkUIDumpViewer 中搜索 `List`，查看其子节点数是否远超屏幕可见行数；滚动后重新查看，离屏节点是否仍在树中',
  list_cachedcount_too_large: '在 ArkUIDumpViewer 中打开「游离根」开关，查看 LazyForEach缓存 / Repeat缓存 类型的游离根节点数，数值过大说明 cachedCount 过高',
  layout_redundant_nesting: '在 ArkUIDumpViewer 中点击树中深层节点，查看详情面板的 `Depth` 值；观察是否存在连续 Stack/Column/Row 同类型节点无意义包裹',
  canvas_gradient: '在 ArkUIDumpViewer 中搜索 `Canvas`，在布局视图（X 光）中查看其 `FrameRect` 像素尺寸；内存热力叠加会显示该节点的 DMA 占用',
  image_animator_excessive: '在 ArkUIDumpViewer 中搜索 `ImageAnimator`，展开其子节点查看 Image 数量和 `rawImageSize`；内存热力叠加显示该子树的总 DMA',
  video_resident: '在 ArkUIDumpViewer 中搜索 `Video`，在布局视图中确认其位置和尺寸；查看详情面板的 `FrameRect`',
  large_images_excessive: '在 ArkUIDumpViewer 中搜索 `Image`，内存热力叠加会按量级着色，红色高亮节点即大图；在详情面板查看 `rawImageSize` 确认像素尺寸',
  detached_cache_excessive: '在 ArkUIDumpViewer 中点击工具栏「游离根」开关，查看与 root 同层的顶层树数量和类型（LazyForEach缓存/Repeat缓存/Reusable缓存），各根的节点数',
};

function getVisualizationTip(hotspotType) {
  return VIZ_TIPS[hotspotType] || null;
}

// ─── 报告生成 ───────────────────────────────────────────────────

function generateReport(schemas, dumpDir = null, allDumpFiles = [], invalidDumpFiles = []) {
  const parts = [];

  // ─── 标题 ───
  parts.push('# ArkUI 内存热点分析报告');
  parts.push('');
  parts.push(`> 生成时间：${new Date().toISOString()}`);
  // 分析输入：零命中的 dump 分析不会生成合并 schema（main 的 allDumpFindings>0 分支），
  // 此时从 dumpDir/dumpFile 兜底列出 dump 输入，避免「仅 dump 且零命中」时输入行为空
  const inputLabels = schemas.map(s => s.analysis_type === 'dump' ? `Dump 文件 (${s.input_file || s.input_path})` : `源码 (${s.input_path})`);
  const hasDumpSchema = schemas.some(s => s.analysis_type === 'dump');
  if (!hasDumpSchema && (dumpDir || allDumpFiles.length > 0)) {
    inputLabels.unshift(`Dump 文件 (${dumpDir})`);
  }
  parts.push(`> 分析输入：${inputLabels.join(' + ') || '-'}`);
  parts.push('');

  // ─── 汇总统计 ───
  const allFindings = schemas.flatMap(s => s.findings || []);
  const totalHigh = allFindings.filter(f => f.severity === 'high').length;
  const totalMedium = allFindings.filter(f => f.severity === 'medium').length;
  const totalLow = allFindings.filter(f => f.severity === 'low').length;
  const filesWithFindings = new Set(allFindings.map(f => f.file).filter(Boolean));

  // 「以下场景未发现已知故障」章节条目（规格：逐来源一行，含结论）：
  // ① 零输入（目录无 .dump 文件且无 schema）→ 单行「无有效 dump/ets 输入，未检测出已知故障」
  // ② 内容无效（分析失败）→ 「dump <路径> 内容无效，未检测出已知故障」
  // ③ 有效输入零命中 → 「dump/源码 <路径>，未检测出已知故障」
  // filesWithFindings 传入时跳过有发现的来源（有命中场景）；传 null 时全部列出（零命中场景）
  function zeroHitEntries(filesWithFindingsSet) {
    const entries = [];
    const base = dumpDir ? resolve(dumpDir) : null;
    const relOf = (p) => {
      let rel = p;
      if (base) {
        const r = relative(base, p);
        if (!r.startsWith('..')) rel = r;
      }
      if (!rel || rel === '.') rel = basename(p);
      return rel;
    };
    if (allDumpFiles.length === 0 && invalidDumpFiles.length === 0 && schemas.length === 0) {
      entries.push('无有效 dump/ets 输入，未检测出已知故障');
      return entries;
    }
    const invalidSet = new Set(invalidDumpFiles);
    for (const df of allDumpFiles) {
      if (invalidSet.has(df)) continue;  // 内容无效文件单独列出
      if (filesWithFindingsSet && filesWithFindingsSet.has(df)) continue;
      entries.push(`dump ${relOf(df)}，未检测出已知故障`);
    }
    for (const df of invalidDumpFiles) {
      entries.push(`dump ${relOf(df)} 内容无效，未检测出已知故障`);
    }
    for (const s of schemas) {
      if (s.analysis_type === 'dump') {
        // --dump-schema 直传模式：从 schema 的 input_file 枚举单文件 dump
        // （目录型合并 schema 无法逐文件枚举，跳过）
        if (s.input_file && /\.(dump|json)$/.test(s.input_file) && !(filesWithFindingsSet && filesWithFindingsSet.has(s.input_file))) {
          entries.push(`dump ${s.input_file}，未检测出已知故障`);
        }
        continue;
      }
      if (s.analysis_type !== 'source') continue;
      const srcBase = s.input_path ? resolve(s.input_path) : null;
      for (const sf of (s.stats?.scanned_files || [])) {
        if (filesWithFindingsSet && filesWithFindingsSet.has(sf)) continue;
        let rel = sf;
        if (srcBase) {
          const r = relative(srcBase, sf);
          if (!r.startsWith('..')) rel = r;
        }
        if (!rel || rel === '.') rel = basename(sf);
        entries.push(`源码 ${rel}，未检测出已知故障`);
      }
    }
    return entries;
  }

  // 零命中早返回（SKILL.md 报告格式·零命中时）：标题信息 + 「以下场景未发现已知故障」
  // 章节（zeroHitEntries 三形态条目）+ 一行监控建议，不渲染其他章节
  if (allFindings.length === 0) {
    parts.push('## 以下场景未发现已知故障');
    parts.push('');
    const entries = zeroHitEntries(null);
    // 条目无法逐文件枚举时（如目录型合并 schema、源码 schema 的 scanned_files 为空），
    // 兜底一条总括结论，保证章节始终含「未检测出已知故障」结论行
    if (entries.length === 0) entries.push('有效输入均未检测出已知故障');
    const MAX_LIST = 10;
    for (let i = 0; i < Math.min(entries.length, MAX_LIST); i++) parts.push(`- ${entries[i]}`);
    if (entries.length > MAX_LIST) parts.push(`- ……其余 ${entries.length - MAX_LIST} 个来源未逐条列出`);
    parts.push('');
    parts.push('> 建议：定期使用 ArkUI Inspector dump 和源码扫描进行持续监控。');
    return parts.join('\n');
  }

  parts.push('## 一、分析汇总');
  parts.push('');
  parts.push('| 维度 | 数值 |');
  parts.push('|------|------|');
  for (const s of schemas) {
    if (s.analysis_type === 'dump') {
      parts.push(`| 分析类型 | Dump 文件分析 |`);
      parts.push(`| 节点总数 | ${s.stats?.node_count || '-'} |`);
      parts.push(`| 最大深度 | ${s.stats?.max_depth || '-'} |`);
      parts.push(`| 组件类型数 | ${s.stats?.tag_types || '-'} |`);
    } else {
      parts.push(`| 分析类型 | 源码静态分析 |`);
      parts.push(`| 扫描文件数 | ${s.stats?.files_scanned || '-'} |`);
    }
  }
  parts.push(`| 发现问题总数 | ${allFindings.length} |`);
  parts.push(`| 🔴 高严重度 | ${totalHigh} |`);
  parts.push(`| 🟡 中严重度 | ${totalMedium} |`);
  parts.push(`| 🟢 低严重度 | ${totalLow} |`);
  parts.push('');

  // ─── ArkUIDumpViewer 可视化工具推荐 ───
  const hasDumpFindings = schemas.some(s => s.analysis_type === 'dump' && (s.findings || []).length > 0);
  if (hasDumpFindings) {
    parts.push('## 二、ArkUI 内存可视化工具（推荐）');
    parts.push('');
    parts.push('> 本报告的 dump 侧分析基于组件树结构做定性判断。要查看**完整的交互式内存可视化**，强烈推荐使用 **ArkUIDumpViewer** 工具。');
    parts.push('');
    parts.push('### 工具简介');
    parts.push('');
    parts.push('ArkUIDumpViewer 将 ArkUI inspector dump 解析为**自包含、可交互的离线 HTML**（SVG 组件树 + 布局视图），无需联网，双击即可打开。');
    parts.push('');
    parts.push('### 核心能力');
    parts.push('');
    parts.push('| 功能 | 说明 | 与本报告热点的关系 |');
    parts.push('|------|------|---------------------|');
    parts.push('| **树视图** | 圆形节点 + Reingold–Tilford 紧凑布局，按节点状态着色（🟢在树显示 / 🟠在树隐藏 / ⚪️游离） | 直观查看不可见页面（H-01）、Tabs 缓存（H-02）、游离缓存根 |');
    parts.push('| **内存热力叠加** | 每个节点显示自身 + 全部子孙的总内存（基础 native heap + 图形 DMA），按量级热度着色 | 定位 ImageAnimator 帧集（H-14）、大图 DMA（H-11）/ Canvas（H-13）的内存来源 |');
    parts.push('| **隐藏态默认视图** | 自动展开通往每个「在树隐藏」节点的路径、折叠纯显示分支 | 直接定位不可见页面（H-01）的隐藏子树位置和层级 |');
    parts.push('| **布局视图（X 光）** | 用每个节点的 `FrameRect` 真实坐标画矩形叠在设备框上 | 查看全屏 Canvas（H-13）的实际像素尺寸、Video 组件（H-15）位置 |');
    parts.push('| **游离根开关** | 一键显示与 root 同层的其它顶层树（LazyForEach 缓存/Repeat 缓存/Reusable 缓存） | 检查缓存池不释放（H-06/H-09）的游离缓存根数量和规模 |');
    parts.push('| **搜索过滤** | 按标签 / ID / 文本 / compid / 组件名过滤，命中高亮并缩放 | 快速定位 TabContent / Canvas / Video / ImageAnimator 等特定组件 |');
    parts.push('| **详情面板** | 从 root 到节点的可点击路径 + 关键字段 + **完整原始属性** | 查看节点的 `VisibleAndActive` / `cachedCount` / `rawImageSize` 等原始字段 |');
    parts.push('| **骨架 + 聚合** | 7000+ 节点的超大树自动精简为可读规模 | 面对真实应用（上千节点）不会卡死，关键容器仍可见 |');
    parts.push('');
    parts.push('### 快速使用（skill 附带的 npm 包 arkui-dump-viewer）');
    parts.push('');
    parts.push('> 工具已随 skill 安装（`scripts/install.sh` 自动从 `assets/` 安装 `arkui-dump-viewer-*.tgz` 到全局），无需进入工具源码仓，直接使用 `arkui-dump-viewer` 命令。');
    parts.push('');
    parts.push('```bash');
    parts.push('# 1. 验证工具可用（安装态检查）');
    parts.push('arkui-dump-viewer --help');
    parts.push('');
    parts.push('# 2. 可视化 dump（单个文件或目录均可；目录支持散装 .dump / 应用子目录 / 版本层布局）');
    parts.push('#    --schema 传入本报告的 arkui-memory-schema.json，命中热点节点会在 HTML 中高亮');
    parts.push('arkui-dump-viewer <dump文件或目录> --output <输出目录> \\');
    parts.push('  --schema arkui_memory_analysis/arkui-memory-schema.json');
    parts.push('');
    parts.push('# 3. 打开产物（自包含 HTML，浏览器双击即可，无需服务器）');
    parts.push('#    <输出目录>/index.html');
    parts.push('');
    parts.push('# 若提示未安装：在本 skill 目录下重跑安装脚本');
    parts.push('bash <skill目录>/scripts/install.sh');
    parts.push('```');
    parts.push('');
    parts.push('### 使用建议');
    parts.push('');
    parts.push('1. **先看本报告**了解有哪些热点问题及严重度排序');
    parts.push('2. **再用可视化工具**在 SVG 树上定位每个热点的具体位置，查看节点详情和内存数据');
    parts.push('3. **修复代码后**重新获取 dump，用可视化工具对比验证节点数和内存的变化');
    parts.push('');
    parts.push('> 💡 **提示**：可视化工具的「隐藏态」视图是排查不可见页面（H-01）和 Tabs 缓存（H-02）的最佳入口；「游离根」开关是排查缓存池（H-06/H-09）的最佳入口；「内存热力」叠加是排查 ImageAnimator（H-14）和 Canvas（H-13）DMA 内存的最佳入口。');
    parts.push('');
    parts.push('---');
    parts.push('');
  }

  // ─── 热点分布（全量规则视图：官方清单对应规则在前，未命中计 0）───
  {
    const SEV_ORDER = { low: 1, medium: 2, high: 3 };
    const typeStats = {};
    for (const f of allFindings) {
      if (!typeStats[f.hotspot_type]) typeStats[f.hotspot_type] = { count: 0, maxSeverity: null };
      typeStats[f.hotspot_type].count++;
      if (!typeStats[f.hotspot_type].maxSeverity || SEV_ORDER[f.severity] > SEV_ORDER[typeStats[f.hotspot_type].maxSeverity]) {
        typeStats[f.hotspot_type].maxSeverity = f.severity;
      }
    }
    parts.push(`## ${hasDumpFindings ? '三' : '二'}、热点分布`);
    parts.push('');
    parts.push('| 规则 | 热点 | 数量 | 最高严重度 |');
    parts.push('|------|------|------|------------|');
    const pushRow = (h, types, label) => {
      let count = 0;
      let maxSeverity = null;
      for (const t of types) {
        const st = typeStats[t];
        if (!st) continue;
        count += st.count;
        if (!maxSeverity || SEV_ORDER[st.maxSeverity] > SEV_ORDER[maxSeverity]) maxSeverity = st.maxSeverity;
      }
      parts.push(`| ${h} | ${label} | ${count} | ${maxSeverity ? `${SEVERITY_ICON[maxSeverity]} ${SEVERITY_LABEL[maxSeverity]}` : '—'} |`);
    };
    for (const r of RULE_ROWS) {
      pushRow(r.h, r.types, r.label || r.types.map(t => HOTSPOT_LABELS[t] || t).join(' / '));
    }
    // 兜底：命中了但未在上面规则行覆盖的类型（按名称排序追加在末尾，顺序稳定）
    const coveredTypes = new Set(RULE_ROWS.flatMap(r => r.types));
    for (const t of Object.keys(typeStats).sort()) {
      if (!coveredTypes.has(t)) pushRow('—', [t], HOTSPOT_LABELS[t] || t);
    }
    parts.push('');
  }

  // ─── 详细问题列表（按来源文件归类大节，同一来源内按热点类型分小章节）───
  parts.push(`## ${hasDumpFindings ? '四' : '三'}、详细问题诊断`);
  parts.push('');

  // 每条 finding 的来源标签（dump: 检测目录→文件相对路径；源码: 文件路径+行号）
  function sourceLabelOf(f, withLine = true) {
    const srcSchema = schemas.find(s => (s.findings || []).includes(f));
    if (srcSchema && srcSchema.analysis_type === 'dump') {
      const base = dumpDir ? resolve(dumpDir) : null;
      let rel = base && f.file ? relative(base, f.file) : null;
      if (!rel || rel.startsWith('..')) rel = f.file || '-';  // 不在检测目录下时退回原始路径
      return `dump ${rel}`;
    }
    return `源码 ${f.file || '-'}${withLine && f.line ? `（第 ${f.line} 行）` : ''}`;
  }
  const sevRank = { high: 0, medium: 1, low: 2 };

  // 按来源文件分组（保持首次出现顺序）
  const fileGroups = new Map(); // 来源文件标签 -> findings[]
  for (const f of allFindings) {
    const key = sourceLabelOf(f, false);
    if (!fileGroups.has(key)) fileGroups.set(key, []);
    fileGroups.get(key).push(f);
  }
  let fileIdx = 0;
  for (const [fileLabel, fileFindings] of fileGroups) {
    fileIdx++;
    const high = fileFindings.filter(f => f.severity === 'high').length;
    const medium = fileFindings.filter(f => f.severity === 'medium').length;
    const low = fileFindings.filter(f => f.severity === 'low').length;
    parts.push(`### 来源 ${fileIdx}：${fileLabel}（${fileFindings.length} 条：🔴 ${high} · 🟡 ${medium} · 🟢 ${low}）`);
    parts.push('');

    // 同一来源内按热点类型分章节：类型内最高严重度在前，同级按条数
    const typeGroups = new Map(); // hotspot_type -> findings[]
    for (const f of fileFindings) {
      if (!typeGroups.has(f.hotspot_type)) typeGroups.set(f.hotspot_type, []);
      typeGroups.get(f.hotspot_type).push(f);
    }
    const orderedTypes = [...typeGroups.entries()].sort((a, b) => {
      const sevA = Math.min(...a[1].map(f => sevRank[f.severity] ?? 3));
      const sevB = Math.min(...b[1].map(f => sevRank[f.severity] ?? 3));
      if (sevA !== sevB) return sevA - sevB;
      return b[1].length - a[1].length;
    });
    let tIdx = 0;
    for (const [type, typeFindings] of orderedTypes) {
      tIdx++;
      const maxSev = typeFindings.reduce((m, f) => ((sevRank[f.severity] ?? 3) < (sevRank[m] ?? 3) ? f.severity : m), 'low');
      const hs = unifiedHotspot(type);
      parts.push(`#### ${tIdx}. ${hs.h} ${hs.label} ${SEVERITY_ICON[maxSev] || ''}（${typeFindings.length} 条）`);
      parts.push('');
      // 条目按严重度排序后逐条渲染；多条时每条加「问题 N」分隔标签，避免混作一团
      typeFindings.sort((a, b) => (sevRank[a.severity] ?? 3) - (sevRank[b.severity] ?? 3));
      for (let fi = 0; fi < typeFindings.length; fi++) {
        const f = typeFindings[fi];
        if (typeFindings.length > 1) {
          parts.push(`**问题 ${fi + 1}**：`);
          parts.push('');
        }
        parts.push(`- **匹配热点**：${hs.h} ${hs.label}`);
        parts.push(`- **位置**：${f.location}`);
        parts.push(`- **问题来源**：${sourceLabelOf(f)}`);
        parts.push(`- **严重度**：${SEVERITY_ICON[f.severity] || ''} ${SEVERITY_LABEL[f.severity] || f.severity}`);
        parts.push(`- **问题描述**：${f.description}`);
        parts.push(`- **修复建议**：${f.suggestion}`);

        // dump 侧 finding 添加可视化查看建议
        const isDumpFinding = schemas.some(s => s.analysis_type === 'dump' && (s.findings || []).includes(f));
        if (isDumpFinding) {
          const vizTip = getVisualizationTip(f.hotspot_type);
          if (vizTip) {
            parts.push(`- **可视化查看**：${vizTip}`);
          }
        }

        if (f.evidence) {
          parts.push('- **证据**：');
          parts.push('```json');
          parts.push(JSON.stringify(f.evidence, null, 2));
          parts.push('```');
        }
        parts.push('');
      }
    }
  }

  // ─── 以下场景未发现已知故障（有命中场景：列出零热点来源 + 内容无效文件；全局零命中已在顶部早返回）───
  const chapterEntries = zeroHitEntries(filesWithFindings);
  // 动态章节号：该章节使后续章节（总体优化建议/Schema/闭环）顺延 +1
  const CN_NUM = ['一', '二', '三', '四', '五', '六', '七', '八', '九', '十'];
  const cn = i => CN_NUM[i - 1] || String(i);
  let secNum = hasDumpFindings ? 5 : 4;  // 「总体优化建议」编号
  if (chapterEntries.length > 0) {
    parts.push(`## ${cn(secNum)}、以下场景未发现已知故障`);
    parts.push('');
    // 超过 10 个来源时封顶罗列，避免大规模目录下清单冗长
    const MAX_LIST = 10;
    for (let i = 0; i < Math.min(chapterEntries.length, MAX_LIST); i++) parts.push(`- ${chapterEntries[i]}`);
    if (chapterEntries.length > MAX_LIST) parts.push(`- ……其余 ${chapterEntries.length - MAX_LIST} 个来源未逐条列出`);
    parts.push('');
    secNum += 1;
  }

  // ─── 优化建议汇总 ───
  parts.push(`## ${cn(secNum)}、总体优化建议`);
  parts.push('');
  {
    const suggestions = new Set();
    for (const f of allFindings) {
      suggestions.add(`- [${SEVERITY_ICON[f.severity]}] **${HOTSPOT_LABELS[f.hotspot_type] || f.hotspot_type}**：${f.suggestion}`);
    }
    parts.push('按优先级排序的优化建议：');
    parts.push('');
    const sorted = Array.from(suggestions).sort((a, b) => {
      if (a.includes('🔴') && !b.includes('🔴')) return -1;
      if (!a.includes('🔴') && b.includes('🔴')) return 1;
      if (a.includes('🟡') && !b.includes('🟡')) return -1;
      if (!a.includes('🟡') && b.includes('🟡')) return 1;
      return 0;
    });
    for (const s of sorted) {
      parts.push(s);
    }
  }
  parts.push('');

  // ─── 标准化 Schema 输出指引 ───
  parts.push(`## ${cn(secNum + 1)}、标准化 Schema`);
  parts.push('');
  parts.push('> 以下 schema 可被 skill ④（用例构造指南）或 P2 可视化工具（ArkUIDumpViewer build.ts）消费。');
  parts.push('');
  parts.push('```json');
  parts.push(JSON.stringify({
    schema_version: '1.0',
    findings: allFindings.map(f => ({
      hotspot_type: f.hotspot_type,
      severity: f.severity,
      location: f.location,
      description: f.description,
      suggestion: f.suggestion,
    })),
  }, null, 2));
  parts.push('```');
  parts.push('');

  // ─── 闭环指引 ───
  parts.push(`## ${cn(secNum + 2)}、测试用例构造闭环与可视化验证`);
  parts.push('');
  parts.push('### 静态分析 → 修复 → 可视化验证 闭环');
  parts.push('');
  parts.push('```');
  parts.push('① 本 Skill 分析（源码 + dump）→ 产出定性报告 + schema');
  parts.push('② 根据「总体优化建议」修复代码');
  parts.push('③ 使用 ArkUI Inspector 获取修复前/后 dump 文件');
  parts.push('④ 对修复前/后的 dump 直接运行 skill 附带的 CLI（文件或目录均可）:');
  parts.push('   arkui-dump-viewer <dump文件或目录> --output <输出目录>');
  parts.push('⑤ 打开 输出目录/index.html 交互式 HTML，验证：');
  parts.push('   - 「隐藏态」视图：不可见节点是否已消除');
  parts.push('   - 「游离根」面板：缓存根数量是否减少');
  parts.push('   - 「内存热力」：热点子树内存是否回落');
  parts.push('   - 搜索特定组件（Canvas/Video/ImageAnimator）确认已移除或优化');
  parts.push('⑥ 对比修复前/后的组件树节点数和总内存，量化优化效果');
  parts.push('```');
  parts.push('');
  parts.push('> 💡 **完整闭环**：本 Skill 做定性分析（"有什么问题"）→ ArkUIDumpViewer 做定量可视化（"问题占多少内存、在树的哪个位置"）→ memory-anti-regression Skill 做运行时归因（"为什么劣化、劣化了多少"）。三者配合使用效果最佳。');
  parts.push('');

  return parts.join('\n');
}

// ─── CLI ────────────────────────────────────────────────────────

function main() {
  const args = process.argv.slice(2);

  let dumpSchemaPath = null;
  let sourceSchemaPath = null;
  let outputDir = null;
  let dumpFile = null;       // dump 文件或目录路径（用于生成 HTML 可视化）
  let dumpDir = null;        // dump 目录路径（自动遍历所有 .dump 文件生成 schema）
  let allDumpFiles = [];     // dump-dir 遍历到的全部 dump 文件（供「以下场景未发现已知故障」章节区分零热点来源）
  let invalidDumpFiles = []; // 分析失败（内容无效）的 dump 文件（章节中逐文件提示「内容无效，未检测出已知故障」）
  let sourceDir = null;      // 源码目录路径（用于构造指南的导航提取）
  let skipHtml = false;     // 跳过 HTML 可视化生成

  for (let i = 0; i < args.length; i++) {
    if (args[i] === '--dump-schema' && args[i + 1]) {
      dumpSchemaPath = args[++i];
    } else if (args[i] === '--source-schema' && args[i + 1]) {
      sourceSchemaPath = args[++i];
    } else if (args[i] === '--output-dir' && args[i + 1]) {
      outputDir = args[++i];
    } else if (args[i] === '--dump-file' && args[i + 1]) {
      dumpFile = args[++i];
    } else if (args[i] === '--dump-dir' && args[i + 1]) {
      dumpDir = args[i + 1];
      dumpFile = args[i + 1];  // dump-dir 同时作为 CLI 输入
      i++;
    } else if (args[i] === '--source-dir' && args[i + 1]) {
      sourceDir = args[++i];
    } else if (args[i] === '--skip-html') {
      skipHtml = true;
    }
  }

  if (!outputDir) {
    outputDir = 'arkui_memory_analysis';
  }

  // 创建输出目录
  outputDir = resolve(outputDir);
  mkdirSync(outputDir, { recursive: true });
  console.log(`输出目录: ${outputDir}`);

  // 如果指定了 --dump-dir，自动遍历目录下所有 .dump 文件生成 dump schema
  if (dumpDir) {
    const scriptDir = dirname(fileURLToPath(import.meta.url));
    const dumpAnalyzerPath = resolve(scriptDir, 'analyze-arkui-dump.mjs');
    const absDumpDir = resolve(dumpDir);

    // 递归查找所有 .dump 文件
    const dumpFiles = [];
    (function findDumps(dir) {
      const entries = readdirSync(dir, { withFileTypes: true });
      for (const ent of entries) {
        const full = join(dir, ent.name);
        if (ent.isDirectory()) {
          if (ent.name === 'node_modules' || ent.name === '.git') continue;
          findDumps(full);
        } else if (ent.isFile() && (ent.name.endsWith('.dump') || ent.name.endsWith('.json'))) {
          // 只取每个用例的 step_1 作为代表（避免过多重复）
          if (ent.name.includes('case_step_1.') || ent.name.includes('case_step_1_') || (!ent.name.includes('case_step_') && !ent.name.includes('backhome'))) {
            dumpFiles.push(full);
          }
        }
      }
    })(absDumpDir);

    console.log(`遍历 dump 目录: ${absDumpDir}，找到 ${dumpFiles.length} 个 dump 文件`);
    if (dumpFiles.length === 0) {
      console.warn(`⚠ 无有效 dump/ets 输入：目录 ${absDumpDir} 下未找到任何 .dump 文件（支持 .dump/.json，子目录递归）`);
    }
    allDumpFiles = dumpFiles;

    // 逐个分析并合并
    const allDumpFindings = [];
    for (const dumpPath of dumpFiles) {
      try {
        const result = execSync(`node "${dumpAnalyzerPath}" "${dumpPath}"`, { encoding: 'utf8', stdio: ['pipe', 'pipe', 'pipe'] });
        const schema = JSON.parse(result);
        if (schema.findings && schema.findings.length > 0) {
          allDumpFindings.push(...schema.findings);
        }
      } catch (e) {
        console.warn(`  ⚠ 分析失败: ${basename(dumpPath)} - ${e.message.substring(0, 80)}`);
        invalidDumpFiles.push(dumpPath);
      }
    }

    if (allDumpFindings.length > 0) {
      const mergedSchema = {
        schema_version: '1.0',
        analysis_type: 'dump',
        input_file: absDumpDir,
        timestamp: new Date().toISOString(),
        stats: {
          node_count: 0,
          max_depth: 0,
          total_findings: allDumpFindings.length,
          by_severity: {
            high: allDumpFindings.filter(f => f.severity === 'high').length,
            medium: allDumpFindings.filter(f => f.severity === 'medium').length,
            low: allDumpFindings.filter(f => f.severity === 'low').length,
          },
        },
        findings: allDumpFindings,
      };
      // 写入临时文件（生成最终 JSON 后删除）
      dumpSchemaPath = join(outputDir, '_dump_schema_merged.json');
      writeFileSync(dumpSchemaPath, JSON.stringify(mergedSchema, null, 2), 'utf8');
      console.log(`✅ Dump schema 自动生成: ${allDumpFindings.length} 条发现（来自 ${dumpFiles.length} 个 dump 文件）`);
    }
  }

  // 加载 schema
  const schemas = [];
  if (dumpSchemaPath) {
    schemas.push(JSON.parse(readFileSync(dumpSchemaPath, 'utf8')));
  }
  if (sourceSchemaPath) {
    schemas.push(JSON.parse(readFileSync(sourceSchemaPath, 'utf8')));
  }

  if (schemas.length === 0 && !dumpDir) {
    console.error('Error: 至少需要 --dump-schema / --source-schema / --dump-dir 之一');
    process.exit(1);
  }

  // 1. 生成 Markdown 报告
  const report = generateReport(schemas, dumpDir, allDumpFiles, invalidDumpFiles);
  const reportPath = join(outputDir, 'arkui-memory-report.md');
  writeFileSync(reportPath, report, 'utf8');
  console.log(`✅ Markdown 报告: ${reportPath}`);

  // 2. 生成标准化 JSON schema
  const allFindings = schemas.flatMap(s => s.findings || []);
  const schemaOutput = {
    schema_version: '1.0',
    timestamp: new Date().toISOString(),
    analysis_inputs: schemas.map(s => ({
      type: s.analysis_type,
      file: s.input_file || s.input_path,
      findings_count: (s.findings || []).length,
    })),
    total_findings: allFindings.length,
    by_severity: {
      high: allFindings.filter(f => f.severity === 'high').length,
      medium: allFindings.filter(f => f.severity === 'medium').length,
      low: allFindings.filter(f => f.severity === 'low').length,
    },
    findings: allFindings,
  };
  const schemaPath = join(outputDir, 'arkui-memory-schema.json');
  writeFileSync(schemaPath, JSON.stringify(schemaOutput, null, 2), 'utf8');
  console.log(`✅ 标准化 JSON: ${schemaPath}`);

  // 生成内存测试用例构造指南（US-2）
  // 逻辑：指南只能从【源码分析】生成（源码→指南→开发者测试获取dump→dump反馈工具=数据飞轮）
  // 不依赖 dump 分析生成（dump 在指南产出之后才存在）。无源码分析则不生成指南。
  let guideGenerated = false;
  if (sourceSchemaPath) {
    const guidePath = join(outputDir, 'arkui-test-guide.md');
    try {
      const scriptDir2 = dirname(fileURLToPath(import.meta.url));
      const sourceDirArg = sourceDir ? ` --source-dir "${resolve(sourceDir)}"` : '';
      execSync(`node "${join(scriptDir2, 'generate-test-guide.mjs')}" --schema "${sourceSchemaPath}" --output "${guidePath}"${sourceDirArg}`, { stdio: 'inherit' });
      guideGenerated = true;
    } catch (e) {
      console.warn(`⚠ 构造指南生成失败: ${e.message}`);
    }
  } else {
    console.log('ℹ 未提供源码分析（--source-schema），跳过用例构造指南生成（指南仅从源码分析生成）');
  }

  // 删除中间文件
  const mergedPath = join(outputDir, '_dump_schema_merged.json');
  try { if (existsSync(mergedPath)) unlinkSync(mergedPath); } catch {}

  // 3. 生成 HTML 可视化（调用 ArkUIDumpViewer）
  if (!skipHtml && dumpFile) {
    const htmlDir = join(outputDir, 'arkui_dump_viewer');
    mkdirSync(htmlDir, { recursive: true });

    // 查找 arkui-dump-viewer CLI 或本仓 build 脚本
    // schema 传给 CLI 用于在 HTML 中高亮热点节点
    const schemaArg = ` --schema "${schemaPath}"`;
    let buildCmd = null;
    try {
      // 尝试用全局安装的 arkui-dump-viewer
      execSync('arkui-dump-viewer --help', { stdio: 'pipe' });
      buildCmd = `arkui-dump-viewer "${dumpFile}" --output "${htmlDir}"${schemaArg}`;
    } catch {
      // 尝试找到 ArkUIDumpViewer 仓库
      const possiblePaths = [
        resolve(process.cwd(), 'src', 'build.ts'),
        resolve(dirname(process.argv[1]), '..', '..', '..', 'src', 'build.ts'),
      ];
      for (const p of possiblePaths) {
        if (existsSync(p)) {
          buildCmd = `npx tsx "${p}" --force --output "${htmlDir}" "${dumpFile}"`;
          break;
        }
      }
    }

    if (buildCmd) {
      console.log(`生成 HTML 可视化: ${buildCmd}`);
      try {
        execSync(buildCmd, { stdio: 'inherit', cwd: dirname(buildCmd.split(' ')[0]) || process.cwd() });
        // 查找生成的 HTML 文件并复制到 html_viewer/
        const htmlFiles = ['index.html'];
        for (const f of htmlFiles) {
          const src = join(htmlDir, f);
          if (!existsSync(src)) {
            // 可能在 dumps_result_*/ 子目录
            const results = execSync(`find "${htmlDir}" -name "index.html" -maxdepth 3`, { encoding: 'utf8' }).trim();
            if (results) {
              const srcPath = results.split('\n')[0];
              const srcDir = dirname(srcPath);
              cpSync(srcDir, htmlDir, { recursive: true, force: true });
            }
          }
        }
        console.log(`✅ HTML 可视化: ${join(htmlDir, 'index.html')}`);
      } catch (e) {
        console.warn(`⚠ HTML 可视化生成失败: ${e.message}`);
        console.warn(`  可手动运行: arkui-dump-viewer <dump文件或目录> --output <输出目录> --schema <schema.json>`);
      }
    } else {
      console.warn('⚠ 未找到 arkui-dump-viewer，跳过 HTML 可视化生成');
      console.warn('  安装方式: bash <skill目录>/scripts/install.sh（自动安装 assets/ 下的 arkui-dump-viewer-*.tgz）');
    }
  } else if (!skipHtml && !dumpFile) {
    console.log('ℹ 未提供 --dump-file，跳过 HTML 可视化生成');
  }

  console.log('');
  console.log('=== 产出完成 ===');
  console.log(`  ${outputDir}/`);
  console.log(`  ├── arkui-memory-report.md     # Markdown 报告`);
  console.log(`  ├── arkui-memory-schema.json   # 标准化 JSON 数据`);
  if (guideGenerated) console.log(`  ├── arkui-test-guide.md        # 内存测试用例构造指南（仅源码分析生成）`);
  if (!skipHtml && dumpFile) {
    console.log(`  └── arkui_dump_viewer/         # 工具解析 dump 生成的所有文件`);
    console.log(`      ├── index.html             # HTML 可视化`);
    console.log(`      ├── *.js                   # JSON 数据文件`);
    console.log(`      └── *.xlsx + images/       # 统计表 + 图表`);
  }

  // 零热点时在分析完成明确给出结论（零输入时先提示无有效输入，再输出结论）
  if (allFindings.length === 0) {
    console.log('');
    const hasAnalysisInputMain = schemas.length > 0 || allDumpFiles.length > 0;
    if (!hasAnalysisInputMain) console.warn('⚠ 无有效 dump/ets 输入：dump 目录下未找到 .dump 文件');
    console.log('✅ 未发现已知故障');
  }
}

main();
