# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-04-28

### Added
- Initial 10-agent reverse-engineering pack.
- `reverse-engineer` orchestrator coordinating 9 specialist phases.
- Specialists: `cartographer`, `architect`, `data-modeler`, `api-inspector`,
  `behavior-tracer`, `security-auditor`, `infra-scout`, `history-archaeologist`,
  `documentation-synthesizer`.
- Single-install layout under `.claude/agents/` working for both Claude Code
  and GitHub Copilot in VS Code.
- POSIX (`install.sh`) and Windows (`install.ps1`) installers with interactive
  and flag-driven modes (Claude global, Copilot global, both, project).
- Scope flags: `depth=quick|standard|deep`, `focus=security|data|api|ui|all`,
  `format=md|html|both`.
- Three target types: local path, git URL, deployed app URL (black-box).
- MIT license.
