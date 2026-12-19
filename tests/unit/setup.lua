local test = require('base_tools.test')

test.it('validates dependencies and options and keeps caller tables isolated', function()
  local check = require('lint_tools.requirements').check
  local has = vim.fn.has
  vim.fn.has = function(feature)
    if feature == 'nvim-0.13' then
      return 0
    end
    return has(feature)
  end
  local unsupported, reason = check()
  vim.fn.has = has
  assert(not unsupported and reason == 'Neovim 0.13+ is required')
  local version = assert(check())
  package.loaded['base_tools.version'] = '0.1.26'
  local ok, err = pcall(require, 'lint_tools')
  assert(not ok and tostring(err):find('requires ^0.1.27', 1, true))
  package.loaded['lint_tools'] = nil
  package.loaded['base_tools.version'] = version
  local plugin = require('lint_tools')
  local options = { events = {}, root_markers = { 'lifecycle-root' } }
  local caller = vim.deepcopy(options)
  plugin.setup(options)
  assert(vim.deep_equal(caller, options), 'setup mutated caller configuration')
  local commands = vim.api.nvim_get_commands({})
  local handlers = vim.api.nvim_get_autocmds({})
  assert(not pcall(plugin.setup, false), 'setup(false) must reject an invalid configuration type')
  assert(vim.deep_equal(commands, vim.api.nvim_get_commands({})), 'Invalid setup replaced commands')
  assert(vim.deep_equal(handlers, vim.api.nvim_get_autocmds({})), 'Invalid setup replaced handlers')
  plugin.setup(caller)
  assert(#vim.api.nvim_get_autocmds({}) == #handlers, 'Repeated setup duplicated automatic handlers')
  print('lint-tools.nvim: setup input isolation, invalid configuration and registration lifetime passed')

  local configured = plugin.config()
  options.root_markers[1] = 'caller change'
  assert(plugin.config().root_markers[1] == 'lifecycle-root')
  for _, invalid in ipairs({
    { timeout = -1 },
    { concurrency = 1.5 },
    { unknown = true },
    { linters_by_ft = { lua = { 'bad name' } } },
    { linters = { ['bad name'] = {} } },
    { extra_linters = { false } },
    { root_markers = { '' } },
  }) do
    assert(not pcall(plugin.setup, invalid), vim.inspect(invalid))
  end
  assert(vim.deep_equal(configured, plugin.config()))
  plugin.disable()
  plugin.enable()
  assert(vim.deep_equal(configured, plugin.config()))
  vim.api.nvim_create_user_command('LintTools', function() end, { desc = 'personal lint command' })
  plugin.dispose()
  plugin.dispose()
  assert(plugin.config() == nil and #plugin.status() == 0)
  assert(vim.fn.exists('#LintTools') == 0)
  assert(vim.api.nvim_get_commands({}).LintTools)
  vim.api.nvim_del_user_command('LintTools')
  plugin.enable()
  assert(plugin.config().events[1] == 'BufWritePost')
  plugin.dispose()
end)

test.run()
