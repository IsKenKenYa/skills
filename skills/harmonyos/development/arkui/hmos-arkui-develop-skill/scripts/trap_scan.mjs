#!/usr/bin/env node
/**
 * Deterministic pre-build trap scan for ArkUI/ArkTS.
 *
 * Run before building; fix every finding, rerun until clean, then build.
 *
 * Checks:
 *   A @Trace outside @ObservedV2
 *   B struct name collides with built-in/reserved component
 *   C struct member collides with a CustomComponent attribute method
 *   D $r('app.type:name') colon typo
 *   E Preferences.getString/putString/... (Android-style API)
 *   F Stack().justifyContent(...)
 *   G @Entry build() with more than one root node
 *   H module.json5 with root-level backgroundModes
 *   I known invalid enum/type members
 *
 * usage: trap_scan.mjs [project dir] [...]   (default: current directory)
 * exit 1 when findings exist.
 */
import fs from 'node:fs';
import path from 'node:path';

const EXTRA = ["ColorPicker", "TextPicker", "DatePicker", "TimePicker", "TimerPicker", "TextClock", "TextTimer", "Text", "Divider", "Button", "Image", "Column", "Row", "Stack", "Flex", "List", "ListItem", "ListItemGroup", "Grid", "GridItem", "GridRow", "GridCol", "Toggle", "Slider", "Progress", "TextInput", "TextArea", "Checkbox", "CheckboxGroup", "Radio", "Select", "Menu", "MenuItem", "MenuItemGroup", "Panel", "Refresh", "Scroll", "Swiper", "Tabs", "TabContent", "Blank", "Span", "Search", "Marquee", "Gauge", "QRCode", "CalendarPicker", "Rating", "Counter", "ScrollBar", "Navigation", "NavDestination", "PatternLock", "Video", "XComponent", "Web", "Canvas", "Circle", "Ellipse", "Line", "Path", "Polygon", "Polyline", "Rect", "Shape", "SymbolGlyph", "SymbolSpan", "ImageSpan", "Hyperlink", "RichEditor", "LoadingProgress", "Stepper", "StepperItem", "SideBarContainer", "WaterFlow", "FlowItem", "DataPanel", "ImageAnimator", "UIExtensionComponent", "SecurityComponent", "SegmentedButton", "AlphabeticIndex", "Repeat", "Snapshot", "SubHeader", "TreeView", "RelativeContainer", "ConditionFlip", "GridRowRow"];
const ATTR = new Set(["accessibilityActionOptions", "accessibilityChecked", "accessibilityCustomActions", "accessibilityDefaultFocus", "accessibilityDescription", "accessibilityFocusDrawLevel", "accessibilityGroup", "accessibilityLevel", "accessibilityNextFocusId", "accessibilityRole", "accessibilityScrollTriggerable", "accessibilitySelected", "accessibilityStateDescription", "accessibilityText", "accessibilityTextHint", "accessibilityUseSamePage", "accessibilityVirtualNode", "align", "alignRules", "alignSelf", "allowDrop", "allowForceDark", "animation", "aspectRatio", "attributeModifier", "backdropBlur", "background", "backgroundBlurStyle", "backgroundBrightness", "backgroundColor", "backgroundEffect", "backgroundFilter", "backgroundImage", "backgroundImagePosition", "backgroundImageResizable", "backgroundImageSize", "bindContentCover", "bindContextMenu", "bindContextMenuByIsShow", "bindContextMenuByResponseType", "bindContextMenuWithResponse", "bindMenu", "bindPopup", "bindSheet", "bindTips", "blendMode", "blur", "border", "borderColor", "borderImage", "borderRadius", "borderStyle", "borderWidth", "brightness", "chainMode", "chainWeight", "clickEffect", "clip", "clipShape", "colorBlend", "compositingFilter", "constraintSize", "contrast", "customProperty", "defaultFocus", "direction", "displayPriority", "doubleSided", "dragPreview", "dragPreviewOptions", "draggable", "drawModifier", "enableClickSoundEffect", "enabled", "expandSafeArea", "flexBasis", "flexGrow", "flexShrink", "focusBox", "focusOnTouch", "focusScopeId", "focusScopePriority", "focusable", "foregroundBlurStyle", "foregroundColor", "foregroundEffect", "foregroundFilter", "freeze", "geometryTransition", "gesture", "gestureModifier", "grayscale", "gridOffset", "gridSpan", "groupDefaultFocus", "height", "hitTestBehavior", "hoverEffect", "hueRotate", "id", "ignoreLayoutSafeArea", "inspectorLabel", "invert", "key", "keyboardShortcut", "layoutGravity", "layoutWeight", "lightUpEffect", "linearGradient", "linearGradientBlur", "margin", "markAnchor", "mask", "maskShape", "materialFilter", "monopolizeEvents", "motionBlur", "motionPath", "mouseResponseRegion", "nextFocus", "obscured", "offset", "onAccessibilityActionIntercept", "onAccessibilityFocus", "onAccessibilityHover", "onAccessibilityHoverTransparent", "onAppear", "onAreaChange", "onAttach", "onAxisEvent", "onBlur", "onChildTouchTest", "onClick", "onDetach", "onDigitalCrown", "onDisAppear", "onDragEnd", "onDragEnter", "onDragLeave", "onDragMove", "onDragSpringLoading", "onDragStart", "onDrop", "onFocus", "onFocusAxisEvent", "onGestureCollectIntercept", "onGestureJudgeBegin", "onGestureRecognizerJudgeBegin", "onHover", "onHoverMove", "onKeyEvent", "onKeyEventDispatch", "onKeyPreIme", "onMouse", "onNeedSoftkeyboard", "onPreDrag", "onSizeChange", "onTouch", "onTouchIntercept", "onTouchTestDone", "onVisibleAreaApproximateChange", "onVisibleAreaChange", "opacity", "outline", "outlineColor", "outlineRadius", "outlineStyle", "outlineWidth", "overlay", "padding", "parallelGesture", "pixelRound", "pixelStretchEffect", "position", "priorityGesture", "radialGradient", "renderFit", "renderGroup", "responseRegion", "responseRegionList", "restoreId", "reuse", "reuseId", "rotate", "safeAreaPadding", "saturate", "scale", "sepia", "shadow", "sharedTransition", "shouldBuiltInRecognizerParallelWith", "shouldRecognizerParallelWith", "size", "smartGestureShortcut", "sphericalEffect", "stateStyles", "sweepGradient", "systemBarEffect", "systemMaterial", "tabIndex", "tabStop", "toolbar", "touchable", "transform", "transform3D", "transition", "translate", "useEffect", "useShadowBatching", "useSizeType", "visibility", "visualEffect", "width", "zIndex"]);
const BUILTIN = new Set(["AlphabetIndexer", "Badge", "Blank", "Button", "CalendarPicker", "Canvas", "Checkbox", "CheckboxGroup", "Circle", "Column", "ColumnSplit", "Common", "Component3D", "ContainerSpan", "ContentSlot", "Counter", "DataPanel", "DatePicker", "Divider", "Ellipse", "EmbeddedComponent", "Flex", "FlowItem", "FolderStack", "ForEach", "FormLink", "Gauge", "GestureGroup", "Grid", "GridCol", "GridContainer", "GridItem", "GridRow", "Hyperlink", "Image", "ImageAnimator", "ImageSpan", "IndicatorComponent", "LazyForEach", "LazyVGridLayout", "Line", "List", "ListItem", "ListItemGroup", "LoadingProgress", "LongPressGesture", "Marquee", "Menu", "MenuItem", "MenuItemGroup", "NavDestination", "NavRouter", "Navigation", "Navigator", "NodeContainer", "PageTransitionEnter", "PageTransitionExit", "PanGesture", "Panel", "Particle", "PasteButton", "Path", "PatternLock", "PinchGesture", "Polygon", "Polyline", "Progress", "QRCode", "Radio", "Rating", "Rect", "Refresh", "RelativeContainer", "Repeat", "RichEditor", "RichText", "RotationGesture", "Row", "RowSplit", "SaveButton", "Scroll", "ScrollBar", "Search", "Select", "Shape", "SideBarContainer", "Slider", "Span", "Stack", "Stepper", "StepperItem", "SwipeGesture", "Swiper", "SymbolGlyph", "SymbolSpan", "TabContent", "Tabs", "TapGesture", "Text", "TextArea", "TextClock", "TextInput", "TextPicker", "TextTimer", "TimePicker", "Toggle", "ToolBarItem", "UIPickerComponent", "Video", "WaterFlow", "Web", "WithTheme", "XComponent"]);
const RESERVED = new Set([...BUILTIN, ...EXTRA]);
RESERVED.delete('CustomContainer');

const BAD_MEMBERS = [
  'BarPosition.END',
  'SafeAreaType.System',
  'SafeAreaEdge.Top',
  'SafeAreaEdge.Bottom',
  'SafeAreaEdge.Left',
  'SafeAreaEdge.Right',
  'HorizontalAlign.Left',
  'HorizontalAlign.Right',
  'EdgeEffect.Default',
  'CanvasLineCap.',
  'SheetDragMode',
];
const PREF_NS = /from\s+['"](?:@kit\.ArkData|@ohos\.data\.preferences)['"]/;
const BAD_PREF = /\.(getString|putString|getInt|putInt|getBoolean|putBoolean|getFloat|putFloat|getLong|putLong|contains|edit|apply|commit)\s*\(/;
const PREF_VAR = /(\w+)\s*:\s*(?:preferences\.)?Preferences\b/g;
const PREF_ASSIGN = /(?:const|let)\s+(\w+)\s*=\s*await\s+preferences\.getPreferences/g;
const METHOD_LINE = /^\s{2}(?:async\s+)?(?:private |public |protected )?(?:static )?\w+\s*\(.*\)\s*(?::\s*[^={]+)?\{\s*$/;

function isComment(s) {
  return s.startsWith('//') || s.startsWith('/*') || s.startsWith('*');
}

function readLines(file) {
  try {
    const text = fs.readFileSync(file, 'utf8').replace(/\r\n?/g, '\n');
    const lines = text.split('\n');
    if (lines.length && lines[lines.length - 1] === '') lines.pop();
    return lines;
  } catch {
    return null;
  }
}

function countChar(s, ch) {
  let n = 0;
  for (const c of s) if (c === ch) n++;
  return n;
}

function stripStrings(s) {
  let out = '';
  let quote = null;
  let esc = false;
  for (const ch of s) {
    if (quote) {
      if (esc) { esc = false; continue; }
      if (ch === '\\') { esc = true; continue; }
      if (ch === quote) quote = null;
      continue;
    }
    if (ch === '"' || ch === "'" || ch === '`') { quote = ch; continue; }
    out += ch;
  }
  return out;
}

function escapeRe(s) {
  return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function scanFile(file) {
  const lines = readLines(file);
  if (lines === null) return [];
  const hits = [];
  const text = lines.join('\n');

  // A/B/C/D (base)
  let pending = false;
  let observed = false;
  let inStruct = false;
  let structDepth = 0;
  for (let idx = 0; idx < lines.length; idx++) {
    const line = lines[idx];
    const i = idx + 1;
    const s = line.trim();
    if (isComment(s)) continue;
    if (s.startsWith('@ObservedV2')) pending = true;
    if (/^(export\s+)?(default\s+)?(abstract\s+)?class\s/.test(s)) {
      observed = pending;
      pending = false;
    } else if (s && !s.startsWith('@') && !s.startsWith('/') && !s.startsWith('*')) {
      pending = false;
    }
    if (s.includes('@Trace') && !observed) {
      hits.push(['A @Trace 不在 @ObservedV2 类中', i, s.slice(0, 90)]);
    }
    let m = /^(export\s+)?struct\s+(\w+)/.exec(s);
    if (m && RESERVED.has(m[2])) {
      hits.push([`B struct 与内置组件/保留名重名: ${m[2]}`, i, s.slice(0, 90)]);
    }
    if (m) { inStruct = true; structDepth = 0; }
    if (inStruct) {
      structDepth += countChar(line, '{') - countChar(line, '}');
      if (structDepth >= 0 && structDepth <= 1) {
        const mm = /^\s{2}((?:@\w+\s+)+)?(?:(?:private|public|protected|static|readonly)\s+)*(\w+)\s*[:=(]/.exec(line);
        if (mm && !METHOD_LINE.test(line)) {
          const name = mm[2];
          if (ATTR.has(name)) {
            hits.push([`C 成员名与组件属性方法重名: ${name}`, i, line.trim().slice(0, 90)]);
          }
        }
      }
      if (structDepth <= 0) inStruct = false;
    }
    m = /\$r\(\s*(['"`])\s*(app|sys)\.[a-zA-Z]+\s*:/.exec(line);
    if (m) {
      hits.push(['D $r 资源名用了冒号（应为 app.type.name）', i, s.slice(0, 90)]);
    }
  }

  // E. Preferences API misuse (only on variables typed/assigned as Preferences)
  const prefNames = new Set();
  for (const m of text.matchAll(PREF_VAR)) prefNames.add(m[1]);
  for (const m of text.matchAll(PREF_ASSIGN)) prefNames.add(m[1]);
  if (prefNames.size || text.includes('preferences.getString(') || text.includes('preferences.putString(')) {
    for (let idx = 0; idx < lines.length; idx++) {
      const line = lines[idx];
      const i = idx + 1;
      const sline = line.trim();
      if (isComment(sline)) continue;
      const bm = BAD_PREF.exec(line);
      if (!bm) continue;
      if (new RegExp('\\bpreferences\\.' + bm[1] + '\\s*\\(').test(line)) {
        hits.push([`E Preferences 没有 Android 风格方法: ${bm[1]}`, i, sline.slice(0, 90)]);
        continue;
      }
      for (const name of prefNames) {
        if (new RegExp('\\b' + escapeRe(name) + '[!?]?\\.' + bm[1] + '\\s*\\(').test(line)) {
          hits.push([`E Preferences 没有 Android 风格方法: ${name}.${bm[1]}`, i, sline.slice(0, 90)]);
          break;
        }
      }
    }
  }

  // F. Stack().justifyContent
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (!line.includes('.justifyContent(')) continue;
    const s = line.trim();
    if (isComment(s)) continue;
    const indent = line.length - line.trimStart().length;
    for (let j = i - 1; j >= 0; j--) {
      const prev = lines[j];
      if (!prev.trim() || isComment(prev.trim())) continue;
      const mm = /^(\s*)([A-Z]\w*)\s*\(/.exec(prev);
      if (mm && mm[1].length <= indent) {
        if (mm[2] === 'Stack') {
          hits.push(['F Stack 不支持 justifyContent', i + 1, s.slice(0, 90)]);
        }
        break;
      }
    }
  }

  // G. @Entry with more than one root
  let i = 0;
  while (i < lines.length) {
    if (!/^\s*@Entry\b/.test(lines[i])) { i++; continue; }
    let j = i + 1;
    while (j < lines.length && !lines[j].includes('struct ')) j++;
    if (j >= lines.length) { i++; continue; }
    let k = j;
    while (k < lines.length && !lines[k].includes('build()')) k++;
    if (k >= lines.length) { i++; continue; }
    let depth = 0;
    let started = false;
    const roots = [];
    for (let n = k; n < lines.length; n++) {
      const line = lines[n];
      const clean = stripStrings(line);
      if (started && depth === 1) {
        const m = /^\s*([A-Z]\w*)\s*\(/.exec(line);
        if (m && !['If', 'ForEach', 'LazyForEach', 'Repeat'].includes(m[1])) roots.push([n + 1, m[1]]);
      }
      for (const ch of clean) {
        if (ch === '{') { depth++; started = true; }
        else if (ch === '}') depth--;
      }
      if (started && depth <= 0) break;
    }
    if (roots.length > 1) {
      hits.push([`G @Entry build() 根节点 ${roots.length} 个: [${roots.slice(0, 4).map(r => `'${r[1]}'`).join(', ')}]`, roots[0][0], lines[roots[0][0] - 1].trim().slice(0, 90)]);
    }
    i = k + 1;
  }

  // I. known invalid members
  for (let idx = 0; idx < lines.length; idx++) {
    const line = lines[idx];
    const i = idx + 1;
    const s = line.trim();
    if (isComment(s)) continue;
    for (const bad of BAD_MEMBERS) {
      if (line.includes(bad)) hits.push([`I 不存在的枚举/类型成员: ${bad}`, i, s.slice(0, 90)]);
    }
  }

  return hits;
}

function scanModuleJson5(file) {
  const lines = readLines(file);
  if (lines === null) return [];
  const hits = [];
  let depth = 0;
  for (let idx = 0; idx < lines.length; idx++) {
    const line = lines[idx];
    const i = idx + 1;
    if (line.includes('"backgroundModes"') && depth === 2) {
      hits.push(['H module.json5 根级 backgroundModes（应在 abilities[] 内）', i, line.trim().slice(0, 90)]);
    }
    let clean = stripStrings(line);
    clean = clean.replace(/\/\/.*$/, '');
    depth += countChar(clean, '{') + countChar(clean, '[') - countChar(clean, '}') - countChar(clean, ']');
  }
  return hits;
}

function walk(dir, want, out) {
  let entries;
  try {
    entries = fs.readdirSync(dir, { withFileTypes: true });
  } catch {
    return out;
  }
  for (const e of entries) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) {
      if (e.name === 'oh_modules' || e.name === 'build' || e.name === '.preview' || e.name === 'node_modules') continue;
      walk(p, want, out);
    } else if (e.isFile() && want(e.name)) {
      out.push(p);
    }
  }
  return out;
}

function main() {
  const roots = process.argv.slice(2);
  if (!roots.length) roots.push('.');
  let total = 0;
  for (const root of roots) {
    const ets = walk(root, (n) => n.endsWith('.ets'), []).sort();
    for (const f of ets) {
      const rel = path.relative(root, f).split(path.sep).join('/');
      for (const [kind, line, src] of scanFile(f)) {
        total++;
        console.log(`${rel}:${line}: ${kind}\n      ${src}`);
      }
    }
    const mods = walk(root, (n) => n === 'module.json5', []).sort();
    for (const f of mods) {
      const rel = path.relative(root, f).split(path.sep).join('/');
      for (const [kind, line, src] of scanModuleJson5(f)) {
        total++;
        console.log(`${rel}:${line}: ${kind}\n      ${src}`);
      }
    }
  }
  console.log(`-- ${roots.length} project(s), ${total} finding(s)`);
  process.exit(total ? 1 : 0);
}

main();
