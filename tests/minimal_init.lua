vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.opt.swapfile = false
vim.opt.runtimepath:append(vim.env.BASE_TOOLS_PATH or "../base-tools.nvim")
