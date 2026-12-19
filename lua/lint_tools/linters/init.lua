local snapshots = require('lint_tools.snapshot')
local M = {}

---Resolve static overrides without running project callbacks during health checks.
function M.resolve(name, overrides)
  local ok, builtin = pcall(require, 'lint_tools.linters.' .. name)
  if not ok and not overrides[name] then
    return nil, 'unknown linter: ' .. name
  end
  return vim.tbl_extend('force', ok and builtin or {}, overrides[name] or {})
end

---Return the command and its parser definition, or nil and a skip reason.
function M.prepare(name, overrides, ctx)
  local definition = assert(M.resolve(name, overrides))
  if definition.condition and not definition.condition(ctx) then
    return nil, 'condition returned false'
  end
  if definition.prepare then
    definition = vim.tbl_extend('force', definition, definition.prepare(ctx))
  end
  assert(type(definition.parser) == 'function', 'missing parser')
  assert(definition.stdin == nil or type(definition.stdin) == 'boolean', 'stdin must be boolean')
  assert(
    definition.timeout == nil or (type(definition.timeout) == 'number' and definition.timeout > 0),
    'invalid timeout'
  )
  assert(
    definition.stream == nil or vim.list_contains({ 'stdout', 'stderr', 'both' }, definition.stream),
    'invalid stream'
  )
  if not definition.stdin and (ctx.filename == '' or ctx.modified) then
    return nil, 'linter requires a saved, unmodified file'
  end
  if not definition.stdin then
    ctx.file_stamp = snapshots.stamp(ctx.filename)
    assert(ctx.file_stamp, 'input file is unavailable')
  end
  local function evaluate(value)
    if type(value) == 'function' then
      return value(ctx)
    end
    return value
  end
  ctx.cwd = evaluate(definition.cwd) or ctx.root
  assert(type(ctx.cwd) == 'string' and ctx.cwd ~= '', 'cwd must be a directory string')
  local command = evaluate(definition.cmd)
  assert(type(command) == 'string' and command ~= '', 'missing command')
  if vim.fn.executable(command) ~= 1 then
    return nil, 'executable not found: ' .. command
  end
  local argv = { command }
  local args = evaluate(definition.args) or {}
  assert(type(args) == 'table' and vim.islist(args), 'args must be a list')
  for _, arg in ipairs(args) do
    local value = evaluate(arg)
    assert(type(value) == 'string', 'arguments must be strings')
    argv[#argv + 1] = value
  end
  if not definition.stdin and definition.append_fname ~= false then
    argv[#argv + 1] = ctx.filename
  end

  return argv, definition
end

return M
