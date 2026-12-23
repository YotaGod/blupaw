# Multi-Platform Discovery & Selector Verification Rules

Use this guide during **Step 1 (Platform & Context Discovery)** and **Step 3 (Evidence-Based Test Generation)**.

---

## 1. Context Discovery Priority

1. **Check `blu-result/bluarc/codebase-map.md` first** (falling back to `.agents/codebase-map.md` for backward compatibility) when `bluarc` is present:
   - Extract mapped routes, screens, entry points, IPC channels, and dev/build commands.
   - Read only the specific component/screen files needed for the requested user journeys.
2. **Detect platform from root manifests** (never scan `node_modules/`, `.next/`, `dist/`, `build/`, `target/`, `.gradle/`, `Pods/`):

| Platform | Detection Signals | Primary Test Engine |
|---|---|---|
| **Web / Mobile Web (JS/TS)** | `next.config.*`, `vite.config.*`, `nuxt.config.*`, `svelte.config.*`, `*.html` | Playwright TS (`web-patterns.md`) |
| **Web (Python)** | `pyproject.toml`/`requirements.txt` with `django`, `flask`, `fastapi`, `streamlit`, `gradio`, `nicegui`, `reflex` | Playwright TS or Playwright Python `pytest` (`web-patterns.md`) |
| **Web (PHP / Ruby / Go / .NET / Java)** | `composer.json` (`laravel/framework`), `Gemfile` (`rails`), `go.mod`, `*.csproj` (Blazor/Razor), `pom.xml`/`build.gradle` (Spring) | Playwright (`web-patterns.md`) |
| **Desktop — Electron** | `package.json` has `electron` (or `electron-builder` / `electron-forge`), `BrowserWindow` / `app.whenReady()` | Playwright `_electron.launch()` (`desktop-patterns.md`) |
| **Desktop — Tauri** | `src-tauri/tauri.conf.json` and `src-tauri/Cargo.toml` | Playwright CDP / WebView2 (`desktop-patterns.md`) |
| **Desktop — Python Qt** | `pyproject.toml` / `requirements.txt` has `PySide6` or `PyQt6`, `QMainWindow` / `QDialog` / `.ui` files | `pytest-qt` (`qtbot`) (`desktop-patterns.md`) |
| **Desktop — Native / Tkinter / .NET / Flutter Desktop** | `tkinter`/`customtkinter`, `*.csproj` (WPF/WinUI/Avalonia), or `pubspec.yaml` + `windows/`/`macos/`/`linux/` | `pywinauto` UIA on Windows (`desktop-patterns.md`) |
| **Mobile — React Native / Expo** | `package.json` has `react-native` or `expo`; `app.json` / `app.config.*` | Maestro YAML / Appium (`mobile-patterns.md`) |
| **Mobile — Hybrid (Capacitor / Ionic)** | `capacitor.config.*` or `ionic.config.json` | Playwright (`web-patterns.md`) + Maestro (`mobile-patterns.md`) |
| **Mobile — Flutter** | `pubspec.yaml` + `lib/main.dart` | Maestro YAML / `adb` (`mobile-patterns.md`) |
| **Mobile — Native Android** | `android/app/build.gradle*` or `AndroidManifest.xml` | Maestro YAML / `adb` / Appium (`mobile-patterns.md`) |
| **Mobile — Native iOS** | `ios/*.xcodeproj`, `*.xcworkspace`, `Package.swift`, SwiftUI `App` | Maestro YAML / Appium (`mobile-patterns.md`) |
| **Unknown / Custom Stack** | Any unlisted manifest or entry script | Inspect entry point -> classify as HTTP Web, Desktop Window, or Mobile Screen |

---

## 2. Route & Screen Discovery by Platform

### Web & Renderer Frontends (Web, Electron Renderer, Tauri Frontend)
- **Next.js App Router:** `app/**/page.{tsx,jsx,ts,js}` or `src/app/**/page.*` (`(group)` omitted from URL; `[id]` dynamic).
- **Next.js Pages Router:** `pages/**/*.{tsx,jsx,ts,js}` excluding `_app.*`, `_document.*`, `api/**`.
- **React Router:** Search `createBrowserRouter`, `<Routes>`, `<Route path="...">`, `Link to="..."`.
- **Vue / Nuxt:** `src/router/index.{ts,js}` or `pages/**/*.vue`.
- **Static HTML / Vanilla JS:** `*.html`, `<a href="...">`, `window.location.href`.
- **Python Web (Django / Flask / FastAPI / Streamlit / Gradio):** Check `urls.py` + `templates/**/*.html`, `@app.route`/`@router.get`, or `st.title` / `st.button` / `gr.Interface` in `app.py` (`streamlit run app.py` / `uvicorn main:app` / `python manage.py runserver`).
- **PHP Laravel:** Check `routes/web.php`, `resources/views/**/*.blade.php`, Livewire/Inertia components (`php artisan serve`).
- **Ruby / Go / .NET / Java:** Check `config/routes.rb` + `app/views/**` (Rails), `*.templ` / `http.HandleFunc` (Go), `Pages/**/*.razor` / `Views/**/*.cshtml` (.NET), or `@Controller` + `templates/*.html` (Spring).

### Desktop Entry Discovery
- **Electron:** Read `package.json` `"main"` field (e.g. `dist/main.js` or `electron/main.ts`), locate `new BrowserWindow(...)`, `win.loadURL(...)` / `win.loadFile(...)`, and `preload` script (`contextBridge.exposeInMainWorld`).
- **Tauri:** Read `src-tauri/tauri.conf.json` (`build.devUrl`, `build.frontendDist`, `app.windows`), then inspect the frontend directory (`src/` or `dist/`).
- **Python Qt (PySide6 / PyQt6):** Locate `QApplication` entry (`main.py`, `app.py`), window/dialog classes (`QMainWindow`, `QDialog`, `QWidget`, `QStackedWidget`), and `.ui` XML files. Record `QPushButton`, `QLineEdit`, `QLabel`, `setObjectName("...")`, `Signal(...)` / `pyqtSignal(...)`, and exact widget text.
- **Tkinter / Native Windows:** Locate `tk.Tk()` / `ctk.CTk()` window titles, `tk.Button` / `ttk.Entry` / `ttk.Label` `text=` or `textvariable=` bindings, and any Windows UIA `auto_id` / control types.

### Mobile Screen & Navigation Discovery
- **Expo Router / React Native:** `app/**/*.{tsx,ts}` or `src/screens/**` + `createNativeStackNavigator` / `Tab.Navigator`. Check `app.json` -> `expo.ios.bundleIdentifier` and `expo.android.package` for `appId`.
- **Flutter:** `lib/main.dart`, `GoRouter` / `routes:` map, `lib/screens/**` or `lib/features/**`. Check `android/app/build.gradle*` (`applicationId`) for `appId`.
- **Native Android:** `AndroidManifest.xml` (`package` / `applicationId`), `res/navigation/*.xml` or Jetpack Compose `NavHost(startDestination = ...)`, `res/layout/*.xml`.
- **Native iOS:** `Info.plist` (`CFBundleIdentifier`), SwiftUI `@main struct ...: App`, `NavigationStack` / `TabView`.

---

## 3. Selector Stability Hierarchy

### A. Web & Desktop WebView (Playwright DOM)
Select locators in strict priority order (**Role > Label > TestId > Text > CSS**):

| Priority | Locator | Example |
|---|---|---|
| **1 (Best)** | `getByRole(...)` | `page.getByRole('button', { name: 'Sign in' })`, `page.getByRole('alert')` |
| **2** | `getByLabel(...)` | `page.getByLabel('Email address')` |
| **3** | `getByTestId(...)` | `page.getByTestId('delete-task')` (only if `data-testid` exists in source) |
| **4** | `getByText(...)` | `page.getByText('No tasks yet.')` |
| **5 (Last Resort)** | `locator(...)` CSS | `page.locator('form[data-form="login"] input[name="email"]')` |

Forbidden: invented selectors, `nth-child` chains, generated utility/hash classes (`.css-1x9abc`).

### B. Python Qt (`PySide6` / `PyQt6`) & Native Windows (`pywinauto`)
Select identifiers strictly from verified Python / `.ui` source (**`objectName` / `auto_id` > Verified Widget Attribute / Exact Text > Avoid Coordinates**):

| Priority | Source Pattern (`PySide6` / `PyQt6` / `Tkinter`) | Test Lookup Pattern |
|---|---|---|
| **1 (Best)** | `btn.setObjectName("sign_in_button")` or `<widget class="QPushButton" name="sign_in_button">` | `window.findChild(QPushButton, "sign_in_button")` (`pytest-qt`)<br>`win.child_window(auto_id="sign_in_button", control_type="Button")` (`pywinauto`) |
| **2** | Explicit widget attribute on class (`self.email_input = QLineEdit()`) | `window.email_input` (`pytest-qt`) |
| **3** | Exact visible text (`QPushButton("Sign in")`, `tk.Button(text="Sign in")`) | `next(b for b in window.findChildren(QPushButton) if b.text() == "Sign in")`<br>`win.child_window(title="Sign in", control_type="Button")` (`pywinauto`) |

### C. Mobile Native & Cross-Platform (Maestro / Appium)
Select identifiers in strict priority order (**Accessibility ID > Resource ID > Visible Text > Avoid Coordinates**):

| Priority | Platform Attribute in Source | Maestro Selector | Appium Selector |
|---|---|---|---|
| **1 (Best)** | RN `testID` / `accessibilityLabel`<br>iOS `accessibilityIdentifier`<br>Flutter `Semantics(identifier: ...)` / `ValueKey` | `id: "login-submit"` | `~login-submit` |
| **2** | Android `android:id="@+id/btn_login"` or Compose `testTag` (`testTagsAsResourceId = true`) | `id: "btn_login"` | `id=com.example.app:id/btn_login` |
| **3** | Visible button/label text verified in JSX/Dart/XML/Swift | `text: "Sign in"` | `android=new UiSelector().text("Sign in")` |
| **4 (Avoid)** | Screen percentage coordinates (`point: "50%,80%"`) | Last resort only when OS dialogs/custom canvas lack any text or ID | Avoid |

---

## 4. Source Verification Checklist (Before Generating Tests)
- [ ] Platform, entry point, and `appId` / `baseURL` verified from manifests.
- [ ] Exact route URLs or screen names verified in router/manifest.
- [ ] Every locator (`role`, `label`, `data-testid`, `objectName`, `auto_id`, `testID`, `resource-id`, `accessibilityIdentifier`, or text) observed directly in source files.
- [ ] Both positive success outcomes and negative error states (exact alert/error strings) verified in source.

---

## 5. Minimum Coverage Rules & Inventory Matrix (Exhaustive Mode)

In default **`exhaustive`** mode, enumerate all discovered UI surfaces in an **Inventory Matrix** before writing tests, then verify every checklist requirement below:

### Inventory Matrix Format
| Type | Name / Route / Window | Source File | Verified Controls & Validations | Planned Tests (Positive / Negative / Edge) |
|---|---|---|---|---|
| Route / Screen | `/tasks.html` | `tasks.html`, `app.js` | Heading, `task-title` input, `Add task` button, checkbox, `delete-task`, `Sign out` | Render, empty-state, add task, empty title error, toggle done, delete, sign-out, auth guard |

### Checklist Cakupan Wajib (Minimum Coverage Rules)
- [ ] **100% Route / Screen Coverage:** Every discovered page, route, or desktop/mobile window is tested for initial render, expected headings/content, and navigation transitions (including unknown/404 fallback where applicable).
- [ ] **100% Interactive Controls:** Every action button, navigation link, dropdown/select, checkbox/toggle, modal/dialog (open, confirm, cancel/close), and tab switch is tested for click/interaction and resulting DOM/widget/state changes.
- [ ] **100% Form & Validation Coverage:** Every form is tested for:
  - Valid submission (positive path & persistence/state update)
  - Empty required fields
  - Invalid formats (e.g., malformed email, non-numeric input, mismatched passwords)
  - Character and numeric boundaries (min/max length, `0` / negative / upper limits)
- [ ] **State & Edge Cases:** Every applicable view tests:
  - **Loading state** (spinner/disabled submit button while async action is in flight)
  - **Empty state** (zero items / fresh session placeholder)
  - **Error state** (HTTP `4xx`/`5xx`, offline/network failure via `page.route()` or mocked IPC/service error)
  - **Auth guard** (unauthenticated user redirected or blocked from protected routes/screens)
