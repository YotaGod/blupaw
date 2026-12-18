# Changelog

All notable changes to `blupaw` will be documented in this file.

## [1.0.0] - 2026-12-18

### Added
- Core Agent Skill (`skills/blupaw/SKILL.md`) following the Agent Skills Open Standard with a mandatory 4-step evidence-based Playwright lifecycle (Context & Route Discovery, Selector & Flow Verification, Test Generation, Execution & Honest Reporting).
- Discovery and selector reference (`skills/blupaw/references/discovery-rules.md`) covering `.agents/codebase-map.md` (`bluarc` integration), Next.js App/Pages Router, React Router, Vue/Nuxt, static HTML/JS, and Playwright locator stability priority (`Role > Label > TestId > Text > CSS`).
- Playwright test pattern reference (`skills/blupaw/references/test-patterns.md`) covering `playwright.config.ts`, login/form/navigation positive paths, validation/auth/API/route-guard negative tests, and anti-flaky rules.
- Cross-platform installers (`scripts/install.sh` and `scripts/install.ps1`) supporting `--scope` (`project|global`), `--agent` (`all|codex|claude|antigravity`), `--dry-run`, `--upgrade`, and `--help`.
- Self-contained web app fixture (`tests/fixtures/simple-web-app/`) and end-to-end validation scenario (`tests/scenarios/e2e-flow.md`).
