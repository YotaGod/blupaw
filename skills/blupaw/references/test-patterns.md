# Playwright Test Patterns & Anti-Flaky Rules

Use this guide during **Step 3 (Test Generation)** and **Step 4 (Execution & Honest Reporting)** of the `blupaw` lifecycle.

---

## 1. Standard `playwright.config.ts` Template

Keep configuration concise, deterministic, and failure-observable:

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

## 2. Core User Flow Patterns (Positive Paths)

> **Reminder:** Replace every route, label, button name, and message below with the exact values verified in Step 2.

### A. Authentication / Login Flow
```ts
import { test, expect } from '@playwright/test';

test.describe('Authentication', () => {
  test('signs in with valid credentials and redirects to dashboard', async ({ page }) => {
    await page.goto('/login');

    await page.getByLabel('Email').fill('demo@example.com');
    await page.getByLabel('Password').fill('correct-password');
    await page.getByRole('button', { name: 'Sign in' }).click();

    await expect(page).toHaveURL(/\/dashboard/);
    await expect(page.getByRole('heading', { name: 'Dashboard' })).toBeVisible();
  });
});
```

### B. Form Submission & List Mutation Flow
```ts
import { test, expect } from '@playwright/test';

test('creates a new item and renders it in the list', async ({ page }) => {
  await page.goto('/tasks');

  const input = page.getByLabel('Task title');
  await input.fill('Write evidence-based E2E tests');
  await page.getByRole('button', { name: 'Add task' }).click();

  await expect(input).toHaveValue('');
  await expect(page.getByText('Write evidence-based E2E tests')).toBeVisible();
});
```

### C. Multi-Page Navigation Flow
```ts
import { test, expect } from '@playwright/test';

test('navigates between primary sections via header links', async ({ page }) => {
  await page.goto('/');

  await page.getByRole('link', { name: 'Tasks' }).click();
  await expect(page).toHaveURL(/\/tasks/);
  await expect(page.getByRole('heading', { name: 'Task Board' })).toBeVisible();
});
```

---

## 3. Negative Test & Error State Patterns

Every critical flow MUST pair its happy path with at least one negative/failure scenario.

### A. Client-Side Validation (Empty / Invalid Input)
```ts
test('shows validation error when submitting empty required fields', async ({ page }) => {
  await page.goto('/login');

  await page.getByRole('button', { name: 'Sign in' }).click();

  const alert = page.getByRole('alert');
  await expect(alert).toBeVisible();
  await expect(alert).toContainText('Email and password are required');
  await expect(page).toHaveURL(/\/login/);
});
```

### B. Authentication Failure / Invalid Credentials
```ts
test('rejects invalid credentials without navigating away', async ({ page }) => {
  await page.goto('/login');

  await page.getByLabel('Email').fill('demo@example.com');
  await page.getByLabel('Password').fill('wrong-password');
  await page.getByRole('button', { name: 'Sign in' }).click();

  await expect(page.getByRole('alert')).toHaveText('Invalid email or password.');
  await expect(page).toHaveURL(/\/login/);
});
```

### C. Network / API Error State (`page.route`)
Use `page.route()` to verify frontend error handling when an API returns `500` or `404` without mutating backend state:
```ts
test('displays error banner when API request fails', async ({ page }) => {
  await page.route('**/api/tasks', (route) =>
    route.fulfill({
      status: 500,
      contentType: 'application/json',
      body: JSON.stringify({ error: 'Internal Server Error' }),
    })
  );

  await page.goto('/tasks');
  await expect(page.getByRole('alert')).toContainText('Unable to load tasks');
});
```

### D. Protected Route Guard (Unauthenticated Redirect)
```ts
test('redirects unauthenticated visitor from protected page to login', async ({ page }) => {
  await page.goto('/tasks');
  await expect(page).toHaveURL(/\/(index\.html)?$/);
});
```

---

## 4. Anti-Flaky Engineering Rules

| Rule | Bad (Flaky) | Good (Deterministic) |
|---|---|---|
| **Never sleep** | `await page.waitForTimeout(2000);` | `await expect(page.getByRole('alert')).toBeVisible();` |
| **Use web-first assertions** | `expect(await el.isVisible()).toBe(true);` | `await expect(el).toBeVisible();` |
| **Wait for navigation via URL/UI** | `await btn.click(); expect(page.url()).toContain('/tasks');` | `await btn.click(); await expect(page).toHaveURL(/\/tasks/);` |
| **Await network when needed** | `await btn.click(); await page.waitForTimeout(500);` | `await Promise.all([page.waitForResponse('**/api/items'), btn.click()]);` |
| **Scope repeated items** | `page.getByRole('button', { name: 'Delete' }).first()` | `page.getByRole('listitem').filter({ hasText: 'My Task' }).getByRole('button', { name: 'Delete' })` |
| **Isolate test state** | Relying on item created in previous `test()` | Create/seed required state inside `beforeEach` or within the same `test()` |
| **Keep tests focused** | One 200-line test covering the entire app | One test per user journey or failure mode, grouped with `test.describe` |

---

## 5. Failure Inspection Commands

When a test fails during Step 4:
```bash
# Run with verbose list output and stop on first failure
npx playwright test --reporter=list --max-failures=1

# Re-run a single failing spec with trace always enabled
npx playwright test e2e/auth.spec.ts --trace=on

# Open HTML report / trace viewer (interactive environments)
npx playwright show-report
npx playwright show-trace test-results/<run-folder>/trace.zip
```
