local test = require('base_tools.test')

test.it('checks Markdown links, Lua examples, help tags and native setup', require('base_tools.test.docs').check)

test.it('documents every registered action, option and public operation', function()
  local help = table.concat(vim.fn.readfile('doc/lint-tools.txt'), '\n')
  local lint = require('lint_tools').setup()
  for _, action in ipairs(vim.fn.getcompletion('LintTools ', 'cmdline')) do
    assert(help:find(action == 'menu' and ':LintTools [menu]' or ':LintTools ' .. action, 1, true), action)
  end
  for key in pairs(lint.config()) do
    assert(help:find(key, 1, true), key)
  end
  for key in pairs(lint) do
    assert(help:find('lint.' .. key, 1, true), key)
  end
  lint.dispose()
end)

test.run()
