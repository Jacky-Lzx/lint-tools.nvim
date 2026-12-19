local M = {}

function M.check()
  vim.health.start('lint-tools.nvim ' .. require('lint_tools.version'))
  local version, err = require('lint_tools.requirements').check()
  if not version then
    vim.health.error(err, { 'Check the Neovim and base-tools.nvim versions in the installation requirements' })
    return
  end
  vim.health.ok('base-tools.nvim ' .. version .. ' is compatible')
  local issues = {}
  local function problem(level, message, advice)
    issues[#issues + 1] = { level = level, message = message, advice = advice }
  end
  local plugin = package.loaded.lint_tools
  local opts = plugin and plugin.config()
  if not opts then
    vim.health.info('Not configured; linter checks skipped.')
    return
  end
  if not require('lint_tools.lifecycle').get().enabled then
    vim.health.info('Linting is disabled. Use :LintTools enable to resume.')
    return
  end
  for _, result in ipairs(plugin.status()) do
    if result.status == 'error' or result.status == 'skipped' then
      problem(
        result.status == 'error' and 'warn' or 'info',
        ('Buffer %d, %s (%s): %s'):format(result.bufnr, result.name, result.status, result.reason)
      )
    end
  end
  local selected, deferred = {}, false
  for _, names in pairs(opts.linters_by_ft) do
    for _, name in ipairs(names) do
      selected[name] = true
    end
  end
  for _, name in ipairs(opts.extra_linters) do
    selected[name] = true
  end
  local linters = require('lint_tools.linters')
  for name in pairs(selected) do
    local definition = linters.resolve(name, opts.linters) or {}
    local cmd = definition.cmd
    if type(cmd) == 'function' or definition.condition then
      deferred = true
    elseif type(cmd) ~= 'string' or vim.fn.executable(cmd) == 0 then
      problem(
        'warn',
        name .. ': executable or adapter unavailable (' .. tostring(cmd) .. '); linting may be unavailable.',
        { 'Install/configure the linter; inspect :LintTools info in its source buffer' }
      )
    end
  end
  if deferred and #issues == 0 then
    vim.health.info(
      'Static linter checks passed; project-dependent commands require a source buffer. Details: :LintTools info'
    )
    return
  end

  table.sort(issues, function(a, b)
    if a.level ~= b.level then
      return a.level == 'warn'
    end
    return a.message < b.message
  end)
  for _, issue in ipairs(issues) do
    vim.health[issue.level](issue.message, issue.advice)
  end
  if #issues == 0 then
    vim.health.ok('Configured static linter commands are available.')
  end
  vim.health.info('Details: :LintTools info')
end

return M
