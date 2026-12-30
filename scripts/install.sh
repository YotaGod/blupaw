#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/YotaGod/blupaw"
REPO_RAW_BASE="https://raw.githubusercontent.com/YotaGod/blupaw/main"
SCOPE="global"
AGENT="all"
DRY_RUN=false
UPGRADE=false
UNINSTALL=false

usage() {
  cat <<'EOF'
blupaw installer (Linux/macOS)

Usage:
  install.sh [options]

Options:
  --scope <project|global>                                              Install into current project or user home (default: global)
  --agent <all|codex|claude|antigravity|cursor|opencode|copilot|agents> Target AI agent directory (default: all)
  --dry-run                               Show planned actions without writing files
  --upgrade                               Overwrite existing blupaw skill files
  --uninstall                             Remove installed blupaw skill files and project instructions
  --help                                  Show this help message

Repository:
  https://github.com/YotaGod/blupaw
EOF
}

require_value() {
  local flag="$1"
  local value="${2:-}"
  if [[ -z "$value" || "$value" == --* ]]; then
    echo "Missing value for $flag" >&2
    usage
    exit 1
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --scope)
      require_value "$1" "${2:-}"
      SCOPE="$2"
      shift 2
      ;;
    --scope=*)
      SCOPE="${1#*=}"
      shift
      ;;
    --agent)
      require_value "$1" "${2:-}"
      AGENT="$2"
      shift 2
      ;;
    --agent=*)
      AGENT="${1#*=}"
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --upgrade)
      UPGRADE=true
      shift
      ;;
    --uninstall)
      UNINSTALL=true
      shift
      ;;
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

case "$SCOPE" in
  project|global) ;;
  *)
    echo "Invalid --scope '$SCOPE'. Must be 'project' or 'global'." >&2
    exit 1
    ;;
esac

case "$AGENT" in
  all|codex|claude|antigravity|cursor|opencode|copilot|agents) ;;
  *)
    echo "Invalid --agent '$AGENT'. Must be 'all', 'codex', 'claude', 'antigravity', 'cursor', 'opencode', 'copilot', or 'agents'." >&2
    exit 1
    ;;
esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || pwd)"
LOCAL_SKILL_DIR="$(cd "$SCRIPT_DIR/.." 2>/dev/null && pwd || pwd)/skills/blupaw"

USE_LOCAL=false
if [[ -f "$LOCAL_SKILL_DIR/SKILL.md" ]]; then
  USE_LOCAL=true
fi

FILES=(
  "SKILL.md"
  "references/discovery-rules.md"
  "references/web-patterns.md"
  "references/desktop-patterns.md"
  "references/mobile-patterns.md"
  "references/report-template.md"
  "references/ci-workflow-template.yml"
)

get_targets() {
  local targets=()
  if [[ "$SCOPE" == "project" ]]; then
    [[ "$AGENT" == "all" || "$AGENT" == "codex" ]] && targets+=(".codex/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "claude" ]] && targets+=(".claude/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "antigravity" ]] && targets+=(".agent/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "cursor" ]] && targets+=(".cursor/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "opencode" ]] && targets+=(".opencode/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "copilot" ]] && targets+=(".github/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "agents" ]] && targets+=(".agents/skills/blupaw")
  else
    [[ "$AGENT" == "all" || "$AGENT" == "codex" ]] && targets+=("$HOME/.codex/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "claude" ]] && targets+=("$HOME/.claude/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "antigravity" ]] && targets+=("$HOME/.gemini/antigravity/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "cursor" ]] && targets+=("$HOME/.cursor/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "opencode" ]] && targets+=("$HOME/.config/opencode/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "copilot" ]] && targets+=("$HOME/.copilot/skills/blupaw")
    [[ "$AGENT" == "all" || "$AGENT" == "agents" ]] && targets+=("$HOME/.agents/skills/blupaw")
  fi
  printf '%s\n' "${targets[@]}"
}

install_to_target() {
  local target_dir="$1"
  echo "Installing blupaw -> $target_dir"

  if [[ -d "$target_dir" && "$UPGRADE" == false ]]; then
    echo "  [skip] $target_dir already exists (use --upgrade to overwrite)"
    return 0
  fi

  for rel_file in "${FILES[@]}"; do
    local dest_file="$target_dir/$rel_file"
    local dest_parent
    dest_parent="$(dirname "$dest_file")"

    if [[ "$DRY_RUN" == true ]]; then
      echo "  [dry-run] write $dest_file"
      continue
    fi

    mkdir -p "$dest_parent"
    if [[ "$USE_LOCAL" == true ]]; then
      cp -f "$LOCAL_SKILL_DIR/$rel_file" "$dest_file"
    else
      curl -fsSL "$REPO_RAW_BASE/skills/blupaw/$rel_file" -o "$dest_file"
    fi
    echo "  [ok] $dest_file"
  done
}

if [[ "$UNINSTALL" == true ]]; then
  while IFS= read -r target; do
    if [[ -n "$target" && -d "$target" ]]; then
      if [[ "$DRY_RUN" == true ]]; then
        echo "  [dry-run] remove $target"
      else
        rm -rf "$target"
        echo "  [ok] removed $target"
      fi
    fi
  done < <(get_targets)

  if [[ "$SCOPE" == "project" ]]; then
    for f in "AGENTS.md" "CLAUDE.md"; do
      if [[ -f "$f" ]] && grep -qF "<!-- blupaw:start -->" "$f"; then
        if [[ "$DRY_RUN" == true ]]; then
          echo "  [dry-run] remove blupaw block from $f"
        else
          python3 -c "import pathlib, re; p=pathlib.Path('$f'); t=p.read_text(encoding='utf-8'); t=re.sub(r'\r?\n?<!-- blupaw:start -->.*?<!-- blupaw:end -->\r?\n?', '\n', t, flags=re.S).strip(); p.unlink() if not t else p.write_text(t+'\n', encoding='utf-8')" 2>/dev/null || (sed -i.bak '/<!-- blupaw:start -->/,/<!-- blupaw:end -->/d' "$f" && rm -f "${f}.bak")
          echo "  [ok] removed blupaw block from $f"
        fi
      fi
    done
  fi
  echo "Done ($REPO_URL)."
  exit 0
fi

while IFS= read -r target; do
  [[ -n "$target" ]] && install_to_target "$target"
done < <(get_targets)

append_agent_instructions() {
  local file="$1"
  local marker_start="<!-- blupaw:start -->"
  local block
  block=$(cat <<'EOF'
<!-- blupaw:start -->
## blupaw — Multi-Platform Evidence-Based UI Testing Skill
- Use the `blupaw` skill (`.codex/skills/blupaw/SKILL.md`, `.claude/skills/blupaw/SKILL.md`, or `.agent/skills/blupaw/SKILL.md`) when generating or running E2E UI tests for Web (Playwright), Desktop (Electron/Tauri), or Mobile (Maestro/Appium/adb).
- Load only `discovery-rules.md` plus the single matching platform reference (`web-patterns.md`, `desktop-patterns.md`, or `mobile-patterns.md`), verify selectors from actual source files, and never report unexecuted or failing tests as passing.
<!-- blupaw:end -->
EOF
)

  if [[ -f "$file" ]] && grep -qF "$marker_start" "$file"; then
    echo "  [skip] $file already contains blupaw block"
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    echo "  [dry-run] append blupaw block to $file"
    return 0
  fi

  if [[ -f "$file" ]]; then
    printf '\n%s\n' "$block" >> "$file"
  else
    printf '%s\n' "$block" > "$file"
  fi
  echo "  [ok] updated $file"
}

if [[ "$SCOPE" == "project" ]]; then
  echo "Updating project agent instruction files..."
  append_agent_instructions "AGENTS.md"
  append_agent_instructions "CLAUDE.md"
fi

echo "Done ($REPO_URL)."
