# lint-tools.nvim

Asynchronous external linters with native Neovim diagnostics.

## Features

- Schedule checks on save and cancel superseded work.
- Publish diagnostics only for the input snapshot that was checked.
- Keep each provider isolated in its own diagnostic namespace.

## Requirements

Neovim **0.13+** and [base-tools.nvim](https://github.com/Jacky-Lzx/base-tools.nvim) 0.1.x (at least 0.1.28) are required.
Install linter executables separately. No diagnostic UI or tool installer is required.

## Installation

With manifest support enabled, plugin-tools.nvim installs base-tools.nvim from
[`plugin-tools.json`](plugin-tools.json).

With lazy.nvim:

```lua
{
  "Jacky-Lzx/lint-tools.nvim",
  main = "lint_tools",
  dependencies = { "Jacky-Lzx/base-tools.nvim" },
  opts = { linters_by_ft = { python = { "ruff" } } },
}
```

Or put this repository and its required dependencies on `runtimepath`, then call:

```lua
require("lint_tools").setup({ linters_by_ft = { python = { "ruff" } } })
```

## Usage

Save a Python buffer to run Ruff, or trigger it manually. Open the menu with
`:LintTools` and inspect the last command, exit code and diagnostics with
`:LintTools info`. The menu uses selection-tools.nvim when available and
falls back to `vim.ui.select`.

```vim
:LintTools
:LintTools run
:LintTools info
```

### Configuration and Lua API

By default, save events trigger checks and no linters are selected.
Use `events = {}` for manual checks only. Repeating setup starts from defaults.

```lua
local lint = require('lint_tools')
lint.setup({ events = {}, linters_by_ft = { python = { 'ruff' } } })
lint.run()
local results = lint.status(0) -- a snapshot, which may include running jobs
```

### Commands

Version 1.0.0 replaces the five standalone commands. Update mappings that
use `:LintToolsRun`, `:LintToolsCancel`, `:LintToolsEnable`, `:LintToolsDisable`
or `:LintToolsInfo` to use `:LintTools run`, `:LintTools cancel`, `:LintTools enable`,
`:LintTools disable` or `:LintTools info`. Global enable preserves buffer-local
disables. Use `lint.enable(0)` to remove the current buffer's override.

## Documentation

- [Complete reference](doc/lint-tools.txt) — `:help lint-tools`.
- Diagnose availability with `:checkhealth lint_tools`.

## Development

Run from the repository root:

```sh
nvim -l tests/run.lua
nvim -l tests/run.lua unit/docs
```

See [the test workflow](tests/README.md) for dependencies, optional suites and
retained failure evidence. Local development overrides belong in your package
manager configuration; public installation uses the repository above.

## License

[MIT](LICENSE).
