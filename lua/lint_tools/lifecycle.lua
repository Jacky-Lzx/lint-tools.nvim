local api = vim.api
local commands = require('lint_tools.commands')
local scheduler = require('lint_tools.scheduler')

local M = {}

local cleanup, current, owned_group

function M.get()
  return current
end

-- Stage new handlers alongside the live ones until every registration succeeds.
function M.install(opts)
  local engine = scheduler.new(opts)
  local existing = vim.fn.exists('#LintTools') == 1
  local group = api.nvim_create_augroup('LintTools', { clear = false })
  local owns_group = not existing or owned_group == group
  local ids = {}
  local active = false

  local function on(events, callback)
    ids[#ids + 1] = api.nvim_create_autocmd(events, {
      group = group,
      callback = function(ev)
        if active then
          callback(ev.buf)
        end
      end,
    })
  end

  local function release(remove_group)
    active = false
    for _, id in ipairs(ids) do
      pcall(api.nvim_del_autocmd, id)
    end

    if owns_group and remove_group then
      local ok, remaining = pcall(api.nvim_get_autocmds, { group = group })
      if ok and #remaining == 0 then
        api.nvim_del_augroup_by_id(group)
      end
    end
  end

  local ok, unregister = pcall(function()
    on({ 'TextChanged', 'TextChangedI', 'TextChangedP', 'BufFilePost', 'FileType' }, function(buf)
      engine:cancel(buf, 'buffer changed')
    end)
    on({ 'BufUnload', 'BufWipeout' }, function(buf)
      engine:cancel(buf, 'buffer unloaded')
      engine.states[buf], engine.disabled[buf] = nil, nil
    end)
    on('VimLeavePre', function()
      engine:cancel(nil, 'editor exit')
    end)

    if #opts.events > 0 then
      on(opts.events, function(buf)
        if engine.enabled and not engine.disabled[buf] and vim.api.nvim_buf_is_loaded(buf) then
          engine:run(buf)
        end
      end)
    end

    return commands.register()
  end)

  if not ok then
    release(not existing)
    error(unregister, 0)
  end

  if cleanup then
    cleanup('setup replaced')
  end
  active = true
  current = engine
  owned_group = owns_group and group or nil

  cleanup = function(reason)
    release(true)
    unregister()
    engine:close(reason)
  end
end

function M.dispose()
  if cleanup then
    cleanup('disposed')
    cleanup, current, owned_group = nil, nil, nil
  end
end

return M
