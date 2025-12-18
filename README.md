# branch-workspace.nvim

A Neovim plugin that integrates git worktree, tmux, and Neovim for seamless branch-based workspace management.

## Features

- **Unified Workflow**: Create worktree → tmux session → nvim with a single command
- **PR Review**: Automatically fetch and set up PR review environments
- **tmux Integration**: Smart tmux session management with automatic switching
- **direnv Support**: Automatic `.envrc` copying and direnv integration
- **Telescope Integration**: Interactive UI for worktree and branch selection

## Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  "mituba/branch-workspace.nvim",
  dependencies = {
    "nvim-telescope/telescope.nvim",  -- Optional, for UI integration
  },
  config = function()
    require("branch-workspace").setup({
      -- your configuration here
    })
  end,
}
```

### Using [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use {
  "mituba/branch-workspace.nvim",
  requires = {
    "nvim-telescope/telescope.nvim",  -- Optional
  },
  config = function()
    require("branch-workspace").setup()
  end,
}
```

## Requirements

### Required
- Neovim >= 0.8.0
- git >= 2.15 (for worktree support)
- tmux >= 2.0

### Optional
- [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) - For UI integration
- [direnv](https://direnv.net/) - For environment variable management
- [GitHub CLI (gh)](https://cli.github.com/) - For PR information display

## Configuration

```lua
require("branch-workspace").setup({
  -- Base path for worktrees (relative to git root)
  worktree_dir = ".worktrees",

  -- direnv integration
  direnv = {
    enabled = true,
    copy_envrc = true,    -- Copy .envrc to worktree
    auto_allow = true,    -- Run direnv allow automatically
  },

  -- tmux settings
  tmux = {
    exit_after_nvim = true,        -- Close session after nvim exits
    switch_back_on_exit = true,    -- Return to previous session (when inside tmux)
  },

  -- Default branch priority
  default_branches = { "main", "master", "develop" },

  -- PR fetch configuration
  pr = {
    remote = "origin",
    refspec = "+refs/pull/%d/head:refs/remotes/origin/pr/%d",
  },

  -- Telescope integration
  telescope = {
    enabled = true,
  },

  -- Debug logging
  debug = false,
})
```

## Usage

### Commands

#### `:BranchWorkspace <branch-name>`

Create/switch to a workspace for the specified branch.

**Workflow:**
1. Check if worktree exists
   - If not, create it (fetches remote branch if needed)
   - If branch doesn't exist, create from default branch
2. Copy `.envrc` and run `direnv allow` (if enabled)
3. Create tmux session with nvim (if doesn't exist)
4. Switch to the session

**Example:**
```vim
:BranchWorkspace feature/new-api
:BranchWorkspace bugfix/login-issue
```

#### `:BranchWorkspaceReview <pr-number>`

Create/switch to a PR review workspace.

**Workflow:**
1. Fetch PR from remote
2. Create worktree for the PR (`pr-<number>`)
3. Copy `.envrc` and run `direnv allow` (if enabled)
4. Create tmux session with nvim
5. Display PR information (if gh CLI is available)

**Example:**
```vim
:BranchWorkspaceReview 123
```

#### `:BranchWorkspaceList`

List all existing worktrees.

#### `:BranchWorkspaceDelete <branch-name>`

Delete a worktree and optionally its tmux session.

**Example:**
```vim
:BranchWorkspaceDelete feature/old-feature
:BranchWorkspaceDelete! feature/old-feature  " Force delete
```

#### `:BranchWorkspaceClean`

Clean up stale worktrees (runs `git worktree prune`).

### Telescope Integration

If telescope.nvim is installed and enabled:

```vim
:Telescope branch_workspace worktrees    " Select from existing worktrees
:Telescope branch_workspace branches     " Select from all branches
:Telescope branch_workspace sessions     " Select from tmux sessions
```

**Keymaps in Telescope:**
- `<CR>`: Switch to selected worktree/branch/session
- `<C-d>`: Delete selected worktree/session
- `<C-f>`: Force delete worktree (worktrees picker only)

## How It Works

### tmux Integration

The plugin intelligently handles tmux in different contexts:

- **Inside tmux**: Uses `tmux switch-client` to switch sessions
- **Outside tmux**: Suggests `tmux attach-session` command

### Worktree Management

Worktrees are created in `.worktrees/` directory by default:

```
your-repo/
├── .git/
├── .worktrees/
│   ├── feature-a/
│   ├── feature-b/
│   └── pr-123/
└── (main worktree files)
```

### direnv Integration

When enabled, the plugin:
1. Copies `.envrc` from the git root to the worktree
2. Runs `direnv allow` to trust the configuration
3. Environment variables are automatically loaded when you enter the worktree

## Examples

### Working on a new feature

```vim
:BranchWorkspace feature/user-authentication
```

This will:
- Create a worktree at `.worktrees/feature/user-authentication`
- Create a tmux session named `feature_user_authentication`
- Start nvim in that session
- Switch to the new session

### Reviewing a PR

```vim
:BranchWorkspaceReview 456
```

This will:
- Fetch PR #456 from the remote
- Create a worktree at `.worktrees/pr-456`
- Create a tmux session named `pr_456`
- Start nvim in that session
- Display PR title and information (if gh CLI is available)

### Listing and switching between workspaces

```vim
:Telescope branch_workspace worktrees
```

Select a worktree from the list and press `<CR>` to switch to it.

## Comparison with Existing Plugins

| Feature | Existing Worktree Plugins | branch-workspace.nvim |
|---------|--------------------------|------------------------|
| Git worktree management | ✅ | ✅ |
| tmux integration | ❌ | ✅ |
| PR review workflow | ❌ | ✅ |
| direnv integration | ❌ | ✅ |
| Automatic nvim launch | ❌ | ✅ |
| End-to-end workflow | ❌ | ✅ |

Unlike existing git-worktree plugins that focus on worktree operations within Neovim, `branch-workspace.nvim` manages your entire development environment (terminal + shell + editor) as an integrated workspace.

## Troubleshooting

### tmux session doesn't switch

- Make sure you're running tmux >= 2.0
- Check that the session name doesn't contain invalid characters
- Enable debug mode: `debug = true` in config

### direnv not working

- Install direnv: `brew install direnv` (macOS) or equivalent
- Make sure direnv is properly set up in your shell
- Check that `.envrc` exists in your git root

### Worktree creation fails

- Ensure you're in a git repository
- Check that the branch name is valid
- Make sure you have the necessary permissions

## Development

### Running Tests

The plugin includes a comprehensive test suite to ensure reliability.

#### Prerequisites

- Lua 5.1 or later
- Git 2.15 or later

#### Running the test suite

```bash
# Run all tests
./run_tests.sh

# Run individual test suites
lua tests/test_plugin_logic.lua
lua tests/test_worktree.lua
```

#### Test coverage

The test suite includes:

1. **Plugin Logic Tests** (`tests/test_plugin_logic.lua`)
   - Module loading
   - Path utilities (`join_paths`, `normalize_path`)
   - Directory creation and checking
   - Session name generation
   - Worktree path generation
   - Parent directory extraction

2. **Worktree Creation Tests** (`tests/test_worktree.lua`)
   - Simple worktree creation
   - Nested worktree with parent directories
   - Deep nesting with multiple levels
   - Multiple worktrees in same parent
   - Directory structure verification
   - Git worktree list verification

#### Continuous Integration

The project uses GitHub Actions for CI/CD:

- Tests run on every push and pull request
- Multiple OS support (Ubuntu, macOS)
- Multiple Lua versions (5.1, 5.2, 5.3, 5.4, LuaJIT)
- Automatic linting with luacheck

See [`.github/workflows/test.yml`](.github/workflows/test.yml) for details.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### Development Workflow

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run the test suite: `./run_tests.sh`
5. Commit your changes
6. Push to your fork
7. Create a Pull Request

## License

MIT License

## Credits

Inspired by:
- [ThePrimeagen/git-worktree.nvim](https://github.com/ThePrimeagen/git-worktree.nvim)
- [sanathks/workspace.nvim](https://github.com/sanathks/workspace.nvim)
- [workmux](https://github.com/drybalka/workmux)
