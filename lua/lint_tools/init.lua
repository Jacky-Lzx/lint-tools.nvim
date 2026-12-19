local version, dependency_error = require('lint_tools.requirements').check()
assert(version, 'lint-tools.nvim: ' .. (dependency_error or ''))

local context = require('lint_tools.context')
local config = require('lint_tools.config')
local lifecycle = require('lint_tools.lifecycle')
local M = { version = require('lint_tools.version') }

local function current()
  local engine = lifecycle.get()
  assert(engine, "Call require('lint_tools').setup() first")
  return engine
end
local function buffer(buf)
  return (not buf or buf == 0) and vim.api.nvim_get_current_buf() or buf
end

---@param opts? {bufnr?: integer, linters?: string|string[]}
function M.run(opts)
  opts = opts or {}
  local names = opts.linters
  if type(names) == 'string' then
    names = { names }
  end
  if names then
    assert(config.names(names))
  end
  current():run(buffer(opts.bufnr), names)
end

---@param buf? integer
function M.cancel(buf)
  local engine = lifecycle.get()
  if engine then
    engine:cancel(buffer(buf))
  end
end

---@param buf? integer
function M.disable(buf)
  if not lifecycle.get() then
    return
  end
  local e = current()
  if buf then
    buf = buffer(buf)
    e.disabled[buf] = true
  else
    e.enabled = false
  end
  e:cancel(buf, 'lint disabled')
end

---@param buf? integer
function M.enable(buf)
  if not lifecycle.get() then
    M.setup()
  end
  local e = current()
  if buf then
    e.disabled[buffer(buf)] = nil
  else
    e.enabled = true
  end
end

---@param buf? integer
---@return lint_tools.Status[]
function M.status(buf)
  local engine = lifecycle.get()
  return engine and engine:status(buf == 0 and buffer(0) or buf) or {}
end

---@return lint_tools.Options?
function M.config()
  return lifecycle.get() and config.options:get() or nil
end

---@param buf? integer
---@return string
function M.info(buf)
  if (not buf or buf == 0) and vim.bo.filetype == 'checkhealth' then
    local alternate = vim.fn.bufnr('#')
    if alternate > 0 and vim.api.nvim_buf_is_loaded(alternate) and vim.bo[alternate].buftype == '' then
      buf = alternate
    end
  end
  local text, spans = require('lint_tools.display').info(current(), buffer(buf))
  context:notify(
    text:match('^[^\n]+'),
    vim.log.levels.INFO,
    { title = 'LintTools info', body = text, markdown = false, spans = spans }
  )
  return text
end

---Release owned commands, jobs and handlers. Cold queries stay passive.
function M.dispose()
  lifecycle.dispose()
  config.options:reset()
end

---@param opts? lint_tools.Options
---@return table plugin
function M.setup(opts)
  config.options:configure(opts, lifecycle.install)
  return M
end

return M
