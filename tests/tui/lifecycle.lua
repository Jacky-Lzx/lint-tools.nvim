local test = require('base_tools.test')

test.it('renders save diagnostics, invalidates on edit and coalesces burst saves without moving focus', function(t)
  local dir = t:tempdir()
  t:write_file(dir .. '/sample.sh', { 'if true; then', '  echo bad' })
  local term = t:terminal({
    cwd = dir,
    init = [[
      vim.diagnostic.config({ virtual_text = { prefix = 'LINT' }, signs = true })
      require('lint_tools').setup({ linters_by_ft = { sh = { 'bash' } } })
    ]],
  })
  term:command('edit sample.sh')
  term:command('setfiletype sh')
  local function focus()
    return term:lua('return {vim.api.nvim_get_current_buf(), vim.api.nvim_get_current_win()}')
  end
  local initial = focus()
  term:wait_text('if true; then')
  term:type(':write\r')
  term:wait_text('LINT')
  assert(term:lua("return require('lint_tools').status(0)[1].count") > 0)
  term:type('gg0Cecho clean')
  term:press('<Esc>')
  term:wait_text('echo clean')
  term:wait_mode('n')
  term:wait(function()
    return term:lua('return #vim.diagnostic.get(0)') == 0 and not term:screen():find('LINT', 1, true)
  end, 'Edit left stale diagnostics')
  term:type((':write\r'):rep(3))
  term:wait(function()
    return term:lua([[
      local state = require('lint_tools').status(0)[1]
      return not vim.bo.modified and state.status == 'done' and state.count == 0 and #vim.diagnostic.get(0) == 0
    ]])
  end, 'Clean saves did not complete')
  test.eq(initial, focus())
  term:wait_mode('n')
  term:wait_text('echo clean')
  assert(not term:screen():find('LINT', 1, true))
end)

test.run()
