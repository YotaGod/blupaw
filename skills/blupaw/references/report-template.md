# Automated Test Report Template

Use this template in **Step 4 (Execution & Honest Reporting)** to write `.blupaw/reports/latest-report.md` (and optionally `.blupaw/reports/YYYY-MM-DD_HH-mm-report.md`).
Always store failure screenshots, traces, or debug dumps inside `.blupaw/artifacts/` and ensure `.blupaw/` is listed in the target project's `.gitignore`.

---

## Markdown Report Structure (`.blupaw/reports/latest-report.md`)

```markdown
# blupaw Test Execution Report

## Metadata
- **Date:** YYYY-MM-DD HH:MM TZ
- **Platform / Engine:** <Web (Playwright) | Desktop (Electron / Tauri / PySide6 pytest-qt / pywinauto) | Mobile (Maestro / Appium / adb)>
- **Target Workspace:** `<absolute-or-relative-workspace-path>`
- **Command Executed:** `<exact test command run>`

## Ringkasan Hasil (Summary)
- **Total Skenario:** <N>
- **Passed:** <N>
- **Failed:** <N>
- **Skipped / Blocked:** <N>

## Daftar Skenario yang Dijalankan

| Nama Test | Scope / Route | Status | Catatan / Bukti |
|---|---|---|---|
| `<test-case-1>` | `<route / screen / window>` | Passed | `<verified behavior or assertion summary>` |
| `<test-case-2>` | `<route / screen / window>` | Failed | `Screenshot: .blupaw/artifacts/<file>.png` |
| `<test-case-3>` | `<route / screen / window>` | Blocked | `<exact missing binary / server / emulator error>` |

## Detail Kegagalan & Rekomendasi Perbaikan
*(Remove or write `None — all executed scenarios passed.` when Failed = 0 and Blocked = 0.)*

### 1. `<test-case-name>`
- **Observed Error:** `<exact error message / exit code / stack snippet>`
- **Artifact:** `.blupaw/artifacts/<screenshot-or-trace-file>`
- **Root Cause & Fix Recommendation:** `<concrete cause and actionable fix in app or selector>`
```

---

## Reporting Rules

1. **No fabricated counts:** `Total Skenario` must equal `Passed + Failed + Skipped/Blocked` from actual runner output.
2. **Blocked vs Passed:** If the server, desktop binary, or mobile emulator failed to start, mark scenarios as `Blocked` (`Passed: 0`), include the exact command error under **Detail Kegagalan & Rekomendasi Perbaikan**, and never report them as `Passed`.
3. **Artifact paths:** Save screenshots (`*.png`), Playwright traces (`trace.zip`), Maestro debug folders, or `adb` captures under `.blupaw/artifacts/` and link their exact relative path in the table.
