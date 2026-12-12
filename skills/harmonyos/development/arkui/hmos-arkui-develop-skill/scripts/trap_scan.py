#!/usr/bin/env python3
"""Deterministic pre-build trap scan for ArkUI/ArkTS.

Run before building; fix every finding, rerun until clean, then build.


Checks:
  A @Trace outside @ObservedV2
  B struct name collides with built-in/reserved component
  C struct member collides with a CustomComponent attribute method
  D $r('app.type:name') colon typo
  E Preferences.getString/putString/... (Android-style API)
  F Stack().justifyContent(...)
  G @Entry build() with more than one root node
  H module.json5 with root-level backgroundModes
  I known invalid enum/type members

usage: trap_scan.py [project dir] [...]   (default: current directory)
exit 1 when findings exist.
"""
import glob
import os
import re
import sys

# Embedded lists (no external data files; keep the script self-contained).
EXTRA = """ColorPicker TextPicker DatePicker TimePicker TimerPicker TextClock TextTimer Text Divider Button Image Column Row Stack Flex
List ListItem ListItemGroup Grid GridItem GridRow GridCol Toggle Slider Progress TextInput TextArea Checkbox CheckboxGroup Radio Select
Menu MenuItem MenuItemGroup Panel Refresh Scroll Swiper Tabs TabContent Blank Span Search Marquee Gauge QRCode CalendarPicker Rating Counter
ScrollBar Navigation NavDestination PatternLock Video XComponent Web Canvas Circle Ellipse Line Path Polygon Polyline Rect Shape
SymbolGlyph SymbolSpan ImageSpan Hyperlink RichEditor LoadingProgress Stepper StepperItem SideBarContainer WaterFlow FlowItem
DataPanel ImageAnimator UIExtensionComponent SecurityComponent SegmentedButton AlphabeticIndex Repeat Snapshot SubHeader TreeView
RelativeContainer ConditionFlip GridRowRow""".split()
ATTR = set("""accessibilityActionOptions
accessibilityChecked
accessibilityCustomActions
accessibilityDefaultFocus
accessibilityDescription
accessibilityFocusDrawLevel
accessibilityGroup
accessibilityLevel
accessibilityNextFocusId
accessibilityRole
accessibilityScrollTriggerable
accessibilitySelected
accessibilityStateDescription
accessibilityText
accessibilityTextHint
accessibilityUseSamePage
accessibilityVirtualNode
align
alignRules
alignSelf
allowDrop
allowForceDark
animation
aspectRatio
attributeModifier
backdropBlur
background
backgroundBlurStyle
backgroundBrightness
backgroundColor
backgroundEffect
backgroundFilter
backgroundImage
backgroundImagePosition
backgroundImageResizable
backgroundImageSize
bindContentCover
bindContextMenu
bindContextMenuByIsShow
bindContextMenuByResponseType
bindContextMenuWithResponse
bindMenu
bindPopup
bindSheet
bindTips
blendMode
blur
border
borderColor
borderImage
borderRadius
borderStyle
borderWidth
brightness
chainMode
chainWeight
clickEffect
clip
clipShape
colorBlend
compositingFilter
constraintSize
contrast
customProperty
defaultFocus
direction
displayPriority
doubleSided
dragPreview
dragPreviewOptions
draggable
drawModifier
enableClickSoundEffect
enabled
expandSafeArea
flexBasis
flexGrow
flexShrink
focusBox
focusOnTouch
focusScopeId
focusScopePriority
focusable
foregroundBlurStyle
foregroundColor
foregroundEffect
foregroundFilter
freeze
geometryTransition
gesture
gestureModifier
grayscale
gridOffset
gridSpan
groupDefaultFocus
height
hitTestBehavior
hoverEffect
hueRotate
id
ignoreLayoutSafeArea
inspectorLabel
invert
key
keyboardShortcut
layoutGravity
layoutWeight
lightUpEffect
linearGradient
linearGradientBlur
margin
markAnchor
mask
maskShape
materialFilter
monopolizeEvents
motionBlur
motionPath
mouseResponseRegion
nextFocus
obscured
offset
onAccessibilityActionIntercept
onAccessibilityFocus
onAccessibilityHover
onAccessibilityHoverTransparent
onAppear
onAreaChange
onAttach
onAxisEvent
onBlur
onChildTouchTest
onClick
onDetach
onDigitalCrown
onDisAppear
onDragEnd
onDragEnter
onDragLeave
onDragMove
onDragSpringLoading
onDragStart
onDrop
onFocus
onFocusAxisEvent
onGestureCollectIntercept
onGestureJudgeBegin
onGestureRecognizerJudgeBegin
onHover
onHoverMove
onKeyEvent
onKeyEventDispatch
onKeyPreIme
onMouse
onNeedSoftkeyboard
onPreDrag
onSizeChange
onTouch
onTouchIntercept
onTouchTestDone
onVisibleAreaApproximateChange
onVisibleAreaChange
opacity
outline
outlineColor
outlineRadius
outlineStyle
outlineWidth
overlay
padding
parallelGesture
pixelRound
pixelStretchEffect
position
priorityGesture
radialGradient
renderFit
renderGroup
responseRegion
responseRegionList
restoreId
reuse
reuseId
rotate
safeAreaPadding
saturate
scale
sepia
shadow
sharedTransition
shouldBuiltInRecognizerParallelWith
shouldRecognizerParallelWith
size
smartGestureShortcut
sphericalEffect
stateStyles
sweepGradient
systemBarEffect
systemMaterial
tabIndex
tabStop
toolbar
touchable
transform
transform3D
transition
translate
useEffect
useShadowBatching
useSizeType
visibility
visualEffect
width
zIndex""".split())
BUILTIN = set("""AlphabetIndexer
Badge
Blank
Button
CalendarPicker
Canvas
Checkbox
CheckboxGroup
Circle
Column
ColumnSplit
Common
Component3D
ContainerSpan
ContentSlot
Counter
DataPanel
DatePicker
Divider
Ellipse
EmbeddedComponent
Flex
FlowItem
FolderStack
ForEach
FormLink
Gauge
GestureGroup
Grid
GridCol
GridContainer
GridItem
GridRow
Hyperlink
Image
ImageAnimator
ImageSpan
IndicatorComponent
LazyForEach
LazyVGridLayout
Line
List
ListItem
ListItemGroup
LoadingProgress
LongPressGesture
Marquee
Menu
MenuItem
MenuItemGroup
NavDestination
NavRouter
Navigation
Navigator
NodeContainer
PageTransitionEnter
PageTransitionExit
PanGesture
Panel
Particle
PasteButton
Path
PatternLock
PinchGesture
Polygon
Polyline
Progress
QRCode
Radio
Rating
Rect
Refresh
RelativeContainer
Repeat
RichEditor
RichText
RotationGesture
Row
RowSplit
SaveButton
Scroll
ScrollBar
Search
Select
Shape
SideBarContainer
Slider
Span
Stack
Stepper
StepperItem
SwipeGesture
Swiper
SymbolGlyph
SymbolSpan
TabContent
Tabs
TapGesture
Text
TextArea
TextClock
TextInput
TextPicker
TextTimer
TimePicker
Toggle
ToolBarItem
UIPickerComponent
Video
WaterFlow
Web
WithTheme
XComponent""".split())
RESERVED = (BUILTIN | set(EXTRA)) - {"CustomContainer"}

BAD_MEMBERS = [
    "BarPosition.END",
    "SafeAreaType.System",
    "SafeAreaEdge.Top",
    "SafeAreaEdge.Bottom",
    "SafeAreaEdge.Left",
    "SafeAreaEdge.Right",
    "HorizontalAlign.Left",
    "HorizontalAlign.Right",
    "EdgeEffect.Default",
    "CanvasLineCap.",
    "SheetDragMode",
]
PREF_NS = re.compile(r"from\s+['\"](?:@kit\.ArkData|@ohos\.data\.preferences)['\"]")
BAD_PREF = re.compile(r"\.(getString|putString|getInt|putInt|getBoolean|putBoolean|getFloat|putFloat|getLong|putLong|contains|edit|apply|commit)\s*\(")
PREF_VAR = re.compile(r"(\w+)\s*:\s*(?:preferences\.)?Preferences\b")
PREF_ASSIGN = re.compile(r"(?:const|let)\s+(\w+)\s*=\s*await\s+preferences\.getPreferences")


def is_comment(s):
    return s.startswith(("//", "/*", "*"))


def scan_file(path):
    hits = []
    try:
        lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
    except OSError:
        return hits
    text = "\n".join(lines)

    # A/B/C/D (base)
    pending = False
    observed = False
    in_struct = False
    struct_depth = 0
    for i, line in enumerate(lines, 1):
        s = line.strip()
        if is_comment(s):
            continue
        if s.startswith("@ObservedV2"):
            pending = True
        if re.match(r"(export\s+)?(default\s+)?(abstract\s+)?class\s", s):
            observed, pending = pending, False
        elif s and not s.startswith(("@", "/", "*")):
            pending = False
        if "@Trace" in s and not observed:
            hits.append(("A @Trace 不在 @ObservedV2 类中", i, s[:90]))
        m = re.match(r"(export\s+)?struct\s+(\w+)", s)
        if m and m.group(2) in RESERVED:
            hits.append((f"B struct 与内置组件/保留名重名: {m.group(2)}", i, s[:90]))
        if m:
            in_struct, struct_depth = True, 0
        if in_struct:
            struct_depth += line.count("{") - line.count("}")
            if 0 <= struct_depth <= 1:
                mm = re.match(r"\s{2}((?:@\w+\s+)+)?(?:(?:private|public|protected|static|readonly)\s+)*(\w+)\s*[:=(]", line)
                if mm and not re.match(r"\s{2}(?:async\s+)?(?:private |public |protected )?(?:static )?\w+\s*\(.*\)\s*(?::\s*[^={]+)?\{\s*$", line):
                    name = mm.group(2)
                    if name in ATTR:
                        hits.append((f"C 成员名与组件属性方法重名: {name}", i, line.strip()[:90]))
            if struct_depth <= 0:
                in_struct = False
        m = re.search(r"\$r\(\s*(['\"`])\s*(app|sys)\.[a-zA-Z]+\s*:", line)
        if m:
            hits.append(("D $r 资源名用了冒号（应为 app.type.name）", i, s[:90]))

    # E. Preferences API misuse (only on variables typed/assigned as Preferences)
    pref_names = set(PREF_VAR.findall(text)) | set(PREF_ASSIGN.findall(text))
    if pref_names or "preferences.getString(" in text or "preferences.putString(" in text:
        for i, line in enumerate(lines, 1):
            sline = line.strip()
            if is_comment(sline):
                continue
            m = BAD_PREF.search(line)
            if not m:
                continue
            if re.search(r"\bpreferences\." + m.group(1) + r"\s*\(", line):
                hits.append((f"E Preferences 没有 Android 风格方法: {m.group(1)}", i, sline[:90]))
                continue
            for name in pref_names:
                if re.search(r"\b" + re.escape(name) + r"[!?]?\." + m.group(1) + r"\s*\(", line):
                    hits.append((f"E Preferences 没有 Android 风格方法: {name}.{m.group(1)}", i, sline[:90]))
                    break

    # F. Stack().justifyContent
    for i, line in enumerate(lines):
        if ".justifyContent(" not in line:
            continue
        s = line.strip()
        if is_comment(s):
            continue
        indent = len(line) - len(line.lstrip())
        for j in range(i - 1, -1, -1):
            prev = lines[j]
            if not prev.strip() or is_comment(prev.strip()):
                continue
            mm = re.match(r"^(\s*)([A-Z]\w*)\s*\(", prev)
            if mm and len(mm.group(1)) <= indent:
                if mm.group(2) == "Stack":
                    hits.append(("F Stack 不支持 justifyContent", i + 1, s[:90]))
                break

    # G. @Entry with more than one root
    i = 0
    while i < len(lines):
        if not re.match(r"^\s*@Entry\b", lines[i]):
            i += 1
            continue
        j = i + 1
        while j < len(lines) and "struct " not in lines[j]:
            j += 1
        if j >= len(lines):
            i += 1
            continue
        k = j
        while k < len(lines) and "build()" not in lines[k]:
            k += 1
        if k >= len(lines):
            i += 1
            continue
        depth = 0
        started = False
        roots = []
        for n in range(k, len(lines)):
            line = lines[n]
            clean = re.sub(r"(['\"`])(?:\\.|(?!\1).)*\1", '""', line)
            if started and depth == 1:
                m = re.match(r"^\s*([A-Z]\w*)\s*\(", line)
                if m and m.group(1) not in ("If", "ForEach", "LazyForEach", "Repeat"):
                    roots.append((n + 1, m.group(1)))
            for ch in clean:
                if ch == "{":
                    depth += 1
                    started = True
                elif ch == "}":
                    depth -= 1
            if started and depth <= 0:
                break
        if len(roots) > 1:
            hits.append((f"G @Entry build() 根节点 {len(roots)} 个: {[r[1] for r in roots][:4]}", roots[0][0], lines[roots[0][0]-1].strip()[:90]))
        i = k + 1

    # I. known invalid members
    for i, line in enumerate(lines, 1):
        s = line.strip()
        if is_comment(s):
            continue
        for bad in BAD_MEMBERS:
            if bad in line:
                hits.append((f"I 不存在的枚举/类型成员: {bad}", i, s[:90]))

    return hits


def scan_module_json5(path):
    hits = []
    try:
        lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
    except OSError:
        return hits
    depth = 0
    for i, line in enumerate(lines, 1):
        if '"backgroundModes"' in line and depth == 2:
            hits.append(("H module.json5 根级 backgroundModes（应在 abilities[] 内）", i, line.strip()[:90]))
        clean = re.sub(r'"(?:\\.|[^"\\])*"', '""', line)
        clean = re.sub(r"//.*", "", clean)
        depth += clean.count("{") + clean.count("[") - clean.count("}") - clean.count("]")
    return hits


def main():
    roots = sys.argv[1:] or ["."]
    total = 0
    for root in roots:
        for f in sorted(glob.glob(os.path.join(root, "**", "*.ets"), recursive=True)):
            if "/oh_modules/" in f or "/build/" in f or "/.preview/" in f:
                continue
            for kind, line, src in scan_file(f):
                total += 1
                print(f"{os.path.relpath(f, root)}:{line}: {kind}\n      {src}")
        for f in sorted(glob.glob(os.path.join(root, "**", "module.json5"), recursive=True)):
            if "/oh_modules/" in f or "/build/" in f:
                continue
            for kind, line, src in scan_module_json5(f):
                total += 1
                print(f"{os.path.relpath(f, root)}:{line}: {kind}\n      {src}")
    print(f"-- {len(roots)} project(s), {total} finding(s)")
    sys.exit(1 if total else 0)


if __name__ == "__main__":
    main()
