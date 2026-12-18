local M = {}
-- Cancel individual handles so every exit can release its scheduler slot.
local group = require("base_tools.process").new({ context = require("lint_tools.context").owner })

-- Always deliver once on the main loop, including spawn failures. Output is
-- bounded while reading, rather than after vim.system has collected it all.
function M.start(command, opts, done)
  local output, size, failure = { stdout = {}, stderr = {} }, 0
  local process
  local function read(stream)
    return function(err, data)
      if err then
        failure = failure or tostring(err)
      end
      if not data or failure then
        return
      end
      size = size + #data
      if size > opts.max_output then
        failure = "output exceeds max_output"
        vim.schedule(function()
          if process then
            pcall(process.kill, process, 9)
          end
        end)
      else
        output[stream][#output[stream] + 1] = data
      end
    end
  end
  process = group:run(command, {
    cwd = opts.cwd,
    env = opts.env,
    stdin = opts.input,
    timeout = opts.timeout,
    text = true,
    stdout = read("stdout"),
    stderr = read("stderr"),
  }, function(exit, launch_error)
    if launch_error then
      done({ error = launch_error, stdout = "", stderr = "" })
      return
    end
    done({
      code = exit.code,
      signal = exit.signal,
      stdout = table.concat(output.stdout),
      stderr = table.concat(output.stderr),
      error = failure or (exit.code == 124 and "timeout" or nil),
    })
  end)
  return process
end

return M
