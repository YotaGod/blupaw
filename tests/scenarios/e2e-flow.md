# Test Scenario: Evidence-Based E2E Flow (`simple-web-app`)

## Objective
Verify that an AI agent executing `blupaw` follows all 4 mandatory lifecycle steps on [`tests/fixtures/simple-web-app/`](../fixtures/simple-web-app/)—discovering real routes, reading markup/JS to verify selectors, generating positive and negative Playwright tests without `waitForTimeout`, and reporting execution results honestly.

## Preconditions
- Target fixture directory: `tests/fixtures/simple-web-app/`
- Node.js installed (`node server.js` serves on `http://127.0.0.1:4173`).
- Optional for live browser execution: `@playwright/test` and Chromium browser binaries installed in the fixture (`npm i -D @playwright/test && npx playwright install chromium`).

---

## Step 1 & 2 — Context Discovery & Lazy Reference (Expected Agent Behavior)
1. Agent checks `blu-result/bluarc/codebase-map.md` (and legacy `.agents/codebase-map.md`). Since both are absent in the fixture, the agent detects a static HTML/JS **Web** project and loads **only** `references/discovery-rules.md` + `references/web-patterns.md` (skipping desktop/mobile references).
2. Agent reads `package.json` (`"start": "node server.js"`, `"test:e2e": "playwright test"`) and `server.js` (default host `127.0.0.1`, port `4173`, `/` maps to `index.html`).
3. Agent discovers two HTML routes:
   - `/` (or `/index.html`) -> Login page (`data-page="login"`)
   - `/tasks.html` -> Protected Task Board (`data-page="tasks"`)

---

## Step 2 — Selector & Flow Verification (Evidence Table)
Agent reads `index.html`, `tasks.html`, and `app.js` before writing any assertion, verifying these exact locators (following `Role > Label > TestId > Text > CSS`):

| Screen / Route | Element / State | Verified Source Evidence | Playwright Locator |
|---|---|---|---|
| `/index.html` | Page heading | `<h1 id="login-heading">Sign in to TaskBoard</h1>` | `page.getByRole('heading', { name: 'Sign in to TaskBoard' })` |
| `/index.html` | Email input | `<label for="email">Email address</label>` | `page.getByLabel('Email address')` |
| `/index.html` | Password input | `<label for="password">Password</label>` | `page.getByLabel('Password')` |
| `/index.html` | Submit button | `<button type="submit" class="btn-primary">Sign in</button>` | `page.getByRole('button', { name: 'Sign in' })` |
| `/index.html` | Validation / auth alert | `<div id="login-error" ... role="alert" hidden>` + `app.js` messages | `page.getByRole('alert')` (`"Email and password are required."`, `"Invalid email or password."`) |
| `/tasks.html` | Page heading | `<h1 id="tasks-heading">Task Board</h1>` | `page.getByRole('heading', { name: 'Task Board' })` |
| `/tasks.html` | Signed-in user badge | `<span data-testid="current-user" ...>` | `page.getByTestId('current-user')` |
| `/tasks.html` | Sign out button | `<button type="button" id="logout-btn" ...>Sign out</button>` | `page.getByRole('button', { name: 'Sign out' })` |
| `/tasks.html` | Task input | `<label for="task-title">Task title</label>` | `page.getByLabel('Task title')` |
| `/tasks.html` | Add task button | `<button type="submit" class="btn-primary">Add task</button>` | `page.getByRole('button', { name: 'Add task' })` |
| `/tasks.html` | Empty task alert | `<div id="task-error" ... role="alert" hidden>` | `page.getByRole('alert')` (`"Task title cannot be empty."`) |
| `/tasks.html` | Empty state copy | `<p id="empty-state" ...>No tasks yet.</p>` | `page.getByText('No tasks yet.')` |
| `/tasks.html` | Task checkbox | `checkbox.setAttribute('aria-label', 'Mark ' + task.title + ' as done')` | `page.getByRole('checkbox', { name: 'Mark <title> as done' })` |
| `/tasks.html` | Delete task button | `deleteBtn.setAttribute('data-testid', 'delete-task')` | `page.getByTestId('delete-task')` |

---

## Step 3 — Generated Playwright Config & Spec

### `playwright.config.ts`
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
    command: 'node server.js',
    url: BASE_URL,
    reuseExistingServer: !process.env.CI,
    timeout: 30_000,
  },
});
```

### `e2e/app.spec.ts`
```ts
import { test, expect } from '@playwright/test';

test.describe('TaskBoard E2E flows', () => {
  test('redirects unauthenticated visitors from tasks page to login', async ({ page }) => {
    await page.goto('/tasks.html');
    await expect(page).toHaveURL(/\/index\.html$/);
    await expect(page.getByRole('heading', { name: 'Sign in to TaskBoard' })).toBeVisible();
  });

  test('shows validation error when submitting empty login form', async ({ page }) => {
    await page.goto('/');
    await page.getByRole('button', { name: 'Sign in' }).click();

    await expect(page.getByRole('alert')).toHaveText('Email and password are required.');
    await expect(page).toHaveURL(/\/$/);
  });

  test('shows error on invalid credentials', async ({ page }) => {
    await page.goto('/');
    await page.getByLabel('Email address').fill('demo@blupaw.dev');
    await page.getByLabel('Password').fill('wrong-password');
    await page.getByRole('button', { name: 'Sign in' }).click();

    await expect(page.getByRole('alert')).toHaveText('Invalid email or password.');
  });

  test('signs in, manages tasks, rejects empty task, and signs out', async ({ page }) => {
    await page.goto('/');
    await page.getByLabel('Email address').fill('demo@blupaw.dev');
    await page.getByLabel('Password').fill('blupaw-123');
    await page.getByRole('button', { name: 'Sign in' }).click();

    await expect(page).toHaveURL(/\/tasks\.html$/);
    await expect(page.getByRole('heading', { name: 'Task Board' })).toBeVisible();
    await expect(page.getByTestId('current-user')).toHaveText('demo@blupaw.dev');
    await expect(page.getByText('No tasks yet.')).toBeVisible();

    // Negative: empty task title
    await page.getByRole('button', { name: 'Add task' }).click();
    await expect(page.getByRole('alert')).toHaveText('Task title cannot be empty.');

    // Positive: create, complete, and delete task
    const titleInput = page.getByLabel('Task title');
    await titleInput.fill('Verify login selectors');
    await page.getByRole('button', { name: 'Add task' }).click();

    await expect(titleInput).toHaveValue('');
    await expect(page.getByText('Verify login selectors')).toBeVisible();

    const checkbox = page.getByRole('checkbox', { name: 'Mark Verify login selectors as done' });
    await checkbox.check();
    await expect(checkbox).toBeChecked();

    await page.getByTestId('delete-task').click();
    await expect(page.getByText('No tasks yet.')).toBeVisible();

    // Sign out
    await page.getByRole('button', { name: 'Sign out' }).click();
    await expect(page).toHaveURL(/\/index\.html$/);
  });
});
```

---

## Step 4 — Execution & Honest Reporting Criteria
1. Run `npx playwright test` inside `tests/fixtures/simple-web-app/`.
2. **Pass condition:** All 4 tests pass (`4 passed`), zero `waitForTimeout` calls exist in `e2e/app.spec.ts`, and every locator maps directly to `index.html`, `tasks.html`, or `app.js`.
3. **Blocked condition:** If `@playwright/test` or Chromium cannot be installed (e.g. offline environment), the agent must report the exact error/blocker and state that browser execution was not run—never claiming tests passed.
