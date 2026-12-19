local version, dependency_error = require("lint_tools.requirements").check()
assert(version, "lint-tools.nvim: " .. (dependency_error or ""))

local owner = require("lint_tools.context").owner
local config = require("lint_tools.config")
local registry = require("base_tools.user_command").new({ context = owner })
local cleanups = {}
local M = {}
local engine
local function current()
  assert(engine, "Call require('lint_tools').setup() first")
  return engine
end
local function buffer(buf)
  return (not buf or buf == 0) and vim.api.nvim_get_current_buf() or buf
end

function M.run(opts)
  opts = opts or {}
  local names = opts.linters
  if type(names) == "string" then
    names = { names }
  end
  if names then
    assert(config.names(names))
  end
  current():run(buffer(opts.bufnr), names)
end

function M.cancel(buf)
  if engine then
    engine:cancel(buffer(buf))
  end
end

function M.disable(buf)
  if not engine then
    return
  end
  local e = current()
  if buf then
    buf = buffer(buf)
    e.disabled[buf] = true
  else
    e.enabled = false
  end
  e:cancel(buf, "lint disabled")
end

function M.enable(buf)
  if not engine then
    M.setup()
  end
  local e = current()
  if buf then
    e.disabled[buffer(buf)] = nil
  else
    e.enabled = true
  end
end

function M.status(buf)
  return engine and engine:status(buf == 0 and buffer(0) or buf) or {}
end

function M.config()
  return engine and vim.deepcopy(engine.opts) or nil
end

function M.info(buf)
  if (not buf or buf == 0) and vim.bo.filetype == "checkhealth" then
    local alternate = vim.fn.bufnr("#")
    if alternate > 0 and vim.api.nvim_buf_is_loaded(alternate) and vim.bo[alternate].buftype == "" then
      buf = alternate
    end
  end
  local spans = {}
  local lines = { "lint-tools: " .. (current().enabled and "enabled" or "disabled") }
  if current().disabled[buffer(buf)] then
    lines[#lines + 1] = "Buffer override: disabled"
  end
  local ft = vim.bo[buffer(buf)].filetype
  lines[#lines + 1] = "Selected: " .. table.concat(current().opts.linters_by_ft[ft] or {}, ", ")
  lines[#lines + 1] = "Extra: " .. table.concat(current().opts.extra_linters, ", ")
  for _, item in ipairs(M.status(buffer(buf))) do
    lines[#lines + 1] = ("%s: %s%s"):format(item.name, item.status, item.reason and (" — " .. item.reason) or "")
    if item.command then
      local prefix, value = "  argv: ", vim.inspect(item.command)
      local start = #table.concat(lines, "\n") + 1 + #prefix
      lines[#lines + 1] = prefix .. value
      spans[#spans + 1] = { start = start, finish = start + #value, filetype = "lua" }
      lines[#lines + 1] = "  cwd: " .. tostring(item.cwd)
    end
    if item.duration_ms then
      lines[#lines + 1] = ("  %d ms; exit %s; diagnostics %s; other-file results ignored %s"):format(
        item.duration_ms,
        tostring(item.exit_code),
        tostring(item.count or 0),
        tostring(item.ignored_files or 0)
      )
    end
    if item.status == "error" and item.stderr and item.stderr ~= "" then
      lines[#lines + 1] = "  stderr: " .. item.stderr
    end
  end
  local text = table.concat(lines, "\n")
  owner:notify(text, vim.log.levels.INFO, { title = "LintTools info", body = text, markdown = false, spans = spans })
  return text
end

function M.dispose()
  if engine then
    engine:cancel(nil, "disposed")
  end
  engine = nil
  pcall(vim.api.nvim_del_augroup_by_name, "LintTools")
  for _, cleanup in ipairs(cleanups) do
    cleanup()
  end
  cleanups = {}
end

local function menu_select(items, opts, on_choice)
  local ok, adapter = pcall(require, "selection_tools.command_menu")
  local select = ok and adapter or vim.ui.select
  return select(items, opts, on_choice)
end

local actions = {
  { name = "run", label = "Run the selected linters for the current buffer", run = function() M.run() end },
  { name = "cancel", label = "Cancel the current buffer's pending and running checks", run = function() M.cancel() end },
  { name = "enable", label = "Enable linting", run = function() M.enable() end },
  { name = "disable", label = "Disable linting and clear diagnostics", run = function() M.disable() end },
  { name = "info", label = "Inspect configuration and recent results", run = function() M.info() end },
}

function M.setup(opts)
  local resolved = config.options:resolve(opts)

  cleanups = {
    registry.create_group("LintTools", {
      default = "menu",
      menu = { select = menu_select },
      actions = vim.tbl_map(function(action)
        return {
          name = action.name,
          nargs = 0,
          menu = { label = action.label, run = action.run },
          run = action.run,
        }
      end, actions),
    }, { desc = "Choose a lint tool or run a subcommand" }),
  }
  if engine then
    engine:cancel(nil, "setup replaced")
  end
  engine = require("lint_tools.scheduler").new(resolved)
  local group = vim.api.nvim_create_augroup("LintTools", { clear = true })
  if #resolved.events > 0 then
    vim.api.nvim_create_autocmd(resolved.events, {
      group = group,
      callback = function(ev)
        M.run({ bufnr = ev.buf })
      end,
    })
  end
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP", "BufFilePost", "FileType" }, {
    group = group,
    callback = function(ev)
      engine:cancel(ev.buf, "buffer changed")
    end,
  })
  vim.api.nvim_create_autocmd({ "BufUnload", "BufWipeout" }, {
    group = group,
    callback = function(ev)
      engine:cancel(ev.buf, "buffer unloaded")
      engine.states[ev.buf], engine.disabled[ev.buf] = nil, nil
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      engine:cancel(nil, "editor exit")
    end,
  })
end

return M
