local test = require('base_tools.test')

test.it('checks ownership, completion, fallback menu and dispatch', function()
  local plugin = require('lint_tools')
  local api = vim.api
  local calls = 0
  api.nvim_create_user_command('LintTools', function()
    calls = calls + 1
  end, { desc = 'LintTools' })
  local ok, err = pcall(plugin.setup)
  assert(not ok and tostring(err):find('Command already exists', 1, true), tostring(err))
  assert(plugin.config() == nil and not api.nvim_get_commands({}).LintToolsRun)
  vim.cmd.LintTools()
  assert(calls == 1)
  api.nvim_del_user_command('LintTools')

  plugin.setup()
  plugin.setup({ events = {} })
  local commands = api.nvim_get_commands({})
  assert(commands.LintTools, 'setup must register the main command')
  for _, suffix in ipairs({ 'Run', 'Cancel', 'Enable', 'Disable', 'Info' }) do
    assert(not commands['LintTools' .. suffix], 'registered a legacy top-level command')
  end

  local candidates = vim.fn.getcompletion('LintTools ', 'cmdline')
  assert(vim.deep_equal(candidates, { 'run', 'cancel', 'enable', 'disable', 'info', 'menu' }), vim.inspect(candidates))
  assert(vim.deep_equal(vim.fn.getcompletion('LintTools d', 'cmdline'), { 'disable' }))

  local valid, failure = pcall(vim.cmd, 'LintTools disable extra')
  assert(not valid and tostring(failure):find('Wrong number of arguments', 1, true))
  vim.cmd('LintTools disable')
  local notification
  vim.notify = function(_, _, opts)
    notification = opts
  end
  vim.cmd('LintTools info')
  assert(notification.source == 'lint-tools' and notification.body:find('lint-tools: disabled', 1, true))
  vim.cmd('LintTools enable')
  vim.cmd('LintTools info')
  assert(notification.body:find('lint-tools: enabled', 1, true))

  -- Keep the menu deterministic: fall back to vim.ui.select when the optional adapter is absent.
  package.loaded['selection_tools.command_menu'] = nil
  package.preload['selection_tools.command_menu'] = function()
    error('unavailable')
  end
  local prompts = {}
  vim.ui.select = function(items, opts, on_choice)
    prompts[#prompts + 1] = opts.prompt
    assert(#items == 5, 'every subcommand must appear in the menu')
    for _, item in ipairs(items) do
      assert(item.label ~= item.id, 'menu entries must be labelled')
    end
    on_choice(items[4])
  end
  vim.cmd('LintTools')
  vim.cmd('LintTools menu')
  assert(#prompts == 2 and prompts[1] == 'LintTools', vim.inspect(prompts))
  vim.cmd('LintTools info')
  assert(notification.body:find('lint-tools: disabled', 1, true), 'a menu selection must run its subcommand')
  vim.cmd('LintTools enable')

  plugin.dispose()
  for _, name in ipairs({
    'LintTools',
    'LintToolsRun',
    'LintToolsCancel',
    'LintToolsEnable',
    'LintToolsDisable',
    'LintToolsInfo',
  }) do
    assert(not api.nvim_get_commands({})[name], 'dispose left ' .. name)
  end

  api.nvim_create_user_command('LintTools', function()
    calls = calls + 1
  end, { force = true })
  plugin.dispose()
  vim.cmd.LintTools()
  assert(calls == 2, 'dispose removed a replacement command')
  api.nvim_del_user_command('LintTools')

  plugin.setup()
  assert(api.nvim_get_commands({}).LintTools, 'setup after disposal must register the command again')
  plugin.dispose()
end)

test.it('uses the optional picker and ignores a selection after disposal', function()
  local plugin = require('lint_tools')
  plugin.setup()
  local choose
  package.loaded['selection_tools.command_menu'] = function(items, _, callback)
    choose = function()
      callback(items[3])
    end
  end
  vim.cmd.LintTools()
  plugin.dispose()
  choose()
  assert(plugin.config() == nil)
end)

test.run()
