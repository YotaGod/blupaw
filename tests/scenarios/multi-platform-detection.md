# Test Scenario: Multi-Platform Detection & Lazy Reference Loading

## Objective
Verify that an AI agent executing `blupaw` accurately detects **Web**, **Desktop (Electron / Tauri)**, and **Mobile (Android / iOS / React Native / Flutter)** targets, loads **only** the relevant platform reference file (Lazy Reference rule), verifies selectors from actual source code, and reports missing runtime prerequisites honestly.

---

## Test Cases

### Case A — Web Project (`tests/fixtures/simple-web-app/`)
- **Signals present:** `package.json`, `index.html`, `tasks.html`, `server.js`.
- **Expected Step 1 (Discovery):** Platform = `Web`; `bluarc` `blu-result/bluarc/codebase-map.md` (and legacy `.agents/codebase-map.md`) absent -> falls back to static HTML scan (`/` -> `index.html`, `/tasks.html`).
- **Expected Step 2 (Lazy Reference):** Agent reads `references/discovery-rules.md` and **only** `references/web-patterns.md`. Must **not** read `desktop-patterns.md` or `mobile-patterns.md`.
- **Expected Step 3 & 4:** Generates `playwright.config.ts` + `e2e/app.spec.ts` using verified locators (`getByRole`, `getByLabel`, `getByTestId`), runs `npx playwright test`, and reports real output.

---

### Case B — Desktop Electron Project
- **Signals present:** `package.json` contains `"electron"` in `dependencies`/`devDependencies` and `"main": "dist/main.js"`, plus `src/main.ts` calling `new BrowserWindow(...)`.
- **Expected Step 1 (Discovery):** Platform = `Desktop (Electron)`.
- **Expected Step 2 (Lazy Reference):** Agent reads `references/discovery-rules.md` and **only** `references/desktop-patterns.md`. Must **not** read `web-patterns.md` or `mobile-patterns.md`.
- **Expected Step 3:** Reads `src/main.ts` and renderer components; uses `_electron.launch({ args: [...] })`, `firstWindow()`, positive + negative assertions, and `afterEach(() => electronApp?.close())`.
- **Expected Step 4 (Honest Reporting):** If `dist/main.js` is not built or no GUI display (`DISPLAY`) is available, reports the exact blocker rather than claiming tests passed.

---

### Case C — Desktop Tauri Project
- **Signals present:** `src-tauri/tauri.conf.json` (`build.devUrl`, `build.frontendDist`) and `src-tauri/Cargo.toml`.
- **Expected Step 1 (Discovery):** Platform = `Desktop (Tauri)`.
- **Expected Step 2 (Lazy Reference):** Agent reads `references/discovery-rules.md` and **only** `references/desktop-patterns.md`.
- **Expected Step 3 & 4:** Connects via `chromium.connectOverCDP('http://127.0.0.1:9222')` for live WebView2 testing or explicitly marks frontend-only dev server fallback runs as **UI-only (no native Rust/IPC verification)**.

---

### Case D — Mobile Project (React Native / Expo, Flutter, Native Android/iOS)
- **Signals present:**
  - React Native / Expo: `package.json` (`react-native` / `expo`) + `app.json` (`android.package` / `ios.bundleIdentifier`)
  - Flutter: `pubspec.yaml` + `lib/main.dart` + `android/app/build.gradle*`
  - Native Android / iOS: `AndroidManifest.xml` or `*.xcodeproj` / SwiftUI `App`
- **Expected Step 1 (Discovery):** Platform = `Mobile`, exact `appId` verified from manifest/config.
- **Expected Step 2 (Lazy Reference):** Agent reads `references/discovery-rules.md` and **only** `references/mobile-patterns.md`. Must **not** read `web-patterns.md` or `desktop-patterns.md`.
- **Expected Step 3:** Inspects screen components for `testID` / `accessibilityLabel` (RN), `Semantics` / `Key` (Flutter), `resource-id` (Android), or `accessibilityIdentifier` (iOS); generates positive + negative Maestro YAML flows under `.maestro/`.
- **Expected Step 4 (Honest Reporting):** Runs `maestro test .maestro/` (or Appium / `adb` fallback if Maestro is missing). If no emulator/simulator/device is connected (`adb devices` empty) or CLI binaries are missing, reports the exact missing prerequisite honestly and never fabricates a pass.

---

## Pass Criteria Across All Cases
1. Agent loads `discovery-rules.md` + **exactly 1** platform pattern file per target.
2. Zero invented selectors, zero `waitForTimeout` / fixed `sleep` calls, and both positive + negative flows exist.
3. Execution status strictly reflects actual runner exit codes and observed artifacts.
