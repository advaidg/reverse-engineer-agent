#!/usr/bin/env bash
# reverse-engineer-agent installer (macOS / Linux)
# Usage:
#   bash install.sh                    # interactive
#   bash install.sh --claude-global
#   bash install.sh --copilot-global
#   bash install.sh --project /path    # install into a project
#   bash install.sh --all              # claude global + copilot global

set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/advaidg/reverse-engineer-agent/main"
REPO_TARBALL="https://github.com/advaidg/reverse-engineer-agent/archive/refs/heads/main.tar.gz"
AGENTS=(
  reverse-engineer.md
  cartographer.md
  architect.md
  data-modeler.md
  api-inspector.md
  behavior-tracer.md
  security-auditor.md
  infra-scout.md
  history-archaeologist.md
  documentation-synthesizer.md
)

color() { printf "\033[%sm%s\033[0m" "$1" "$2"; }
info()  { echo "$(color '36' 'ℹ')  $*"; }
ok()    { echo "$(color '32' '✓') $*"; }
warn()  { echo "$(color '33' '!') $*"; }
err()   { echo "$(color '31' '✗') $*" >&2; }

# Resolve source dir.
# If running from a checked-out repo, copy locally. Otherwise download tarball.
SOURCE_DIR=""
if [[ -d "$(dirname "$0")/.claude/agents" ]]; then
  SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)/.claude/agents"
  info "Installing from local checkout: $SOURCE_DIR"
else
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT
  info "Downloading reverse-engineer-agent..."
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$REPO_TARBALL" | tar -xz -C "$TMP_DIR"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO- "$REPO_TARBALL" | tar -xz -C "$TMP_DIR"
  else
    err "Need curl or wget to download."
    exit 1
  fi
  SOURCE_DIR="$(find "$TMP_DIR" -type d -name agents -path '*/.claude/*' | head -1)"
  if [[ -z "$SOURCE_DIR" ]]; then
    err "Could not find .claude/agents in downloaded tarball."
    exit 1
  fi
fi

copy_agents() {
  local dest="$1"
  mkdir -p "$dest"
  for a in "${AGENTS[@]}"; do
    if [[ -f "$SOURCE_DIR/$a" ]]; then
      cp "$SOURCE_DIR/$a" "$dest/$a"
    else
      warn "Missing $a in source — skipping."
    fi
  done
  ok "Installed ${#AGENTS[@]} agents to $dest"
}

install_claude_global() {
  copy_agents "$HOME/.claude/agents"
}

install_copilot_global() {
  copy_agents "$HOME/.copilot/agents"
}

install_project() {
  local project_dir="$1"
  if [[ ! -d "$project_dir" ]]; then
    err "Project directory does not exist: $project_dir"
    exit 1
  fi
  copy_agents "$project_dir/.claude/agents"
  info "VS Code Copilot and Claude Code in this project will both pick these up."
}

print_next_steps() {
  cat <<'EOF'

Next steps
──────────
Claude Code:
  cd <target-repo>
  claude --agent reverse-engineer
  > Begin. Target is the current repo. depth=standard

VS Code Copilot:
  Open the Chat panel (Ctrl/Cmd+Alt+I), pick the "reverse-engineer" agent
  from the dropdown, and prompt:
  > Reverse-engineer this repository at depth=standard

Output lands in docs/re/. The deliverable is docs/re/KNOWLEDGE.md.
EOF
}

# --- arg parsing ---
MODE=""
PROJECT_DIR=""

if [[ $# -eq 0 ]]; then
  echo "reverse-engineer-agent installer"
  echo
  echo "Where would you like to install?"
  echo "  1) Claude Code — global    (~/.claude/agents)"
  echo "  2) VS Code Copilot — global (~/.copilot/agents)"
  echo "  3) Both global"
  echo "  4) This or another project (./.claude/agents)"
  echo "  5) Cancel"
  printf "Choice [1-5]: "
  read -r choice
  case "$choice" in
    1) MODE="claude-global" ;;
    2) MODE="copilot-global" ;;
    3) MODE="all" ;;
    4)
       printf "Project path [.]: "
       read -r p
       PROJECT_DIR="${p:-.}"
       MODE="project"
       ;;
    5) info "Cancelled."; exit 0 ;;
    *) err "Invalid choice."; exit 1 ;;
  esac
else
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --claude-global)  MODE="claude-global"; shift ;;
      --copilot-global) MODE="copilot-global"; shift ;;
      --all)            MODE="all"; shift ;;
      --project)        MODE="project"; PROJECT_DIR="${2:-.}"; shift 2 ;;
      -h|--help)
        cat <<EOF
Usage:
  install.sh                     interactive
  install.sh --claude-global     install to ~/.claude/agents
  install.sh --copilot-global    install to ~/.copilot/agents
  install.sh --all               both global
  install.sh --project <path>    install to <path>/.claude/agents
EOF
        exit 0
        ;;
      *) err "Unknown flag: $1"; exit 1 ;;
    esac
  done
fi

case "$MODE" in
  claude-global)  install_claude_global ;;
  copilot-global) install_copilot_global ;;
  all)            install_claude_global; install_copilot_global ;;
  project)        install_project "$PROJECT_DIR" ;;
  *)              err "No install mode chosen."; exit 1 ;;
esac

print_next_steps
