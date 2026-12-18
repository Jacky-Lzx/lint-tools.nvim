local plugin = require("lint_tools")
local api = vim.api
local calls = 0
api.nvim_create_user_command("LintToolsInfo", function()
  calls = calls + 1
end, { desc = "LintToolsInfo" })
local ok, err = pcall(plugin.setup)
assert(not ok and tostring(err):find("Command already exists", 1, true), tostring(err))
assert(plugin.config() == nil and not api.nvim_get_commands({}).LintToolsRun)
vim.cmd.LintToolsInfo()
assert(calls == 1)
api.nvim_del_user_command("LintToolsInfo")

plugin.setup()
plugin.setup({ events = {} })
vim.cmd.LintToolsDisable()
local notification
vim.notify = function(_, _, opts)
  notification = opts
end
vim.cmd.LintToolsInfo()
assert(notification.source == "lint-tools" and notification.body:find("lint-tools: disabled", 1, true))
vim.cmd.LintToolsEnable()
vim.cmd.LintToolsInfo()
assert(notification.body:find("lint-tools: enabled", 1, true))
plugin.dispose()
for _, suffix in ipairs({ "Info", "Enable", "Disable", "Cancel", "Run" }) do
  assert(not api.nvim_get_commands({})["LintTools" .. suffix])
end
