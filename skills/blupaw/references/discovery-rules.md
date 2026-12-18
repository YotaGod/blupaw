# Discovery Rules & Selector Verification

Use this guide during **Step 1 (Context & Route Discovery)** and **Step 2 (Selector & Flow Verification)** of the `blupaw` lifecycle.

---

## 1. Context Discovery Priority

Always follow this order to avoid redundant file scanning:

1. **Read `.agents/codebase-map.md` first** (if present from `bluarc` or architectural mapping):
   - Extract route tables, page components, layout wrappers, API endpoints, and dev/start scripts.
   - Only read the specific page/component files needed for the requested test scope.
2. **Inspect `package.json` and existing test config:**
   - Check `scripts` (`dev`, `start`, `preview`, `test:e2e`) to determine how the server starts and which port it listens on.
   - Check for existing `playwright.config.ts` / `playwright.config.js`, `next.config.*`, `vite.config.*`, `nuxt.config.*`.
3. **Scan routes/pages by framework** (when `.agents/codebase-map.md` is absent):
   - Use targeted file search (`find` / `rg` / `Get-ChildItem`) inside `app/`, `src/`, `pages/`, or `public/`—never read `node_modules/`, `.next/`, `dist/`, or `build/`.

---

## 2. Framework Route Discovery Map

| Framework | Where Routes Live | Route Resolution Rules |
|---|---|---|
| **Next.js (App Router)** | `app/**/page.{tsx,jsx,ts,js}` or `src/app/**/page.{tsx,jsx,ts,js}` | Folder path = URL path. `(group)` folders are omitted from URL; `[id]` is a dynamic segment; `layout.*` holds shared nav/links. |
| **Next.js (Pages Router)** | `pages/**/*.{tsx,jsx,ts,js}` or `src/pages/**/*.{tsx,jsx,ts,js}` | File path = URL path (`index.tsx` -> `/`, `login.tsx` -> `/login`). Ignore `pages/_app.*`, `pages/_document.*`, `pages/api/**`. |
| **React Router (v6/v7)** | `src/App.*`, `src/routes/**`, `src/router.*` | Search for `createBrowserRouter`, `<Routes>`, `<Route path="...">`, and `Link to="..."` / `navigate("...")`. |
| **Vue / Nuxt** | Vue: `src/router/index.{ts,js}`, `src/views/**/*.vue`<br>Nuxt: `pages/**/*.vue` | Inspect `routes: [{ path, component }]` in Vue Router; file-system routing in Nuxt `pages/`. |
| **Static HTML / Vanilla JS** | `*.html`, `public/**/*.html`, `src/**/*.html` | Entry is `index.html`. Check `<a href="...">`, `<form action="...">`, `window.location.href = ...`, and hash routes (`#/...`). |

### What to Record Per Discovered Route
- **URL path** (e.g. `/`, `/login`, `/tasks`)
- **Source file(s)** (page file + imported form/nav/modal components)
- **Auth/precondition requirement** (public vs. requires session/cookie/`localStorage` token)
- **Interactive elements & state transitions** (form inputs, submit buttons, validation errors, redirect targets, API calls)

---

## 3. Playwright Selector Stability Priority

Choose locators strictly in this order of stability (**Role > Label > TestId > Text > CSS**):

| Priority | Locator | When to Use | Example |
|---|---|---|---|
| **1 (Best)** | `page.getByRole(...)` | Buttons, links, headings, checkboxes, textboxes, alerts, dialogs, navigation landmarks | `page.getByRole('button', { name: 'Sign in' })`<br>`page.getByRole('heading', { name: 'Tasks' })`<br>`page.getByRole('alert')` |
| **2** | `page.getByLabel(...)` | Form inputs, selects, and textareas bound via `<label for>` or `aria-label` | `page.getByLabel('Email address')`<br>`page.getByLabel('Password')` |
| **3** | `page.getByTestId(...)` | Repeated cards, dynamic rows, icon-only buttons, or elements without unique accessible names | `page.getByTestId('task-item-1')`<br>`page.getByTestId('delete-task-btn')` |
| **4** | `page.getByText(...)` | Non-interactive status text, empty states, or confirmation messages | `page.getByText('No tasks yet.')` |
| **5 (Last Resort)** | `page.locator(...)` (CSS) | Only when no semantic role, label, `data-testid`, or unique text exists (prefer stable attributes like `[name="..."]`) | `page.locator('form[data-form="login"] input[name="email"]')` |

### Secondary Accessible Locators
- `page.getByPlaceholder(...)`: Acceptable if an input genuinely has a `placeholder` and no `<label>` (verify in source first).
- `page.getByAltText(...)`: Use for meaningful `<img>` elements where `alt="..."` is verified in markup.

### Selector Anti-Patterns (Forbidden)
- **Invented selectors:** Writing `getByTestId('submit-btn')` or `getByRole('button', { name: 'Login' })` without verifying the exact `data-testid` or button text (`"Sign in"` vs `"Login"`) in the component file.
- **Positional / structural chains:** `div > div:nth-child(3) > button`, `xpath=//div[2]/span`.
- **Generated utility / hashed classes:** `.css-1x9abc`, `.btn_primary_8f2a`.

---

## 4. Source Verification Checklist (Before Writing Any Test)

Before authoring assertions for a flow, confirm every item directly in the source files:
- [ ] Exact route path verified in router or file system.
- [ ] Exact `<title>`, `<h1>`/`<h2>` heading text, or landmark role verified.
- [ ] Exact `<label>`, `aria-label`, `placeholder`, or `name` attribute for every form field verified.
- [ ] Exact button text or `aria-label` verified.
- [ ] Exact client-side validation messages and server error rendering (`role="alert"`, error container class/testid) verified.
- [ ] Exact post-action outcome verified (URL redirect, DOM element added/removed, storage/cookie updated).
