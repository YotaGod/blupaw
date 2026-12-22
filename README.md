# blupaw — Multi-Platform Evidence-Based UI Testing Skill

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**blupaw** is an open-standard AI Agent Skill for generating and running **evidence-based end-to-end UI tests** across **Web**, **Desktop (Electron / Tauri)**, and **Mobile (Android / iOS / React Native / Flutter)** derived strictly from actual routes, screens, and components.

> **Ringkasan (ID):** `blupaw` adalah AI Agent Skill lintas platform (**Web, Desktop Electron/Tauri, dan Mobile Android/iOS**) untuk membuat dan menjalankan tes E2E berbasis bukti nyata dari source code dengan pola hemat token (*Lazy Reference*), tanpa mengarang selector atau mengklaim hasil tes palsu.

---

## Supported Platforms & Engines

| Platform | Target Frameworks | Default Test Engine | Reference Loaded |
|---|---|---|---|
| **Web & Mobile Web** | Next.js, React Router, Vue/Nuxt, SvelteKit, Static HTML | Playwright (`npx playwright test`) | `references/web-patterns.md` |
| **Desktop** | Electron, Tauri, PySide6 / PyQt6, Tkinter / Native Windows | Playwright (`_electron` / CDP), `pytest-qt`, `pywinauto` | `references/desktop-patterns.md` |
| **Mobile** | Android, iOS, React Native / Expo, Flutter | Maestro YAML (Appium & `adb` fallback) | `references/mobile-patterns.md` |

---

## How `blupaw` Works (Lazy Reference Lifecycle)

To prevent context bloat and hallucinated tests, `blupaw` enforces 4 steps:

1. **Platform & Context Discovery** — Detects the platform from manifests (`package.json`, `tauri.conf.json`, `pubspec.yaml`, `AndroidManifest.xml`, `*.xcodeproj`) and reads `blu-result/bluarc/codebase-map.md` first (falling back to `.agents/codebase-map.md` when `bluarc` is available).
2. **Load ONLY Relevant Platform Reference** — Reads `references/discovery-rules.md` plus **only one** matching platform reference (`web-patterns.md`, `desktop-patterns.md`, or `mobile-patterns.md`).
3. **Evidence-Based Test Generation** — Inspects target pages/screens/components to verify actual locators (`getByRole`, `getByLabel`, `getByTestId`, `testID`, `Semantics`, `resource-id`, `accessibilityIdentifier`) and writes positive + negative test flows without `waitForTimeout`.
4. **Execution & Honest Reporting** — Runs the platform test runner, ensures `blu-result/` exists in the target project root, saves a sequentially numbered Markdown report to `blu-result/blupaw/reports/run test (X).md` (via `references/report-template.md`) and failure screenshots/traces to `blu-result/blupaw/artifacts/`, and safely ensures `blu-result/` is added to `.gitignore` so test artifacts never leak to GitHub.

---

## Automated Reporting & `.gitignore` Safety

After every test run, `blupaw` ensures `blu-result/` exists, inspects `blu-result/blupaw/reports/`, finds the highest existing `run test (N).md`, and writes the next sequential report (`N + 1`, starting at `1` when empty) into `blu-result/blupaw/`:
- `blu-result/blupaw/reports/run test (X).md` — Markdown summary with metadata, pass/fail/blocked counts, Coverage Summary `%`, executed scenarios table, and failure recommendations.
- `blu-result/blupaw/artifacts/` — Screenshots, Playwright traces (`trace.zip`), Maestro debug captures, or `adb` UI dumps on failure.

Before or during artifact creation, `blupaw` checks the target repository's `.gitignore` and **safely appends `blu-result/`** (without overwriting existing rules) so local reports and screenshots are never pushed to GitHub.

---

## Quick Installation

### Linux / macOS (`install.sh`)

```bash
curl -fsSL https://raw.githubusercontent.com/YotaGod/blupaw/main/scripts/install.sh | bash
```

With options:
```bash
curl -fsSL https://raw.githubusercontent.com/YotaGod/blupaw/main/scripts/install.sh | bash -s -- --scope project --agent all
```

### Windows PowerShell (`install.ps1`)

```powershell
irm https://raw.githubusercontent.com/YotaGod/blupaw/main/scripts/install.ps1 | iex
```

Or locally from a cloned repository:
```powershell
.\scripts\install.ps1 -Scope project -Agent all
```

### Installer Options
| Bash (`install.sh`) | PowerShell (`install.ps1`) | Description |
|---|---|---|
| `--scope <project\|global>` | `-Scope <project\|global>` | Install into the current repository or user home (default: `global`) |
| `--agent <all\|codex\|claude\|antigravity>` | `-Agent <all\|codex\|claude\|antigravity>` | Target agent directory (default: `all`) |
| `--dry-run` | `-DryRun` | Preview planned writes without modifying files |
| `--upgrade` | `-Upgrade` | Overwrite existing `blupaw` skill files |
| `--help` | `-Help` | Show installer usage |

### Supported Agents
- `codex` (`.codex/skills/blupaw` or `~/.codex/skills/blupaw`)
- `claude` (`.claude/skills/blupaw` or `~/.claude/skills/blupaw`)
- `antigravity` (`.agent/skills/blupaw` or `~/.gemini/antigravity/skills/blupaw`)
- `all` (installs to all supported agent directories)

---

## Repository Structure

```text
blupaw/
├── skills/blupaw/
│   ├── SKILL.md
│   └── references/
│       ├── discovery-rules.md
│       ├── web-patterns.md
│       ├── desktop-patterns.md
│       ├── mobile-patterns.md
│       └── report-template.md
├── scripts/
│   ├── install.sh
│   └── install.ps1
├── tests/
│   ├── fixtures/
│   │   └── simple-web-app/
│   └── scenarios/
│       ├── e2e-flow.md
│       └── multi-platform-detection.md
├── CHANGELOG.md
├── LICENSE
├── README.md
└── .gitignore
```

---

## License

MIT License — see [LICENSE](LICENSE).
Repository: [https://github.com/YotaGod/blupaw](https://github.com/YotaGod/blupaw)
