local test = require('base_tools.test')
local lint = require('lint_tools')
local api = vim.api

test.after_each(lint.dispose)

test.it('rolls back a failed installation without disturbing live commands or handlers', function()
  local invalid = { events = { 'InvalidLintEvent' } }
  assert(not pcall(lint.setup, invalid))
  assert(not lint.config() and vim.fn.exists('#LintTools') == 0 and vim.fn.exists(':LintTools') == 0)
  test.eq(lint, lint.setup({ timeout = 123 }))
  local handlers = api.nvim_get_autocmds({ group = 'LintTools' })
  assert(not pcall(lint.setup, invalid))
  test.eq(handlers, api.nvim_get_autocmds({ group = 'LintTools' }))
  test.eq(123, lint.config().timeout)
  vim.cmd('LintTools disable')
  vim.cmd('LintTools enable')
end)

test.it('keeps foreign handlers and ignores callbacks from old installations', function()
  local group = api.nvim_create_augroup('LintTools', { clear = false })
  local id = api.nvim_create_autocmd('BufEnter', { group = group, command = 'echo 1' })
  lint.setup()
  local old = api.nvim_get_autocmds({ group = group, event = 'BufWritePost' })[1].callback
  lint.setup({ extra_linters = { 'missing' } })
  old({ buf = api.nvim_get_current_buf() })
  test.eq({}, lint.status())
  lint.dispose()
  test.eq(id, api.nvim_get_autocmds({ group = group })[1].id)
  api.nvim_del_augroup_by_id(group)
end)

test.it('pauses automatic checks and keeps local overrides across global enable', function()
  vim.bo.filetype = 'lua'
  lint.setup({ extra_linters = { 'missing' } })
  local function save()
    api.nvim_exec_autocmds('BufWritePost', { buffer = 0 })
  end
  lint.disable()
  lint.disable()
  save()
  test.eq({}, lint.status())
  lint.disable(0)
  lint.enable()
  lint.enable()
  save()
  test.eq({}, lint.status())
  lint.enable(0)
  save()
  test.eq('error', lint.status(0)[1].status)
  lint.status(0)[1].status = 'changed'
  test.eq('error', lint.status(0)[1].status)
end)

test.it('rejects publication when the exit policy disposes the scheduler', function()
  vim.bo.filetype = 'lua'
  local runner = require('lint_tools.runner')
  local done
  runner.start = function(_, _, callback)
    done = callback
  end
  lint.setup({
    extra_linters = { 'fake' },
    linters = {
      fake = {
        cmd = 'sh',
        stdin = true,
        parser = function()
          return { { lnum = 0, message = 'stale' } }
        end,
        ok_exit_codes = function()
          lint.dispose()
          return true
        end,
      },
    },
  })
  lint.run()
  done({ code = 0, signal = 0, stdout = '', stderr = '' })
  test.eq({}, vim.diagnostic.get(0))
  assert(not lint.config())
end)

test.it('stops preparing providers when a condition replaces setup', function()
  vim.bo.filetype = 'lua'
  local called = false
  lint.setup({
    extra_linters = { 'first', 'second' },
    linters = {
      first = {
        condition = function()
          lint.setup()
          return false
        end,
      },
      second = {
        condition = function()
          called = true
          return false
        end,
      },
    },
  })
  lint.run()
  assert(not called)
  test.eq({}, lint.status())
end)

test.run()
