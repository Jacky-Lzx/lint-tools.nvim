# Testing

Run from the repository root with Neovim 0.13+, Git, a POSIX shell and Bash.
The unit suite covers configuration, commands, lifecycle, documentation,
adapters, scheduling and process limits. Real tool checks run for installed
executables. Set `LINT_TOOLS_REQUIRE_REAL=1` to require Bash, Fish, Ruff,
SwiftLint, GDLint, Icarus Verilog and Codespell.

```sh
nvim -l tests/run.lua
nvim -l tests/run.lua unit
nvim -l tests/run.lua tui
nvim -l tests/run.lua all
nvim -l tests/run.lua all --remote
```

The default runs unit and TUI suites. The TUI test needs a PTY and a local
RPC socket. It types saves and edits into Neovim and checks rendered
diagnostics, mode and focus.

Local runs use `../base-tools.nvim` or `BASE_TOOLS_PATH`. CI uses `--remote`
to fetch the exact revision in [run.lua](run.lua) into an isolated directory.
Refresh [bootstrap.lua](bootstrap.lua) with
`nvim -l ../base-tools.nvim/scripts/update-bootstrap.lua .`.

Use `--list` to see files, `unit/setup` to select one, or `--filter text` to
match file or case names. Failures retain logs and fixture revisions in the
printed artifact directory. Use `--keep` to retain successful runs too, or
`--output /path/to/new-directory` to choose a fresh directory.
