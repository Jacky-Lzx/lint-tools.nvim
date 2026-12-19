local user_command = require('base_tools.user_command')
local context = require('lint_tools.context')
local M = {}
local registry = user_command.new({ context = context })

local function action(name, label)
  local function run()
    require('lint_tools')[name]()
  end
  return { name = name, nargs = 0, menu = { label = label, run = run }, run = run }
end

---@return fun()
function M.register()
  local active = true
  local function select(items, opts, on_choice)
    local ok, adapter = pcall(require, 'selection_tools.command_menu')
    local picker = ok and adapter or vim.ui.select
    return picker(items, opts, function(...)
      if active then
        on_choice(...)
      end
    end)
  end
  local unregister = registry.create_group('LintTools', {
    default = 'menu',
    menu = { select = select },
    actions = {
      action('run', 'Run the selected linters for the current buffer'),
      action('cancel', "Cancel the current buffer's pending and running checks"),
      action('enable', 'Enable linting'),
      action('disable', 'Disable linting and clear diagnostics'),
      action('info', 'Inspect configuration and recent results'),
    },
  }, { desc = 'Choose a lint tool or run a subcommand' })
  return function()
    active = false
    unregister()
  end
end

return M
