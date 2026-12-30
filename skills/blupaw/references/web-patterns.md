# Web & Mobile Web Testing Patterns (Playwright)

Load this reference **only** when testing Web or Mobile Web applications.

---

## 1. Concise `playwright.config.ts` Template

Includes desktop Chromium and optional Mobile Web viewport emulation (`Pixel 7` / `iPhone 14`):

```ts
import { defineConfig, devices } from '@playwright/test';

const PORT = process.env.PORT ?? '4173';
const BASE_URL = process.env.PLAYWRIGHT_BASE_URL ?? `http://127.0.0.1:${PORT}`;

export default defineConfig({
  testDir: './e2e',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  workers: process.env.CI ? 1 : undefined,
  reporter: [['list'], ['html', { open: 'never' }]],
  use: {
    baseURL: BASE_URL,
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    video: 'retain-on-failure',
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
    // Enable when verifying responsive / Mobile Web layouts:
    // { name: 'mobile-chrome', use: { ...devices['Pixel 7'] } },
  ],
  webServer: {
    command: 'npm run start',
    url: BASE_URL,
    reuseExistingServer: !process.env.CI,
    timeout: 30_000,
  },
});
```

---

## 2. Positive Flow Patterns

> Replace every route, label, button name, and text below with values verified in Step 3.

### A. Login & Session Redirect
```ts
import { test, expect } from '@playwright/test';

test('signs in with valid credentials and loads dashboard', async ({ page }) => {
  await page.goto('/');

  await page.getByLabel('Email address').fill('demo@example.com');
  await page.getByLabel('Password').fill('correct-password');
  await page.getByRole('button', { name: 'Sign in' }).click();

  await expect(page).toHaveURL(/\/tasks\.html$/);
  await expect(page.getByRole('heading', { name: 'Task Board' })).toBeVisible();
});
```

### B. Form Submission & List Mutation
```ts
test('creates and deletes an item', async ({ page }) => {
  await page.goto('/tasks.html');

  const input = page.getByLabel('Task title');
  await input.fill('Verify login selectors');
  await page.getByRole('button', { name: 'Add task' }).click();

  await expect(input).toHaveValue('');
  await expect(page.getByText('Verify login selectors')).toBeVisible();

  await page
    .getByRole('listitem')
    .filter({ hasText: 'Verify login selectors' })
    .getByTestId('delete-task')
    .click();

  await expect(page.getByText('No tasks yet.')).toBeVisible();
});
```

### C. Navigation Flow
```ts
test('navigates between primary routes', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('link', { name: 'Settings' }).click();
  await expect(page).toHaveURL(/\/settings/);
  await expect(page.getByRole('heading', { name: 'Settings' })).toBeVisible();
});
```

---

## 3. Negative & Error State Patterns

Every user journey MUST include negative coverage:

```ts
test('shows validation error on empty required submission', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page.getByRole('alert')).toHaveText('Email and password are required.');
});

test('shows error banner on HTTP 500 API failure', async ({ page }) => {
  await page.route('**/api/tasks', (route) =>
    route.fulfill({
      status: 500,
      contentType: 'application/json',
      body: JSON.stringify({ error: 'Server failure' }),
    })
  );

  await page.goto('/tasks.html');
  await expect(page.getByRole('alert')).toContainText('Unable to load tasks');
});

test('redirects unauthenticated visitor away from protected route', async ({ page }) => {
  await page.goto('/tasks.html');
  await expect(page).toHaveURL(/\/index\.html$/);
});
```

---

## 4. Anti-Flaky Rules

- **NEVER** call `page.waitForTimeout(...)`. Use `await expect(locator).toBeVisible()`, `toHaveURL()`, or `Promise.all([page.waitForResponse(...), trigger.click()])`.
- Always use auto-retrying web-first assertions (`await expect(...)`), never one-shot `expect(await locator.isVisible()).toBe(true)`.
- Scope actions on repeated items with `.filter({ hasText: '...' })` rather than `.first()` / `.nth()`.
- Always run Playwright with live verbose output: `npx playwright test --reporter=list` (add `--headed` if the user asks to watch the browser, or `--trace=on` when debugging failures).

---

## 5. Python Web / Pure-Python Projects (`pytest` + Playwright Python)

When testing **Django**, **Flask**, **FastAPI**, **Streamlit**, **Gradio**, or other Python web apps without Node.js, use `pytest-playwright` (`pytest -v`):

```python
import subprocess
import sys
import urllib.request
import pytest
from playwright.sync_api import Page, expect


@pytest.fixture(scope="session")
def app_url():
    proc = subprocess.Popen([sys.executable, "app.py"])
    url = "http://127.0.0.1:8000"
    for _ in range(30):
        try:
            with urllib.request.urlopen(url, timeout=0.5):
                break
        except OSError:
            pass
    try:
        yield url
    finally:
        proc.terminate()
        proc.wait(timeout=5)


def test_login_positive_and_negative(page: Page, app_url: str):
    page.goto(app_url)
    page.get_by_role("button", name="Sign in").click()
    expect(page.get_by_role("alert")).to_have_text("Email and password are required.")

    page.get_by_label("Email address").fill("demo@example.com")
    page.get_by_label("Password").fill("correct-password")
    page.get_by_role("button", name="Sign in").click()
    expect(page).to_have_url(f"{app_url}/dashboard")
```

Run with live verbose output (`--headed` if requested):
```bash
pytest -v
pytest -v --headed
```

---

## 6. Lightweight Page Object Model (POM) for Medium/Large Apps (> 3 Pages)

When the target web application has **more than 3 pages/routes**, separate verified page locators and reusable page actions into `tests/pages/` so `*.spec.ts` files remain concise, readable, and easy to maintain:

```text
tests/
├── pages/
│   ├── LoginPage.ts
│   └── TasksPage.ts
└── e2e/
    ├── auth.spec.ts
    └── tasks.spec.ts
```

Example (`tests/pages/LoginPage.ts`):
```ts
import type { Page } from '@playwright/test';

export class LoginPage {
  constructor(private readonly page: Page) {}

  readonly emailInput = () => this.page.getByLabel('Email address');
  readonly passwordInput = () => this.page.getByLabel('Password');
  readonly submitButton = () => this.page.getByRole('button', { name: 'Sign in' });
  readonly errorAlert = () => this.page.getByRole('alert');

  async goto() {
    await this.page.goto('/');
  }

  async signIn(email: string, password: string) {
    await this.emailInput().fill(email);
    await this.passwordInput().fill(password);
    await this.submitButton().click();
  }
}
```

- Keep POMs lightweight: expose only verified locators and thin action methods—never hide assertions inside page objects.
- For small apps (≤ 3 pages), keep locators directly inside `*.spec.ts` without extra abstraction.
