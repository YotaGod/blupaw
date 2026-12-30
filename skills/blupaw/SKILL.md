---
name: blupaw
description: Generates and runs evidence-based end-to-end UI tests for Web (any language/framework), Desktop (Electron/Tauri/PySide6/PyQt6/Native), and Mobile (Android/iOS) from actual routes, screens, and components. Use when testing UIs, verifying user journeys, or catching regressions after feature changes.
license: MIT
metadata:
  version: "1.0.0"
  author: "blupaw"
---

# blupaw — Multi-Platform Evidence-Based UI Testing Skill

`blupaw` is language-agnostic and generates/executes deterministic end-to-end (E2E) UI tests for **Web (any backend/frontend stack)**, **Desktop (Electron / Tauri / PySide6 / PyQt6 / Flutter Desktop / .NET / Native Desktop)**, and **Mobile (Android / iOS / React Native / Flutter / Capacitor / Ionic)** grounded strictly in verified source code—never guessed routes, invented selectors, or fabricated passes.

## Coverage Mode: Exhaustive Coverage (Default)

- **Default Mode (`full` / `exhaustive`):** Unless the user explicitly requests a quick or `smoke` run, `blupaw` MUST run in `exhaustive` mode.
- **FORBIDDEN to stop at 3–5 sample tests:** Do not stop after testing only a happy path or a handful of smoke checks.
- **Mandatory Inventory Matrix:** Before generating tests, enumerate every route/page/window, form, action button, link, dropdown, checkbox, modal, tab, and edge case in an **Inventory Matrix** (following `references/discovery-rules.md`).
- **Every Inventory Item Tested:** Every row in the Inventory Matrix MUST map to test scenarios covering **positive**, **negative / validation error**, and **edge-case** behavior.
- **Smoke Mode Exception:** Only switch to `smoke` mode (critical-path subset) when the user explicitly asks for a quick/smoke test, and record `Mode: smoke` in the final report.

## Mandatory Lifecycle (Lazy Reference)

Follow these 4 steps in order. Load **only** the platform reference needed for the detected target so context stays minimal and focused.

### Step 1 — Platform & Context Discovery
Identify the target platform and real UI surface area before reading test references or writing files:
1. Check `blu-result/bluarc/codebase-map.md` first (falling back to `.agents/codebase-map.md` if present for backward compatibility) when `bluarc` is available to obtain mapped routes, screens, entry points, and launch scripts.
2. If neither `blu-result/bluarc/codebase-map.md` nor `.agents/codebase-map.md` is present, inspect root manifests (`package.json`, `pyproject.toml`, `requirements.txt`, `composer.json`, `Gemfile`, `go.mod`, `Cargo.toml`, `*.csproj`, `src-tauri/tauri.conf.json`, `pubspec.yaml`, `capacitor.config.*`, `android/`, `ios/`, `*.html`) and scan routes/screens efficiently:
   - **Web / Mobile Web (Any Language):** JS/TS (Next.js, React, Vue, Nuxt, SvelteKit, Static HTML), Python (Django, Flask, FastAPI, Streamlit, Gradio, NiceGUI), PHP (Laravel), Ruby (Rails), Go (Templ/HTMX), .NET (Blazor/Razor), or Java (Spring/Thymeleaf).
   - **Desktop:** Electron, Tauri, **PySide6 / PyQt6 (`pytest-qt`)**, Flutter Desktop, .NET Desktop (WPF/WinUI/Avalonia), or **Native Desktop (`pywinauto`)** (Tkinter / Win32).
   - **Mobile & Hybrid:** React Native / Expo, Flutter, Capacitor / Ionic, Native Android (`AndroidManifest.xml`), or Native iOS (`*.xcodeproj`, SwiftUI/UIKit).
   - **Unknown / Custom Stack Fallback:** Read the root manifest + entry point to determine whether the app renders an HTTP Web UI, a Desktop window, or a Mobile screen, then map it to the matching engine below.
3. Check for existing E2E configuration (`playwright.config.*`, `pytest.ini`/`pyproject.toml`, `.maestro/`, `wdio.conf.*`) to follow existing repo conventions.
4. Build the **Inventory Matrix** of all discovered routes/screens/windows, forms, interactive controls (buttons, links, dropdowns, checkboxes, modals, tabs), and edge cases before moving to test generation.

### Step 2 — Load ONLY Relevant Platform Reference
Read `references/discovery-rules.md` and **ONLY ONE** platform pattern file matching the active target (do **not** load unrelated platform references):
- **Web / Mobile Web (any language serving HTTP UI)** -> read `references/web-patterns.md` (Playwright TS `npx playwright test --reporter=list` or Playwright Python `pytest -v`)
- **Desktop (Electron / Tauri / PySide6 / PyQt6 (`pytest-qt`) / Native Desktop (`pywinauto`))** -> read `references/desktop-patterns.md`
- **Mobile (Android / iOS / React Native / Flutter / Capacitor)** -> read `references/mobile-patterns.md` (Maestro YAML default + Appium / `adb` fallback; for Capacitor/Ionic WebView UI, pair with `web-patterns.md` only if testing in browser)

*(In a multi-app monorepo, load only the reference for the specific surface requested.)*

### Step 3 — Evidence-Based Test Generation
Inspect every target page, screen, component, and handler involved in the user journey before writing assertions:
1. Record **only verified** selectors/identifiers directly from source files:
   - **Web / Electron / Tauri DOM:** `getByRole`, `getByLabel`, `getByTestId`, or exact visible text (`Role > Label > TestId > Text > CSS`).
   - **Desktop Python Qt / Native:** `objectName` (`findChild`), `auto_id` (`pywinauto`), or exact widget text.
   - **Mobile:** `testID` / `accessibilityLabel` (React Native), `Semantics` / `Key` (Flutter), `resource-id` / `contentDescription` (Android), `accessibilityIdentifier` (iOS), or exact visible text.
2. **FORBIDDEN to invent selectors.** If a target control has no stable accessible name or test ID, read the exact label/role/text it renders—never guess a `data-testid` or `resource-id` that does not exist in source.
3. Generate **positive, negative, and edge-case scenarios** for **every item** in the Inventory Matrix (following the Minimum Coverage Rules in `references/discovery-rules.md`):
   - **Positive:** Full render & navigation, authentication, valid form submission, CRUD mutations, modal/tab/dropdown/checkbox state changes.
   - **Negative & Boundaries:** Empty required fields, invalid formats, min/max character or numeric boundary inputs, authentication failures, API/network errors (`4xx`/`5xx`), and unauthenticated access (auth guard).
   - **UI States:** Loading states, empty states, and confirmation/dismissal dialogs.
4. Keep tests deterministic: avoid hard-coded sleeps (`waitForTimeout` / arbitrary delays) and isolate test state between cases.
5. **Lightweight Page Object Model (POM) for Medium/Large Web Apps (> 3 Pages):** When testing web applications with more than 3 pages/routes, separate verified page selectors and reusable actions into `tests/pages/` (following `references/web-patterns.md`) so `*.spec.ts` files stay clean and maintainable. For small apps (≤ 3 pages), keep selectors directly in `*.spec.ts`.

### Step 4 — Execution & Honest Reporting
Run the generated tests with the appropriate platform engine, persist evidence locally under `blu-result/blupaw/`, and keep Git clean:
1. **Pre-Run Summary & Live Verbose Execution:**
   - **Before saving any output**, check if `blu-result/` exists at the target project root; if not, create `blu-result/` (and `blu-result/blupaw/reports/` and `blu-result/blupaw/artifacts/`).
   - **Before running the runner**, display a concise list of the scenarios about to be executed.
   - **Always run in live verbose output mode** so the user can monitor progress in real time in the terminal:
     - **Web:** `npx playwright test --reporter=list` (Node/TS) or `pytest -v` (Playwright Python; add `--headed` if the user explicitly asks to watch the browser live; copy failure screenshots/traces into `blu-result/blupaw/artifacts/`).
     - **Desktop:** `npx playwright test --reporter=list` (Electron/CDP; `--headed` allowed if requested), `pytest -v` (`PySide6` / `PyQt6` via `pytest-qt`), or `pytest -v` + `pywinauto` (Windows Native Desktop); ensure spawned app processes always terminate cleanly.
     - **Mobile:** `maestro test .maestro/ --debug-output blu-result/blupaw/artifacts/` (or Appium / `adb` fallback when Maestro is unavailable).
2. **Enforce `.gitignore` Safety (Before or During Artifact Generation):**
   - Inspect `.gitignore` in the target project root.
   - If `blu-result/` is not already listed, **safely append** `blu-result/` (creating `.gitignore` if absent, never overwriting existing entries) so local test reports, screenshots, and traces in `blu-result/` are never accidentally pushed to GitHub.
3. **Write Automated Markdown Test Report (`run test (X).md`):**
   - Inspect `blu-result/blupaw/reports/` first to determine the next sequential run number `X`: find the highest `N` among existing `run test (N).md` files and use `X = N + 1` (or start at `1` if the folder is missing or empty).
   - Read `references/report-template.md` and save the run summary (including the **Coverage Summary** `%` for routes, forms, and interactive controls against the Inventory Matrix) to `blu-result/blupaw/reports/run test (X).md`.
   - Store any failure screenshots, Playwright `trace.zip`, Maestro debug output, or `adb` UI dumps/captures under `blu-result/blupaw/artifacts/`.
4. **Honest Reporting Rule (Non-Negotiable):**
   - Only report tests as passing if the runner actually executed after your final edit and exited `0` with all targeted cases passing.
   - If an emulator, simulator, desktop binary, dev server, Maestro CLI, or Playwright browser binary is missing or fails to launch, record `Blocked` in `blu-result/blupaw/reports/run test (X).md` with the exact error and **NEVER claim tests passed**.

## Strict Rules & Prohibitions

- **Lazy reference discipline:** Read only `discovery-rules.md` + the single matching platform reference (`web-patterns.md`, `desktop-patterns.md`, or `mobile-patterns.md`) during Step 2, and `report-template.md` during Step 4.
- **Gitignore safety:** Always verify `blu-result/` is present in the target repository's `.gitignore` (append safely without overwriting) before leaving `blu-result/blupaw/` artifacts on disk.
- **Optional CI/CD Integration (On Request Only):** If the user explicitly asks for CI/CD integration, load `references/ci-workflow-template.yml` and generate a GitHub Actions workflow (e.g., `.github/workflows/blupaw-e2e.yml`) to run `blupaw` tests on `push` and `pull_request`. Never create CI workflow files unless requested.
- **Exhaustive coverage by default:** Never stop at 3–5 sample tests unless `smoke` mode was explicitly requested; every Inventory Matrix item requires positive, negative, and edge-case coverage.
- **No invented selectors:** Every locator, `testID`, `resource-id`, or accessible name MUST trace to a source file read in Step 3.
- **No fabricated passes:** NEVER report simulated, mocked-up, or unexecuted test runs as passing.
- **No `waitForTimeout`:** Use auto-retrying web-first assertions, Maestro `extendedWaitUntil`/`assertVisible`, or explicit navigation/network waits.
- **No placeholders or `TODO`s:** Every generated config, spec, or YAML flow must be complete and syntactically valid.
