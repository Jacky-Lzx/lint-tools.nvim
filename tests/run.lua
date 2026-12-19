local test = dofile(vim.fs.dirname(arg[0]) .. '/bootstrap.lua')

test.run({
  fixtures = {
    ['base-tools.nvim'] = {
      repository = 'Jacky-Lzx/base-tools.nvim',
      revision = '37b0bd453a1bab7f04bf43de18a5ac07a20c0481',
    },
  },
})
