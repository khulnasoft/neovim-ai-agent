local geo = require("neovim-ai-agent.geo")
local Logger = require("neovim-ai-agent.logger.logger")
local Range = geo.Range

local M = {}

local function_query = "neovim-ai-agent-function"
local fn_call_query = "neovim-ai-agent-fn-call"

local function tree_root(buffer, lang)
  local ok, parser = pcall(vim.treesitter.get_parser, buffer, lang)
  if not ok then
    return nil
  end

  local tree = parser:parse()[1]
  return tree:root()
end

--- @param context neovim-ai-agent.RequestContext
--- @param cursor neovim-ai-agent.Point
--- @return any | nil
function M.fn_call(context, cursor)
  local buffer = context.buffer
  local lang = context.file_type
  local logger = context.logger:set_area("treesitter")
  local root = tree_root(buffer, lang)
  if not root then
    logger:error("unable to find tree root", "buffer", buffer, "lang", lang)
    return nil
  end

  local ok, query = pcall(vim.treesitter.query.get, lang, fn_call_query)
  if not ok or query == nil then
    logger:error("unable to get the fn_call_query", "lang", lang)
    return nil
  end

  local found = nil
  for _, match, _ in query:iter_matches(root, buffer, 0, -1, { all = true }) do
    for _, nodes in pairs(match) do
      for _, node in ipairs(nodes) do
        local range = Range:from_ts_node(node, buffer)
        if range:contains(cursor) then
          found = node
          goto end_of_loops
        end
      end
    end
  end
  ::end_of_loops::

  logger:debug("treesitter#fn_call", "found", found ~= nil)
  return found
end

--- @class neovim-ai-agent.treesitter.Function
--- @field function_range neovim-ai-agent.Range
--- @field function_node any
--- @field body_range neovim-ai-agent.Range?
--- @field body_node any?
local Function = {}
Function.__index = Function

function Function:replace_text(replace_with)
  self.function_range:replace_text(replace_with)
end

function Function.from_ts_node(ts_node, cursor, context)
  local ok, query = pcall(vim.treesitter.query.get, context.file_type, function_query)
  local logger = context.logger:set_area("Function")
  if not ok or query == nil then
    logger:fatal("failed to get function query")
  end

  local func = {}
  for id, node, _ in query:iter_captures(ts_node, context.buffer, 0, -1, { all = true }) do
    local range = Range:from_ts_node(node, context.buffer)
    local name = query.captures[id]
    if range:contains(cursor) then
      if name == "context.function" then
        func.function_node = node
        func.function_range = range
      elseif name == "context.body" then
        func.body_node = node
        func.body_range = range
      end
    end
  end

  logger:assert(func.function_node ~= nil, "function_node not found")
  return setmetatable(func, Function)
end

--- @param context neovim-ai-agent.RequestContext
--- @param cursor neovim-ai-agent.Point
--- @return neovim-ai-agent.treesitter.Function?
function M.containing_function(context, cursor)
  local buffer = context.buffer
  local lang = context.file_type
  local logger = context.logger:set_area("treesitter")

  local root = tree_root(buffer, lang)
  if not root then return nil end

  local ok, query = pcall(vim.treesitter.query.get, lang, function_query)
  if not ok or query == nil then return nil end

  local found_range = nil
  local found_node = nil
  for id, node, _ in query:iter_captures(root, buffer, 0, -1, { all = true }) do
    local range = Range:from_ts_node(node, buffer)
    local name = query.captures[id]
    if name == "context.function" and range:contains(cursor) then
      if not found_range or found_range:area() > range:area() then
        found_range = range
        found_node = node
      end
    end
  end

  if not found_node then return nil end
  return Function.from_ts_node(found_node, cursor, context)
end

return M
