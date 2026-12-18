# Desktop Testing Patterns (Electron & Tauri)

Load this reference **only** when testing Desktop applications built with **Electron** or **Tauri (WebView2 / WKWebView / WebKitGTK)**.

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

## 3. Desktop Anti-Flaky & Process Hygiene Rules

- Always ensure `electronApp.close()` or spawned Tauri processes terminate inside `afterEach` / `finally` so orphan processes do not lock binaries or ports.
- **NEVER** use `waitForTimeout`; use `firstWindow()`, `waitForLoadState('domcontentloaded')`, and `await expect(locator).toBeVisible()`.
- For Electron builds that require a compile step (`npm run build`), verify the compiled `main` file exists before launching `npx playwright test`; if build or GUI display (`DISPLAY` / headless environment) is missing, report the exact failure honestly.
