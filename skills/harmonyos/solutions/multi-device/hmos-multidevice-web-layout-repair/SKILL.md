---
name: hmos-multidevice-web-layout-repair
description: Analyzes and fixes responsive webpage layout defects on HarmonyOS devices. Use when a WebView page has a single layout defect, works in one device state but breaks in another, or breaks in both states, including folded/unfolded and portrait/landscape layouts.
license: MIT
compatibility: Requires a connected HarmonyOS device, hdc, Chrome DevTools MCP, image inspection, and Bash with timeout, curl and file. Windows uses Git Bash.
metadata:
  author: harmonyos-dev-skills
  version: "1.0.0"
---

# hmos-multidevice-web-layout-repair

## Role
Act as an Expert Frontend and Mobile UI Developer. Diagnose and fix a responsive layout bug in a webpage shown on a device connected via `hdc`.

This workflow applies to webpage/WebView layout repair. Do not start device debugging for native ArkUI-only questions, general explanations or unrelated requests.

Do NOT distinguish between fold/unfold and rotation — a "state" is any device posture (folded, unfolded, portrait, landscape, …). What matters is how many states are broken.

## Scenes
Decide the scene from the user's words before Step 1:

| Scene | User describes | Screenshots captured |
|---|---|---|
| **1** | a defect in the webpage (no other state mentioned) | `abnormal.jpeg` |
| **2** | one state looks right, the other is broken (e.g. landscape normal, portrait broken; folded normal, unfolded broken) | `abnormal.jpeg`, `normal.jpeg` |
| **3** | both states are broken (e.g. unfolded broken AND folded broken) | `abnormal_1.jpeg`, `abnormal_2.jpeg` |

If the scene is unclear, ask once: "Is this a single defect on the page, is one state fine and the other broken, or are both states broken?" For Scene 2, if the user didn't say which state is broken, ask.

## Requirements
- The device is connected via `hdc`. Always confirm the device state before each screenshot (see steps).
- Chrome DevTools MCP is available for DOM/CSS inspection (Step 5 shows how to bind it to the device WebView).
- Check prerequisites before device work. If tools, a device or the target page are unavailable, report the missing prerequisites. Preparation advice and offline fixture analysis are not a verified device fix; never invent screenshots, measurements or successful commands.
- This skill is self-contained: wherever it says "ask the user", pause and ask in chat — do not proceed until they answer.

## Running hdc commands (applies to every block below)
- **Windows Git Bash:** start every block that calls `hdc` with `export MSYS_NO_PATHCONV=1` (stops Git Bash from rewriting `/data/...` paths).
- **Timeout:** run every `hdc` command as `timeout 30 hdc ...`. If one times out (exit code `124`), retry once. Still failing → stop and tell the user which command failed. Never wait longer or loop.

Initialize this helper once and keep it and the session variables in the same Bash session. It enforces the timeout and retry limit for all examples below. Check each result before continuing dependent work; a failed capture must never be followed by a transfer or verification of an old image.

```bash
export MSYS_NO_PATHCONV=1
run_hdc() {
  local rc=0
  timeout 30 hdc "$@" || rc=$?
  if [ "$rc" -eq 124 ]; then
    rc=0
    timeout 30 hdc "$@" || rc=$?
  fi
  if [ "$rc" -ne 0 ]; then
    printf 'hdc failed (%s): %s\n' "$rc" "$*" >&2
  fi
  return "$rc"
}
```

## Capturing a screenshot (used by Steps 2, 3 and 6)
Every capture uses a device path unique to this session AND capture attempt, including retakes of the same state. Store local captures in the session-owned `WORK_DIR` from Step 1, not in existing project-root images. Remove only this attempt's temporary files before capture and the device copy after successful transfer; retain local images for verification and archiving. Record created paths for cleanup. Set `NAME` to the capture name given in the step:

```bash
NAME=abnormal
export MSYS_NO_PATHCONV=1
CAPTURE_INDEX=$((CAPTURE_INDEX + 1))
REMOTE_CAPTURE="/data/local/tmp/${SESSION_ID}_${CAPTURE_INDEX}_${NAME}.jpeg"
LOCAL_CAPTURE="${WORK_DIR}/${NAME}.jpeg"
rm -f -- "$LOCAL_CAPTURE" || exit $?
run_hdc shell rm -f "$REMOTE_CAPTURE" || exit $?
run_hdc shell snapshot_display -f "$REMOTE_CAPTURE" || exit $?
run_hdc file recv "/${REMOTE_CAPTURE}" "$LOCAL_CAPTURE" || exit $?
test -s "$LOCAL_CAPTURE" || exit 1
run_hdc shell rm -f "$REMOTE_CAPTURE" || exit $?
file "$LOCAL_CAPTURE"
```

The last line prints the pixel size — note it per capture; Step 5d uses it to choose the media query gate.

**Before every capture**, ask the user to put the device into the specific state by name (e.g. "Please rotate the device to landscape", "Please unfold the device") and wait for confirmation. **After every capture**, check the image matches that state before using it: orientation from the pixel size (width > height → landscape), fold state from the width (unfolded is much wider than folded), and the content (same page; defect visible or gone as expected). If it doesn't match, tell the user what the image shows, re-ask, and recapture — never relabel or use a wrong-state screenshot.

## Instructions
Follow these steps sequentially. Keep notes from each step — they feed the `case.json` written automatically in Step 7.

## Step 1: Prepare the device debugging environment
**1a. Session ID.** This is the folder name the case will be saved under in Step 7. Generate it once and reuse it for the whole session (including refits), so a retry overwrites the same case instead of creating a second one:

```bash
SESSION_ID=$(date +%Y%m%d-%H%M%S); echo "$SESSION_ID"
```

**1b. Isolate temporary files.** Create a fresh directory for this session:

```bash
WORK_DIR=$(mktemp -d "./.fix-flow-${SESSION_ID}-XXXXXX") || exit $?
CAPTURE_INDEX=0
```

Preserve existing project images, old device captures and `cases/`. A matching filename does not prove ownership. Use new session paths instead; ask before deleting anything not known to have been created by this session. All screenshot names below refer to files in `WORK_DIR` until archived.

**1c. Keep the screen on and enable WebView debugging** (run once):

```bash
export MSYS_NO_PATHCONV=1
run_hdc shell power-shell timeout -o 360000000 || exit $?
```

Then run `run_hdc shell param set web.debug.devtools true`. If the device explicitly rejects that parameter value as unsupported, try `run_hdc shell param set web.debug.devtools 1` once for firmware compatibility. A successful form is sufficient. A timeout after the helper's one retry, a connection/permission error, or failure of both forms stops setup; do not mask it as a value-compatibility issue. Do NOT ask for an app restart here — a restart is requested only in Step 5a if DevTools cannot connect.

**1d. Have the user open the page.** Ask: "Please open the problematic page in the app (if it's already open, leave it as is). Tell me when it's ready." Wait for confirmation.

## Step 2: Capture the abnormal state
**Ask the user**, naming the state (Scene 3: either broken state): "Please put the device into <state, e.g. portrait / unfolded> on the same page, then tell me when it's ready." Wait for confirmation — do not run any device command while the state is unknown.

Capture with `NAME=abnormal` (Scene 3: `NAME=abnormal_1`). Read the image and confirm it shows the defect the user described. **If it doesn't, the device is in the wrong state — tell the user, re-ask, and recapture. Never relabel a wrong-state screenshot.**

## Step 3: Capture the second state (depends on the scene)
- **Scene 1:** skip this step.
- **Scene 2:** ask the user: "Please switch the device to <the state that looks right, e.g. landscape / folded> on the same page and confirm." Capture with `NAME=normal` and confirm it shows the correct layout and a different state from `abnormal.jpeg`.
- **Scene 3:** ask the user: "Please switch the device to <the other broken state, e.g. landscape / folded> on the same page and confirm." Capture with `NAME=abnormal_2` and confirm it shows the defect in a different state from `abnormal_1.jpeg`.

If the new capture shows the same state as Step 2, the state didn't change — tell the user, re-ask, and recapture.

## Step 4: Diagnose the problem
What to compare depends on the scene:
- **Scene 1:** one abnormal screenshot. Take the intended layout from the user's description and the parts of the page that do render correctly; confirm it against the page's own design values in Step 5b.
- **Scene 2:** compare `normal.jpeg` with `abnormal.jpeg`. The normal state is the intended layout.
- **Scene 3:** compare `abnormal_1.jpeg` with `abnormal_2.jpeg`. Look for the root cause both share; take the intended layout from the page's own design values (Step 5b).

Describe the intended layout in 3–5 sentences: header/title, filter tabs, banner placement, product grid columns + ordering, key visual anchors. Reference concrete UI elements — no "looks good" hand-waving. Save as `trace.baseline_analysis`.

**Critical angle — density, not just breakage.** Do NOT only look for technical breakage (overflow, missing element, overlap). Also judge the overall design density and proportions: if the normal state shows a compact layout with N items at a comfortable phone scale, and the abnormal state shows the same N items each ~2× larger on a much taller page, **that IS the bug** — the design didn't adapt to the wider canvas. Do not dismiss a layout as "fine" just because nothing overflowed.

Before diving in, check the root font size, `max-width` on `html`/`body`/`#app`, `vw` usage and fixed inline widths, then match a pattern. If none fits, say so — don't force a match.

| Pattern | Looks like | Sign | Fix |
|---|---|---|---|
| `rem_viewport_scaling` | too large, cut off, broken layout | root font size far above the phone value (375 ÷ divisor) | set the root font size to the phone value |
| `capped_page_column` | white space on both sides | `max-width` smaller than the screen | `max-width: none` |
| `vw_page_scaling` | too large | many `vw` sizes, no cap | cap the unit (`min(1vw, 4.5px)`) or `zoom`, then widen containers to `100%` |
| `frozen_inline_size` | one element cut off or leaving a gap | inline `width: NNNpx` (carousel, banner, iframe) | `width: 100%; height: auto` |

Name the **root cause**, not the visible symptom (a "watermark overlap" is usually a symptom of a background sized for a different viewport). Ensure the diagnosis explains the WHOLE defect (Scene 2: the whole normal-vs-abnormal difference; Scene 3: the defect in both states), and note secondary bugs likely to surface after the primary fix (e.g. vw-sized inner boxes after a grid override). Save the analysis as `trace.diagnosis`.

## Step 5: Connect DevTools, inspect, and fix

Before inspection, ask the user to return to the named abnormal state and wait for confirmation. Scene 2 ends Step 3 in the normal state: the abnormal-state media query cannot be checked there. For Scene 3, name the broken state being inspected. Bind only after this state is confirmed.

For a refit after successful archiving and cleanup, retain the same `SESSION_ID`. If `WORK_DIR` was removed, create a fresh session work directory and restore the original abnormal/normal baseline images from `cases/{SESSION_ID}/` before inspecting or verifying. Restore the saved CSS and trace notes; keep `CAPTURE_INDEX` increasing so device paths are not reused. If a required baseline cannot be restored, report it and recapture with state confirmation before verification. Do not delete the existing successful case during preparation.

### 5a. Bind DevTools to the device WebView (run EVERY time you enter this step)
A state change can restart the WebView and change its PID, so re-bind even if a forward was set earlier. Do NOT set `web.debug.devtools` again here — if it wasn't picked up, only an app restart fixes it.

1. Read sockets with `run_hdc shell cat /proc/net/unix` and identify `webview_devtools_remote_<pid>` for the target app. Check the command result. No socket means connection failure; never forward an empty PID. With multiple candidates, identify the target app before forwarding, not simply the first socket.
2. If this session has an old forward on port 9222, remove that recorded mapping with `run_hdc fport rm tcp:9222 localabstract:"$OLD_PID"` and check success. Do not remove another user's unrelated mapping.
3. Set `PID` to the selected socket name, run `run_hdc fport tcp:9222 localabstract:"$PID"`, check success, and record it as `OLD_PID` for later rebinds.
4. Run `curl --max-time 10 -fsS http://localhost:9222/json/version`. The result MUST be parseable JSON, not merely nonempty text or an HTML error page.

An empty socket list or failed health check permits ONE request to fully close and reopen the app on the target page in the abnormal state, followed by ONE retry of the bind sequence. Still failing → stop and report. Do not loop on curl or call DevTools tools before valid JSON is returned. For a single connection incident, share the one-restart budget with MCP recovery below.

**Do NOT use these Chrome DevTools MCP tools — they fail against the device WebView:** `emulate`, `resize_page`, `new_page`.

**Chrome DevTools MCP is the ONLY allowed CDP execution client.** Never use standalone CDP scripts (e.g. `node inspect.js` or an independent raw WebSocket client). HTTP discovery is limited to `/json/version` plus the `/json` lookup in the specific fallback below. If MCP cannot attach or its tools fail, rebind once, then use the one remaining restart attempt if it has not already been used; still failing → stop and report.

### 5a-fallback. MCP `list_pages` shows only `about:blank` — WebSocket bridge

When the target page uses a device-local protocol (e.g. `resource://rawfile/...`), MCP cannot navigate to it. Only when `/json/version` returns valid JSON and `list_pages` shows only `about:blank`, retrieve discovery metadata using `curl --max-time 10 -fsS http://localhost:9222/json` and select the target page's `webSocketDebuggerUrl`. Call MCP `evaluate_script` on `about:blank` to open a WebSocket to that URL and send CDP `Runtime.evaluate` commands through it. This is an explicitly permitted bridge INSIDE MCP, not permission for an independent client. Use it for inspection, injection and measurement. Do not navigate the host browser to the device-local URL. Bridge failure uses the same bounded recovery in 5a.

### 5b. Inspect
Use Chrome DevTools MCP to inspect the DOM/CSS of the broken elements. Capture inline styles AND computed styles (vw units, transform/position, inline width on JS-positioned waterfalls, etc.), plus `window.innerWidth`, `window.innerHeight` and `window.devicePixelRatio`. Save as `trace.dom_inspection`.

### 5c. Choose the fix strategy
- **Strategy A (preferred): width-filling reflow.** Make the content actually use the available canvas — more grid columns, de-inflated rem base plus reflow, flex-grown items at a comfortable type scale.
- **Strategy B (fallback only): cap + center.** Constrain content to phone width and center it. Only acceptable when explicitly justified (e.g. a complex themed page that genuinely can't reflow) — it wastes the canvas and is not the default remedy.

### 5d. Apply the fix
Inject the CSS as a single `<style id="ai-fix">` element, so Step 6 can check whether it survived a state change. How to scope it depends on the scene:

- **Scene 2:** gate every rule with a media query that matches the abnormal state and never the normal one. Convert each capture's pixel size to CSS px (÷ `devicePixelRatio`). If the two states differ in orientation, use `@media (orientation: portrait)` or `(orientation: landscape)` for the broken one. Otherwise use a `min-width`/`max-width` breakpoint halfway between the two CSS widths (e.g. normal 320, abnormal 680–712 → `min-width: 600px`). Record the gate in `trace.diagnosis`.
- **Scene 1 and Scene 3:** no media query, but change only the broken elements — nothing else on the page may move.

After injecting, re-measure the target elements with `getBoundingClientRect()` to confirm the override actually applied. Keep the final CSS for `fix.css` (Step 7) — CSS rules only, no comments or "how it works" notes (explanations go in `trace.diagnosis`).

If you are re-entering this step after a failed verification (Step 6), first re-read the specific failure reason and address THAT complaint — do not redo the fix from scratch.

### Common pitfalls checklist
Walk this list while inspecting — each item has bitten a previous case:

1. **Is the grid actually a CSS grid?** If each child has inline `position: absolute` + `transform: translate3d(...)` + `width: calc(...)`, it's a JS-driven absolute waterfall. A `grid-template-columns` override won't apply until you also neutralize `position`, `transform`, and the inline `width`.
2. **Fixed the outer cell but content still wrong?** Inspect inner elements for viewport-relative sizing like `width: 46.4vw` — sized for another viewport, they don't shrink with the outer cell. Override with `width: 100%` / `aspect-ratio`.
3. **Banner that should span the full row:** use `:has()` to target only the wrapper containing the banner (e.g. `.grid-item:has(.banner)`) and apply `grid-column: 1 / -1`. Don't blanket-apply to all items.
4. **Banner ballooning in height after row-span:** constrain `aspect-ratio` + `object-fit: cover`, or keep the image at natural size centered on a wider backdrop strip.
5. **Inline styles vs CSS rules:** a stylesheet `!important` declaration overrides an ordinary inline declaration. If the inline declaration also uses `!important`, increasing selector specificity is insufficient. Identify that declaration and report the required source change before continuing CSS-only verification; do not claim `fix.css` alone resolves it.
6. **Verify the override took effect** with `getBoundingClientRect()` before capturing the device screenshot. If dimensions didn't change, the selector or specificity is wrong.
7. **Regression scoping:** Scene 2 — every override inside the media query gate; Scene 1/3 — selectors hit only the broken elements.
8. **JS waterfall re-pins on resize:** check whether the library will re-apply inline positions and undo your override.

## Step 6: Verify (strict gate)
**Ask the user:** "Please put the device into <the broken state by name> on the same page and confirm." Wait, then with the fix still applied, capture `NAME=fixed` (Scene 3: `NAME=fixed_1`, in the `abnormal_1` state).

Before every fixed capture, after state confirmation rebind using 5a, check `#ai-fix`, restore the final CSS if the WebView reloaded, and re-measure the target elements. This applies to the first `fixed`/`fixed_1` as well as `fixed_2`; do not judge an unpatched reloaded page.

**Scene 3 only:** then ask the user to switch to the other broken state by name, re-run the 5a bind block, check that `#ai-fix` still exists (re-inject it if the WebView reloaded), and capture `NAME=fixed_2`.

Confirm each fixed capture is in the same state as the abnormal capture it pairs with — **if not, re-ask and recapture before judging anything.**

Read **all screenshots** side by side — never judge from notes alone. All FOUR criteria must hold:

1. **Bug fixed:** the diagnosed root cause is no longer visible in any fixed screenshot.
2. **Design fidelity:** list every distinct decorative/structural element in the reference (Scene 2: `normal.jpeg`; Scene 1/3: each abnormal screenshot) and mark it PRESENT or LOST in the paired fixed screenshot (background art, decorations, sparkle/border graphics, …). ANY unintentional loss → fail. The fix must not nuke intentional design alongside the bug.
3. **Canvas utilization:** the fixed layout fits and USES its own viewport. Two failure modes, both fail: (a) items still ~2× their intended size with no re-layout, even without overflow; (b) **letterbox** — content shrunk to phone width and centered with large empty gutters, unless Strategy B was explicitly justified in the diagnosis. When the states differ in aspect ratio, the layout fits its own aspect ratio instead of carrying over the other state's sizing.
4. **No regression:** Scene 2 — the fix is purely inside the media query gate, so the normal state is safe by construction; still sanity-check that the gate excludes the normal state's viewport. Scene 1/3 — nothing outside the fixed elements moved.

**Scene 3:** report the fault fixed only when the defect is gone in BOTH states.

If any criterion fails, name the specific criterion and element, then return to Step 5 with that failure reason. Only a full pass proceeds.

On a full pass, **go straight to Step 7 and save — do not wait for user confirmation.** The four-criteria gate is the approval. Then show the user the screenshots, a one-sentence summary of root cause + fix (selectors only), the PRESENT/LOST list, and the saved path `cases/{SESSION_ID}/`. Add: "If anything looks wrong, tell me and I'll refit." If they report a problem, return to Step 5 with their feedback and, on the next full pass, overwrite `cases/{SESSION_ID}/` in place.

## Step 7: Save the case (automatic, immediately after a Step 6 full pass)
1. `{ID}` is the `SESSION_ID` from Step 1 (e.g. `20260831-143205`). Do not ask the user for an ID and do not scan `cases/` to derive one. The user can link an external tracker number later by filling `tracker_id` — keep the folder name as-is, since the screenshot paths inside `case.json` include this folder name.
2. Create `cases/{ID}/` (overwrite if it exists from an earlier pass in this session) and copy in this scene's screenshots. Write the CSS that passed Step 6 to `cases/{ID}/fix.css`.
3. Check that all screenshot copies and `fix.css` were written, then write `cases/{ID}/case.json` last. In this shape `id` equals `{ID}`; screenshot and CSS paths start with `{ID}/` and resolve relative to `cases/`. The example is Scene 2. For Scene 1 omit `normal` and `normal_screenshot`. For Scene 3 use viewport keys `abnormal_1`/`abnormal_2`, input keys `abnormal_1_screenshot`/`abnormal_2_screenshot`, and output keys `fixed_1_screenshot`/`fixed_2_screenshot`:

```json
{
  "id": "{ID}",
  "tracker_id": "",
  "scene": 2,
  "device": "",
  "viewports": {
    "abnormal": "680x720",
    "normal": "320x720"
  },
  "app_name": "",
  "issue_type": "overflow | alignment | font_scaling | element_overlap | <pattern name>",
  "input": {
    "abnormal_screenshot": "{ID}/abnormal.jpeg",
    "normal_screenshot": "{ID}/normal.jpeg"
  },
  "trace": {
    "baseline_analysis": "<Step 4 intended layout>",
    "diagnosis": "<Step 4 root cause + Step 5d gate>",
    "dom_inspection": "<Step 5b DOM + CSS>",
    "css_fix": "{ID}/fix.css"
  },
  "output": {
    "fixed_screenshot": "{ID}/fixed.jpeg",
    "verified": true,
    "no_overflow": true,
    "no_regression": true
  }
}
```

Viewports are CSS px (`innerWidth`x`innerHeight`). `device` is the device model as reported by the user or `run_hdc shell param get const.product.model`. If a copy or write fails, report the failure and retain working evidence for retry; do not claim successful archiving or start Step 8. On refits, stage the complete replacement before replacing the previous successful case, so a partial write cannot corrupt it.

4. Never save a failed session — only `verified: true` cases go in `cases/`.
5. If a new recurring pattern emerged that isn't in the Step 4 patterns, propose a new row for the Step 4 pattern table.

## Step 8: Clean up (only after Step 7 succeeds)
Delete only the recorded exact paths of temporary images created by this session, normally inside `WORK_DIR`, plus this session's device temporary captures. Remove `WORK_DIR` only when empty. Never use project-root image wildcards or infer ownership from a matching filename. Keep the session ID, capture counter and case path for possible refits.

**Don't delete:** anything inside `cases/`, any `.md`/`.json` source files, or files you didn't create this session. When unsure, ask. Cleanup never blocks case completion.
