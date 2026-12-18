# blupaw — Blu Playwright AI Agent Skill

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**blupaw** is an open-standard AI Agent Skill for generating and running **evidence-based Playwright end-to-end (E2E) tests** derived directly from actual application routes, UI components, and user journeys.

> **Ringkasan (ID):** `blupaw` adalah AI Agent Skill untuk membuat dan menjalankan tes E2E Playwright berbasis bukti nyata dari route, komponen UI, dan alur pengguna di source code—tanpa mengarang selector atau mengklaim hasil tes palsu.

---

## Why `blupaw`?

AI coding agents frequently generate brittle Playwright tests by guessing routes, fabricating `data-testid` attributes, inserting `waitForTimeout()` sleeps, or reporting tests as passing when the app never ran.

**blupaw** enforces a strict 4-step lifecycle:
1. **Context & Route Discovery** — Reads `.agents/codebase-map.md` first (when `bluarc` is present) or scans framework route/page directories efficiently.
2. **Selector & Flow Verification** — Inspects target components and templates before writing assertions, following `Role > Label > TestId > Text > CSS`. Never invents selectors.
3. **Test Generation** — Produces concise `playwright.config.ts` and deterministic positive + negative E2E specs without `waitForTimeout` sleeps.
4. **Execution & Honest Reporting** — Runs `npx playwright test`, inspects screenshots/traces on failure, and reports exact blockers honestly if the app or browser cannot start.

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

## Usage in Your AI Agent

Once installed, prompt your AI agent inside any web project:

> *"Use blupaw to discover the routes and create evidence-based Playwright E2E tests for the login and task flows, then run them."*

The agent will:
1. Check `.agents/codebase-map.md` (if present) or scan your framework routes (`Next.js`, `React Router`, `Vue`/`Nuxt`, or static HTML).
2. Read the exact page/component files to verify roles, labels, test IDs, visible copy, and error states.
3. Generate `playwright.config.ts` and `.spec.ts` files covering both happy paths and negative/error scenarios.
4. Execute `npx playwright test` and report only real, observed results.

---

## Repository Structure

```text
blupaw/
├── skills/blupaw/
│   ├── SKILL.md
│   └── references/
│       ├── discovery-rules.md
│       └── test-patterns.md
├── scripts/
│   ├── install.sh
│   └── install.ps1
├── tests/
│   ├── fixtures/
│   │   └── simple-web-app/
│   └── scenarios/
│       └── e2e-flow.md
├── CHANGELOG.md
├── LICENSE
├── README.md
└── .gitignore
```

---

## License

MIT License — see [LICENSE](LICENSE).
Repository: [https://github.com/YotaGod/blupaw](https://github.com/YotaGod/blupaw)
