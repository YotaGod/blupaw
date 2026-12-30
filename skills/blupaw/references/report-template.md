# Automated Test Report Template

Use this template in **Step 4 (Execution & Honest Reporting)** to write `blu-result/blupaw/reports/run test (X).md`.

### Sequential Numbering Rule (`X`)
Before writing the report, ensure `blu-result/` exists at the target project root (create it if missing) and inspect `blu-result/blupaw/reports/`:
1. List all existing files matching `run test (N).md`.
2. Take the highest integer `N` and set `X = N + 1`.
3. If `blu-result/blupaw/reports/` does not exist or contains no matching files yet, start at `X = 1` (`run test (1).md`).

Always store failure screenshots, traces, or debug dumps inside `blu-result/blupaw/artifacts/` and ensure `blu-result/` is listed in the target project's `.gitignore`.

---

## Markdown Report Structure (`blu-result/blupaw/reports/run test (X).md`)

```markdown
# blupaw Test Execution Report

## Metadata
- **Date:** YYYY-MM-DD HH:MM TZ
- **Platform / Engine:** <Web (Playwright) | Desktop (Electron / Tauri / PySide6 pytest-qt / pywinauto) | Mobile (Maestro / Appium / adb)>
- **Target Workspace:** `<absolute-or-relative-workspace-path>`
- **Coverage Mode:** `<exhaustive (default) | smoke>`
- **Command Executed:** `<exact test command run>`

## Ringkasan Hasil (Summary)
- **Total Skenario:** <N>
- **Passed:** <N>
- **Failed:** <N>
- **Skipped / Blocked:** <N>

## Coverage Summary
| Inventory Category | Tested | Total Discovered | Coverage (%) | Notes |
|---|---|---|---|---|
| **Routes / Screens / Windows** | `<N>` | `<Total>` | `<XX%>` | `<e.g. All routes rendered & navigated>` |
| **Forms & Validations** | `<N>` | `<Total>` | `<XX%>` | `<e.g. Positive, empty, format, boundary>` |
| **Interactive Controls (Buttons, Links, Modals, Tabs, Dropdowns, Checkboxes)** | `<N>` | `<Total>` | `<XX%>` | `<e.g. All controls clicked & state verified>` |
| **Edge Cases (Loading, Empty, Error, Auth Guard)** | `<N>` | `<Total>` | `<XX%>` | `<e.g. Covered or exact gap noted>` |

## Daftar Skenario yang Dijalankan

| ID | Nama Test | Scope / Route | Status | Severity | Catatan / Bukti |
|---|---|---|---|---|---|
| `UI-01` | `<test-case-1>` | `<route / screen / window>` | Passed | — | `<verified behavior or assertion summary>` |
| `UI-02` | `<test-case-2>` | `<route / screen / window>` | Failed | `High` | `Screenshot: blu-result/blupaw/artifacts/<file>.png` |
| `UI-03` | `<test-case-3>` | `<route / screen / window>` | Blocked | `Critical` | `<exact missing binary / server / emulator error>` |

## Detail Kegagalan & Rekomendasi Perbaikan
*(Remove or write `None — all executed scenarios passed.` when Failed = 0 and Blocked = 0.)*

### 1. `[UI-02]` `<test-case-name>` (`Severity: High`)
- **Observed Error:** `<exact error message / exit code / stack snippet>`
- **Artifact:** `blu-result/blupaw/artifacts/<screenshot-or-trace-file>`
- **Root Cause & Fix Recommendation:** `<concrete cause and actionable fix in app or selector>`
```

---

## Severity Guide

| Severity | Criteria |
|---|---|
| `Critical` | Auth/access-control bypass, data loss/crash, or blocker preventing core app launch |
| `High` | Broken primary user journey, broken form submission, or core feature failure |
| `Medium` | Validation edge-case gap, non-blocking state bug, or degraded secondary flow |
| `Low` | Minor UI alignment, copy, or cosmetic issue |

## Reporting Rules

1. **No fabricated counts:** `Total Skenario` must equal `Passed + Failed + Skipped/Blocked` from actual runner output.
2. **Blocked vs Passed:** If the server, desktop binary, or mobile emulator failed to start, mark scenarios as `Blocked` (`Passed: 0`), include the exact command error under **Detail Kegagalan & Rekomendasi Perbaikan**, and never report them as `Passed`.
3. **Artifact paths:** Save screenshots (`*.png`), Playwright traces (`trace.zip`), Maestro debug folders, or `adb` captures under `blu-result/blupaw/artifacts/` and link their exact relative path in the table.
4. **Honest Coverage `%`:** Calculate `Coverage (%)` strictly from the verified Inventory Matrix (`Tested / Total Discovered * 100`). If tests were `Blocked` or only `smoke` mode was requested, report actual tested counts (`0%` if blocked before running) rather than `100%`.
