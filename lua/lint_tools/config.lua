local validators = require("base_tools.config.validators")
local positive = validators.integer(1)
local strings = validators.list_of(validators.nonempty_string())

local function name(value)
  return type(value) == "string" and value:match("^[%w_-]+$") ~= nil, "invalid linter name"
end

local names = validators.list_of(name)
local fields = {
  enabled = { default = true, validate = validators.type("boolean") },
  events = { default = { "BufWritePost" }, replace = true, validate = strings },
  concurrency = { default = 2, validate = positive },
  timeout = { default = 10000, validate = positive },
  max_file_size = { default = 1024 * 1024, validate = positive },
  max_output = { default = 1024 * 1024, validate = positive },
  root_markers = {
    default = { ".git", "pyproject.toml", "Package.swift", "project.godot", "Cargo.toml" },
    replace = true,
    validate = strings,
  },
  linters_by_ft = { default = {}, replace = true, validate = validators.map_of(names, validators.type("string")) },
  linters = { default = {}, replace = true, validate = validators.map_of(validators.type("table"), name) },
  extra_linters = { default = {}, replace = true, validate = names },
}

local config = require("base_tools.config").new(fields, { context = require("lint_tools.context").owner })
local M = { names = names }

function M.normalize(opts)
  local result = config:resolve(opts)
  for key in pairs(result) do
    assert(fields[key], "Unknown lint-tools option: " .. tostring(key))
  end
  return result
end

return M
