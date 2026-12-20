local test = dofile(vim.fs.dirname(arg[0]) .. '/bootstrap.lua')

test.run({
  fixtures = {
    ['base-tools.nvim'] = {
      repository = 'Jacky-Lzx/base-tools.nvim',
      revision = '4c0ffda2577908828e747a48e95dd136e14454a6',
    },
  },
})
