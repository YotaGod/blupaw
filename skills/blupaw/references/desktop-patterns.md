# Desktop Testing Patterns (Electron, Tauri, Python Qt & Native Desktop)

Load this reference **only** when testing Desktop applications built with **Electron**, **Tauri**, **Python Qt (`PySide6` / `PyQt6`)**, or **Native Desktop (Tkinter / Win32 via `pywinauto`)**.

---

## 1. Electron Testing via Playwright (`_electron.launch()`)

Playwright supports Electron natively via `_electron` from `@playwright/test`.

### A. Launch & Teardown Helper Pattern
Verify the built main entry path from `package.json` (`"main"`) before writing the launch call:

```ts
import { test, expect, _electron as electron, type ElectronApplication, type Page } from '@playwright/test';
import path from 'node:path';

let electronApp: ElectronApplication;
let window: Page;

test.beforeEach(async () => {
  electronApp = await electron.launch({
    args: [path.resolve(__dirname, '../dist/main.js')],
    env: {
      ...process.env,
      NODE_ENV: 'test',
    },
  });
  window = await electronApp.firstWindow();
  await window.waitForLoadState('domcontentloaded');
});

test.afterEach(async ({}, testInfo) => {
  if (testInfo.status !== testInfo.expectedStatus && window) {
    await window.screenshot({ path: testInfo.outputPath('failure.png') });
  }
  await electronApp?.close();
});
```

### B. Electron Positive & Negative Patterns
```ts
test('renders main window title and saves settings', async () => {
  await expect(window.getByRole('heading', { name: 'Workspace Settings' })).toBeVisible();

  await window.getByLabel('Project name').fill('blupaw-desktop');
  await window.getByRole('button', { name: 'Save' }).click();

  await expect(window.getByText('Settings saved')).toBeVisible();
});

test('shows validation alert when saving empty required field', async () => {
  await window.getByLabel('Project name').fill('');
  await window.getByRole('button', { name: 'Save' }).click();

  await expect(window.getByRole('alert')).toHaveText('Project name is required.');
});

test('verifies main-process app state via evaluate', async () => {
  const isPackaged = await electronApp.evaluate(({ app }) => app.isPackaged);
  expect(typeof isPackaged).toBe('boolean');
});
```

### C. Mocking Native Electron Dialogs (Deterministic CI)
Avoid hanging on OS file pickers by stubbing `dialog` in the main process:
```ts
await electronApp.evaluate(({ dialog }) => {
  dialog.showOpenDialog = async () => ({
    canceled: false,
    filePaths: ['/tmp/sample-project'],
  });
});
```

---

## 2. Tauri / WebView2 Testing via CDP Connection

Tauri v1/v2 renders its UI in the OS WebView (`WebView2` on Windows, `WKWebView` on macOS, `WebKitGTK` on Linux).

### Approach A: Live Tauri Binary over Chrome DevTools Protocol (Windows WebView2)
1. Start the Tauri app with remote debugging enabled on a dedicated port:
   ```powershell
   $env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = "--remote-debugging-port=9222"
   .\src-tauri\target\debug\my-tauri-app.exe
   ```
2. Connect Playwright to the live WebView2 page via `chromium.connectOverCDP`:
   ```ts
   import { test, expect, chromium } from '@playwright/test';

   test('verifies live Tauri desktop UI over CDP', async () => {
     const browser = await chromium.connectOverCDP('http://127.0.0.1:9222');
     try {
       const context = browser.contexts()[0];
       const page = context.pages()[0];
       await page.waitForLoadState('domcontentloaded');

       await expect(page.getByRole('heading', { name: 'Dashboard' })).toBeVisible();
       await page.getByRole('button', { name: 'Check status' }).click();
       await expect(page.getByTestId('status-badge')).toBeVisible();
     } finally {
       await browser.close();
     }
   });
   ```

### Approach B: Tauri Frontend Dev Server Fallback (Linux / macOS / UI-Only Checks)
When `WKWebView` / `WebKitGTK` lacks CDP support or Rust compilation is unavailable in the environment:
- Inspect `src-tauri/tauri.conf.json` (`build.devUrl`) and run standard Playwright tests against the frontend dev server, mocking `window.__TAURI_INTERNALS__` / IPC calls via `page.addInitScript()` **only** when testing UI rendering.
- **Honest Reporting Rule:** Clearly state in your report whether tests ran against the **compiled Tauri binary (CDP)** or **frontend-only dev server**—never present frontend-only runs as full native Rust/IPC verification.

---

## 3. Python Qt (PySide6 / PyQt6) via `pytest-qt` (`qtbot`)

Use **`pytest-qt`** (`qtbot` fixture) for unit-to-E2E GUI testing of `PySide6` or `PyQt6` widgets, dialogs, and `QMainWindow` flows without OS window-focus flakiness.

### A. Widget Registration & Verified Lookup (`objectName` / Actual Text)
Always register top-level widgets with `qtbot.addWidget(window)` so `pytest-qt` closes and cleans them up after each test:

```python
import pytest
from PySide6.QtCore import Qt
from PySide6.QtWidgets import QLabel, QLineEdit, QPushButton
from app.main_window import LoginWindow  # Verified entry class


def test_login_success_emits_signal_and_updates_status(qtbot):
    window = LoginWindow()
    qtbot.addWidget(window)
    window.show()

    # Locate widgets strictly by verified objectName from source
    email_input = window.findChild(QLineEdit, "email_input")
    password_input = window.findChild(QLineEdit, "password_input")
    submit_btn = window.findChild(QPushButton, "sign_in_button")
    status_label = window.findChild(QLabel, "status_label")

    assert email_input is not None
    assert password_input is not None
    assert submit_btn is not None and submit_btn.text() == "Sign in"

    qtbot.keyClicks(email_input, "demo@blupaw.dev")
    qtbot.keyClicks(password_input, "blupaw-123")

    with qtbot.waitSignal(window.authenticated, timeout=2000) as blocker:
        qtbot.mouseClick(submit_btn, Qt.MouseButton.LeftButton)

    assert blocker.args == ["demo@blupaw.dev"]
    assert status_label.text() == "Signed in"
```

### B. Negative Flow & Signal Assertion (`pytest-qt`)
```python
def test_empty_credentials_shows_validation_error(qtbot):
    window = LoginWindow()
    qtbot.addWidget(window)
    window.show()

    submit_btn = window.findChild(QPushButton, "sign_in_button")
    error_label = window.findChild(QLabel, "error_label")

    with qtbot.assertNotEmitted(window.authenticated):
        qtbot.mouseClick(submit_btn, Qt.MouseButton.LeftButton)

    qtbot.waitUntil(lambda: error_label.isVisible(), timeout=2000)
    assert error_label.text() == "Email and password are required."
```

*(For `PyQt6`, replace `PySide6` imports with `PyQt6` and ensure `PYTEST_QT_API=pyqt6` or `pytest.ini` `qt_api = pyqt6` matches the project dependency.)*

### C. Running `pytest-qt` (Live Verbose Output)
```bash
# Standard run (verbose per-test output)
pytest -v

# Headless Linux CI (when no X11/Wayland display server is available)
QT_QPA_PLATFORM=offscreen pytest -v
```

---

## 4. General Native Desktop (Fallback) via `pywinauto`

When testing **Tkinter**, **CustomTkinter**, **.NET (WPF / WinUI / Avalonia)**, **Flutter Windows Desktop**, or packaged Windows executables where Playwright and `pytest-qt` do not apply, use **`pywinauto`** with the Windows UI Automation (`uia`) backend (`auto_id` maps to XAML `x:Name` / `AutomationProperties.AutomationId` or Flutter `Semantics`).

### A. Launch, Verified Control Lookup & Cleanup
Verify window titles, `auto_id`, or button text directly from the Python/UI source before writing selectors:

```python
import pytest
from pywinauto.application import Application


def test_tkinter_login_positive_and_negative():
    app = Application(backend="uia").start("python app.py")
    try:
        win = app.window(title="TaskBoard")
        win.wait("visible", timeout=5)

        # Negative path: submit empty form
        win.child_window(title="Sign in", control_type="Button").invoke()
        error_text = win.child_window(title="Email and password are required.", control_type="Text")
        error_text.wait("visible", timeout=3)

        # Positive path: type credentials and submit
        email_box = win.child_window(auto_id="email_input", control_type="Edit")
        email_box.set_edit_text("demo@blupaw.dev")
        win.child_window(title="Sign in", control_type="Button").invoke()

        win.child_window(title="Task Board", control_type="Text").wait("visible", timeout=5)
    finally:
        app.kill()
```

### B. `pywinauto` Honest Reporting Constraints
- `pywinauto` requires **Windows** with an active interactive desktop session (it cannot drive UIA controls on Linux/macOS or locked/headless Windows sessions).
- If running outside Windows or in a non-interactive session, report that `pywinauto` execution is blocked by OS/session constraints and never report tests as passing.

---

## 5. Desktop Anti-Flaky & Process Hygiene Rules

- Always ensure `electronApp.close()`, `qtbot.addWidget(...)`, `app.kill()` (`pywinauto`), or spawned Tauri processes terminate inside `afterEach` / `finally` so orphan processes do not lock binaries or ports.
- **NEVER** use `waitForTimeout` or `time.sleep(...)`; use `firstWindow()`, `waitForLoadState('domcontentloaded')`, `await expect(locator).toBeVisible()`, `qtbot.waitSignal(...)` / `qtbot.waitUntil(...)`, or `win.wait("visible")`.
- For Electron/Tauri Playwright runs, always execute with `npx playwright test --reporter=list` (add `--headed` if requested by the user); for `pytest-qt` / `pywinauto`, always execute with `pytest -v`.
- For Electron builds that require a compile step (`npm run build`), verify the compiled `main` file exists before launching `npx playwright test --reporter=list`; if build, `pytest-qt`, `pywinauto`, or GUI display (`DISPLAY` / interactive Windows session) is missing, report the exact failure honestly.
