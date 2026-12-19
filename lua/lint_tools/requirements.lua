local M = {}
local REQUIRED_BASE_TOOLS = '^0.1.27'

function M.check()
  if vim.fn.has('nvim-0.13') == 0 then
    return nil, 'Neovim 0.13+ is required'
  end

  local ok, dependency = pcall(function()
    require('base_tools')
    return require('base_tools.dependency')
  end)
  if not ok then
    return nil, ('Could not load base-tools.nvim %s. %s'):format(REQUIRED_BASE_TOOLS, dependency)
  end

  local version, err = dependency.check('base_tools', REQUIRED_BASE_TOOLS)
  if not version then
    return nil, 'base-tools.nvim ' .. err
  end
  return version
end

return M
