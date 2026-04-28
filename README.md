# Reverse-Engineering Agent

A complete agent system that reverse-engineers any application — codebase or
deployed app — and produces a structured, evidence-based knowledge document.
**Works in both GitHub Copilot (VS Code) and Claude Code from a single
install.**

## What it produces

A `docs/re/` folder with:

```
docs/re/
├── 00-plan.md                    # Run plan, target ID, scope flags
├── 01-inventory.md               # File tree, languages, deps, build, entry points
├── 02-architecture.md            # Components, layers, sequence diagrams, debt
├── 03-data-model.md              # Stores, ER diagrams, ORM drift, PII inventory
├── 04-api.md                     # Every endpoint, schema, auth, rate limits
├── 05-behavior.md                # State machines, business rules, jobs, edge cases
├── 06-security.md                # AuthN/AuthZ, STRIDE, CVEs, compliance
├── 07-infrastructure.md          # Hosting, IaC, CI/CD, observability, cost
├── 08-history.md                 # Git timeline, ownership, bus factor, dead code
├── KNOWLEDGE.md                  # ★ Final integrated knowledge document
└── openapi.generated.yaml        # Generated OpenAPI 3.1 stub if missing
```

`KNOWLEDGE.md` is the deliverable — a single, navigable, citation-dense
document that lets a new engineer (or auditor, or acquirer, or future-you)
understand the whole system without ever talking to the original authors.

## Why one install works for both tools

GitHub Copilot in VS Code reads `.github/agents/` **and** `.claude/agents/`.
Claude Code reads `.claude/agents/`. Both tools support the Claude
sub-agent format. So the entire pack lives in one place.

> *"VS Code also detects `.md` files in the `.claude/agents` folder,
> following the Claude sub-agents format. This enables you to use the
> same agent definitions across VS Code and Claude Code."*
> — VS Code custom-agents documentation

## The pack

| Agent | Phase | Purpose | Tools | Model |
|-------|-------|---------|-------|-------|
| `reverse-engineer` | orchestrator | Coordinates the pipeline | RW + web | Opus |
| `cartographer` | 1 | Inventory: tree, languages, deps, build | Read-only | Sonnet |
| `architect` | 2 | Architecture: components, flows, debt | Read-only | Opus |
| `data-modeler` | 3 | Data: stores, ER, PII, drift | Read-only | Opus |
| `api-inspector` | 4 | API surfaces: REST/gRPC/GQL/WS/queues | Read-only | Opus |
| `behavior-tracer` | 5 | Behavior: state, rules, jobs, edges | Read-only | Opus |
| `security-auditor` | 6 | Security: AuthN/Z, STRIDE, CVEs | Read + web | Opus |
| `infra-scout` | 7 | Infra: hosting, IaC, CI/CD, observability | Read + web | Sonnet |
| `history-archaeologist` | 8 | Git history, ownership, dead code | Read-only | Sonnet |
| `documentation-synthesizer` | 9 | Final integrated `KNOWLEDGE.md` | Read + Write | Opus |

## Install — option A: per project

Copy the `.claude/` directory to the root of the repo you want to analyze:

```bash
cp -r reverse-engineer-agent/.claude /path/to/target-repo/
```

Both tools will pick it up automatically.

## Install — option B: globally for all your projects

Put the agents in your home directory so they're available in every
workspace.

**Claude Code (any OS):**
```bash
mkdir -p ~/.claude/agents
cp reverse-engineer-agent/.claude/agents/*.md ~/.claude/agents/
```

**VS Code Copilot (user-level):**
```bash
# macOS / Linux
mkdir -p ~/.copilot/agents
cp reverse-engineer-agent/.claude/agents/*.md ~/.copilot/agents/

# Windows (PowerShell)
mkdir -Force $env:USERPROFILE\.copilot\agents
copy reverse-engineer-agent\.claude\agents\*.md $env:USERPROFILE\.copilot\agents\
```

## Install — option C: one-line installer

**macOS / Linux:**
```bash
bash <(curl -fsSL https://raw.githubusercontent.com/advaidg/reverse-engineer-agent/main/install.sh)
```

**Windows (PowerShell):**
```powershell
iwr -useb https://raw.githubusercontent.com/advaidg/reverse-engineer-agent/main/install.ps1 | iex
```

The installer asks where you want the agents (Claude global, Copilot global,
current project) and copies them.

## Use it

### In VS Code Copilot

1. Open the Chat panel (Ctrl/Cmd+Alt+I).
2. Click the agent dropdown — you'll see **reverse-engineer** in the list.
3. Select it. Type your target:

   > Reverse-engineer this repository at depth=standard

   Or to focus on a specific dimension:

   > Reverse-engineer this codebase, focus=security

4. The orchestrator will run each phase, post a 3-line update after each,
   and write all output to `docs/re/`. The final `KNOWLEDGE.md` is your
   deliverable.

You can also invoke any specialist directly — e.g., to just run a security
audit on existing inventory:

> Use the security-auditor agent to audit this codebase based on the
> existing `docs/re/01-inventory.md` and `docs/re/04-api.md`.

### In Claude Code

```bash
cd /path/to/target-repo

# Easiest: invoke by mention in a normal session
claude
> @reverse-engineer reverse-engineer this repo, depth=standard

# Or: launch the whole session as the orchestrator
claude --agent reverse-engineer
> Begin. Target is the current repo.

# List available agents
claude agents
```

You can also use any specialist solo:

```bash
claude --agent security-auditor
> Audit the codebase. Output to docs/re/06-security.md
```

## Scope flags

Pass these in your prompt to control depth:

| Flag | Default | Effect |
|------|---------|--------|
| `depth=quick` | — | Phases 1–4 + 9 only (~1 hour for medium repo) |
| `depth=standard` | ✓ | All 9 phases |
| `depth=deep` | — | All phases + run tests + dependency CVE deep-scan |
| `focus=security` | — | Run security phase first; short-circuit on critical findings |
| `focus=data` | — | Prioritize data model; useful for migration planning |
| `focus=api` | — | Prioritize API surface; useful for client SDK generation |
| `focus=ui` | — | Prioritize frontend behavior |
| `focus=all` | ✓ | Standard ordering |
| `format=md` | ✓ | Markdown only |
| `format=html` | — | Convert final KNOWLEDGE.md to HTML |
| `format=both` | — | Both |

Example:
> Reverse-engineer the `services/payments/` directory only.
> depth=deep, focus=security, format=both

## Targets

The orchestrator handles three target types:

1. **Local path** (default): the current workspace or a sub-path
2. **Git URL**: cloned to `/tmp/re-target/` first
3. **Deployed app URL** (black-box): runs Phase 4 + Phase 5 only,
   using web fetching against the live API. All other phases marked
   `N/A — black-box analysis`.

## Design notes

- **Evidence over inference.** Every claim in the final document is
  traceable to a `[file:line]` or `[commit-sha]`. Inferences are
  explicitly labeled `⟦INFERRED⟧` with a confidence level.
- **Read-only by default.** Phases 1–8 are strictly read-only. Only the
  orchestrator and synthesizer can write — and only to `docs/re/`.
- **Resumable.** Each phase persists its output before the next runs.
  Stop and resume at any phase.
- **Token-efficient.** Sub-agents run in their own context windows so
  the giant findings don't pollute the orchestrator's. Only summaries
  flow back up.
- **Polyglot-aware.** Agents detect the stack and adapt. They don't
  assume a particular language or framework.
- **Cited diagrams.** Every node in every mermaid diagram corresponds
  to something concrete in the code, not aspirational architecture.

## Customizing

Each agent is a single Markdown file with YAML frontmatter. Want a 10th
phase for performance profiling? Add `performance-profiler.md` and
register it in the orchestrator's pipeline list. Want to swap the
synthesizer for one that produces Confluence markup? Edit the output
contract.

## Limitations

- Static analysis only — the system is never run by the agents
  (except for `git`, `find`, manifest readers, and optional CVE
  scanners that read manifests).
- No live database, cloud, or API access — the agents read IaC and
  config, they don't authenticate to anything.
- For genuinely huge repos (1M+ LOC), prefer `focus=` runs scoped to
  one bounded context at a time.
- Not a substitute for a pen-test, formal compliance audit, or
  performance benchmark.

## License

MIT. See [LICENSE](./LICENSE).

## Contributing

Pull requests welcome. Each agent is a standalone Markdown file —
adding a phase, swapping the synthesizer's output format, or tightening
a specialist's contract is a single-file change.
