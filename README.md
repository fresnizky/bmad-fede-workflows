# BMAD Fede Workflows

Custom BMAD workflows for multi-session orchestration and exploratory QA testing.

## Features

### 🎭 Multi-Session Orchestration (`/orchestrate`)

Coordinate multiple Claude Code sessions working in parallel using git worktrees:

- **Git Worktrees**: Each session works in an isolated directory with its own branch
- **Sprint Board**: Shared YAML file coordinates task assignments
- **Role Templates**: Pre-configured CLAUDE.md for SM, Dev, Review, and QA roles
- **Setup Script**: Automated worktree creation

### 🔍 Exploratory QA (`/testarch-exploratory-qa`)

Automated browser-based QA using chrome-devtools MCP:

- **Console Errors**: JavaScript exceptions and warnings
- **Orphan Elements**: Buttons without handlers, empty links
- **404 Detection**: Including soft-404s in SPAs
- **Click-Through Testing**: Verify navigation works
- **Accessibility**: Missing labels, heading hierarchy
- **Network Issues**: Failed requests, missing resources
- **Screenshots**: Visual documentation of each page
- **Auth Support**: Persistent config with login credentials

## Installation

### Quick Install

```bash
cd your-bmad-project
curl -fsSL https://raw.githubusercontent.com/fresnizky/bmad-fede-workflows/main/install.sh | bash
```

### Manual Install

```bash
git clone https://github.com/fresnizky/bmad-fede-workflows.git
cd bmad-fede-workflows
./install.sh /path/to/your/project
```

### Requirements

- BMAD 6.0.0 or higher installed in your project
- For exploratory QA: chrome-devtools MCP configured

## Usage

### Multi-Session Orchestration

#### 1. Setup Worktrees

```bash
./scripts/setup-worktrees.sh 2    # Creates: wt-sm, wt-dev-1, wt-dev-2, wt-review, wt-qa
```

#### 2. Initialize Sprint Board

```bash
claude
> /bmad:fede:workflows:orchestrate init
```

#### 3. Work in Parallel

**Terminal 1 (SM):**
```bash
cd ../project-worktrees/wt-sm && claude
> /orchestrate status
> /orchestrate take story-101
> /create-story
> /orchestrate complete story-101
```

**Terminal 2 (Dev):**
```bash
cd ../project-worktrees/wt-dev-1 && claude
> /orchestrate status
> /orchestrate take story-102
> /dev-story
> /orchestrate complete story-102
```

**Terminal 3 (QA):**
```bash
cd ../project-worktrees/wt-qa && claude
> /orchestrate take story-102
> /testarch-exploratory-qa
> /orchestrate complete story-102
```

#### Orchestrate Commands

| Command | Description |
|---------|-------------|
| `init` | Initialize board from sprint-status.yaml |
| `sync` | Sync board with new stories |
| `status` | View current assignments |
| `take <story>` | Reserve a story |
| `complete <story>` | Mark completed |
| `release <story>` | Release without completing |

### Exploratory QA

#### 1. First Run (Creates Config)

```bash
claude
> /bmad:fede:workflows:testarch-exploratory-qa

# Will prompt for:
# - Base URL (e.g., http://localhost:3000)
# - Auth settings (login URL, selectors)
# - Routes to explore
```

#### 2. Subsequent Runs

```bash
> /testarch-exploratory-qa
# Uses saved config, only asks for password if auth enabled
```

#### Output

- **Report**: `_bmad-output/exploratory-qa-report.md`
- **Screenshots**: `_bmad-output/qa-screenshots/`
- **Config**: `_bmad-output/qa-config.yaml`

## Configuration

### QA Config (`_bmad-output/qa-config.yaml`)

```yaml
base_url: "http://localhost:3000"

auth:
  enabled: true
  login_url: "/login"
  selectors:
    username: "#email"
    password: "#password"
    submit: "button[type='submit']"

exploration:
  routes: ["/", "/dashboard", "/settings"]
  max_depth: 3
  max_pages: 20

checks:
  console_errors: true
  orphan_elements: true
  broken_links: true
  accessibility: true
  network_issues: true
  check_404_pages: true
  check_click_through: true
```

## Updating

```bash
cd your-project
curl -fsSL https://raw.githubusercontent.com/fresnizky/bmad-fede-workflows/main/update.sh | bash
```

Or if you have the repo cloned:

```bash
./update.sh /path/to/your/project
```

## Structure

```
bmad-fede-workflows/
├── install.sh                    # Installer script
├── update.sh                     # Update script
├── README.md                     # This file
├── module/
│   ├── config.yaml               # Module configuration
│   └── workflows/
│       ├── orchestrate/          # Multi-session orchestration
│       └── exploratory-qa/       # Browser-based QA
├── templates/
│   └── worktree-claude-md/       # CLAUDE.md templates per role
│       ├── sm.claude.md
│       ├── dev.claude.md
│       ├── review.claude.md
│       └── qa.claude.md
└── scripts/
    └── setup-worktrees.sh        # Worktree setup automation
```

## Uninstalling

```bash
cd your-project
rm -rf _bmad/fede
rm -rf templates/worktree-claude-md
rm scripts/setup-worktrees.sh
rm -rf .claude/commands/bmad/fede

# Remove from workflow-manifest.csv:
# Lines containing "orchestrate" and "testarch-exploratory-qa" with module "fede"
```

## Contributing

Issues and PRs welcome at: https://github.com/fresnizky/bmad-fede-workflows

## License

MIT

## Changelog

### v1.0.0

- Initial release
- Multi-session orchestration workflow
- Exploratory QA workflow with chrome-devtools MCP
- Worktree templates for SM, Dev, Review, QA roles
- Setup script for automated worktree creation
- Install and update scripts
