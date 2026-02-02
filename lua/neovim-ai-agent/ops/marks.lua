local Point = require("neovim-ai-agent.geo").Point
local nsid = vim.api.nvim_create_namespace("neovim-ai-agent.marks")

--- @class neovim-ai-agent.Mark
--- @field id any
--- @field buffer number
--- @field nsid any
local Mark = {}
Mark.__index = Mark

--- @param range neovim-ai-agent.Range
--- @return neovim-ai-agent.Mark
function Mark.mark_above_range(range)
  local buffer = range.buffer
  local start = range.start
  local line, _ = start:to_vim()
  local above = line == 0 and line or line - 1

  local id = nil
  if above == line then
    id = vim.api.nvim_buf_set_extmark(buffer, nsid, above, 0, {})
  else
    local text = vim.api.nvim_buf_get_lines(buffer, above, above + 1, false)[1]
    local ending = #text
    id = vim.api.nvim_buf_set_extmark(buffer, nsid, above, ending, {})
  end

  return setmetatable({
    id = id,
    buffer = buffer,
    nsid = nsid,
  }, Mark)
end

function Mark:is_valid()
  local pos = vim.api.nvim_buf_get_extmark_by_id(self.buffer, self.nsid, self.id, {})
  return #pos > 0
end

--- @param buffer number
--- @param point neovim-ai-agent.Point
--- @return neovim-ai-agent.Mark
function Mark.mark_point(buffer, point)
  local line, col = point:to_vim()
  local id = vim.api.nvim_buf_set_extmark(buffer, nsid, line, col, {})

  return setmetatable({
    id = id,
    buffer = buffer,
    nsid = nsid,
  }, Mark)
end

--- @param lines string[]
function Mark:set_virtual_text(lines)
  local pos = vim.api.nvim_buf_get_extmark_by_id(self.buffer, nsid, self.id, {})
  assert(#pos > 0, "extmark is broken.  it does not exist")
  local row, col = pos[1], pos[2]

  local formatted_lines = {}
  for _, line in ipairs(lines) do
    table.insert(formatted_lines, {
      { line, "DiagnosticInfo" },
    })
  end

  vim.api.nvim_buf_set_extmark(self.buffer, nsid, row, col, {
    id = self.id,
    virt_lines = formatted_lines,
  })
end

function Mark:delete()
  vim.api.nvim_buf_del_extmark(self.buffer, nsid, self.id)
end

return Mark
