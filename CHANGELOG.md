# Changelog

All notable changes to `blupaw` will be documented in this file.

## [1.0.0] - 2026-12-18

### Added
- Core Agent Skill (`skills/blupaw/SKILL.md`) following the Agent Skills Open Standard with a token-efficient 4-step Lazy Reference lifecycle for **Web**, **Desktop (Electron / Tauri)**, and **Mobile (Android / iOS / React Native / Flutter)**.
- Cross-platform discovery and selector verification reference (`skills/blupaw/references/discovery-rules.md`) supporting `.agents/codebase-map.md` (`bluarc` integration) and selector stability hierarchies across DOM, Electron/Tauri WebView, and Mobile accessibility/resource IDs.
- Platform-specific test pattern references:
  - `skills/blupaw/references/web-patterns.md` (Playwright Web & Mobile Web viewport testing, positive/negative flows, anti-flaky rules).
  - `skills/blupaw/references/desktop-patterns.md` (Playwright `_electron.launch()` for Electron, CDP `connectOverCDP` for Tauri/WebView2, `pytest-qt` for PySide6/PyQt6, and `pywinauto` fallback for Native Desktop).
  - `skills/blupaw/references/mobile-patterns.md` (Maestro YAML flows as default, plus Appium/WebdriverIO and `adb` fallbacks).
  - `skills/blupaw/references/report-template.md` (Automated Markdown test report format for `blu-result/blupaw/reports/run test (X).md` with auto-incremented run numbers).
- Automated `blu-result/blupaw/` reporting & `.gitignore` safety rule in Step 4: saves Markdown reports under `blu-result/blupaw/reports/`, stores screenshots/traces in `blu-result/blupaw/artifacts/`, and safely appends `blu-result/` to the target repository's `.gitignore`.
- Cross-platform installers (`scripts/install.sh` and `scripts/install.ps1`) supporting `--scope` (`project|global`), `--agent` (`all|codex|claude|antigravity|cursor|opencode|copilot|agents`), `--dry-run`, `--upgrade`, and `--help`.
- Language-agnostic discovery & Playwright Python (`pytest -v`) support for non-JS Web stacks (Django, Flask, FastAPI, Streamlit, Gradio, Laravel, Rails, Go, .NET, Java), Hybrid Mobile (Capacitor/Ionic), and Flutter/.NET Windows Desktop (`pywinauto`).
- Self-contained web app fixture (`tests/fixtures/simple-web-app/`) and validation scenarios (`tests/scenarios/e2e-flow.md` and `tests/scenarios/multi-platform-detection.md`).
