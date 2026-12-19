local M = {}

function M.info(engine, buf)
  local spans = {}
  local lines = { 'lint-tools: ' .. (engine.enabled and 'enabled' or 'disabled') }
  if engine.disabled[buf] then
    lines[#lines + 1] = 'Buffer override: disabled'
  end
  local ft = vim.bo[buf].filetype
  lines[#lines + 1] = 'Selected: ' .. table.concat(engine.opts.linters_by_ft[ft] or {}, ', ')
  lines[#lines + 1] = 'Extra: ' .. table.concat(engine.opts.extra_linters, ', ')
  for _, item in ipairs(engine:status(buf)) do
    lines[#lines + 1] = ('%s: %s%s'):format(item.name, item.status, item.reason and (' — ' .. item.reason) or '')
    if item.command then
      local prefix, value = '  argv: ', vim.inspect(item.command)
      local start = #table.concat(lines, '\n') + 1 + #prefix
      lines[#lines + 1] = prefix .. value
      spans[#spans + 1] = { start = start, finish = start + #value, filetype = 'lua' }
      lines[#lines + 1] = '  cwd: ' .. tostring(item.cwd)
    end
    if item.duration_ms then
      lines[#lines + 1] = ('  %d ms; exit %s; diagnostics %s; other-file results ignored %s'):format(
        item.duration_ms,
        tostring(item.exit_code),
        tostring(item.count or 0),
        tostring(item.ignored_files or 0)
      )
    end
    if item.status == 'error' and item.stderr and item.stderr ~= '' then
      lines[#lines + 1] = '  stderr: ' .. item.stderr
    end
  end
  return table.concat(lines, '\n'), spans
end

return M
