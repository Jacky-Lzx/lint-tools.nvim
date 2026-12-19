local test = require('base_tools.test')
local health = require('lint_tools.health')
local messages

test.before_each(function()
  messages = {}
  for _, level in ipairs({ 'start', 'ok', 'warn', 'info', 'error' }) do
    vim.health[level] = function(message)
      messages[#messages + 1] = level .. ' ' .. message
    end
  end
end)

local function check(expected)
  messages = {}
  health.check()
  local text = table.concat(messages, '\n')
  assert(text:find(expected, 1, true), text)
end

test.it('reports missing dependencies without loading the root module', function()
  local version = require('base_tools.version')
  package.loaded['base_tools.version'] = '0.1.26'
  check('error base-tools.nvim')
  package.loaded['base_tools.version'] = version
  check('Not configured')
  assert(not package.loaded.lint_tools and vim.fn.exists(':LintTools') == 0)
end)

test.it('inspects live enablement and recent errors without running a linter', function()
  local lint = require('lint_tools')
  lint.setup({ enabled = false, extra_linters = { 'missing' } })
  check('Linting is disabled')
  lint.enable()
  check('missing: executable or adapter unavailable')
  test.eq({}, lint.status())
  vim.bo.filetype = 'lua'
  lint.run()
  check('missing (error)')
  lint.dispose()
end)

test.run()
