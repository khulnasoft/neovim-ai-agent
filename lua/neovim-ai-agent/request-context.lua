local Logger = require("neovim-ai-agent.logger.logger")

--- @class neovim-ai-agent.RequestContext
--- @field md_file_names string[]
--- @field ai_context string[]
--- @field model string
--- @field tmp_file string
--- @field full_path string
--- @field buffer number
--- @field file_type string
--- @field marks table<string, neovim-ai-agent.Mark>
--- @field logger neovim-ai-agent.Logger
--- @field xid number
--- @field range neovim-ai-agent.Range?
--- @field operation string?
--- @field _agent neovim-ai-agent.State
local RequestContext = {}
RequestContext.__index = RequestContext

--- @param _agent neovim-ai-agent.State
--- @param xid number
--- @return neovim-ai-agent.RequestContext
function RequestContext.from_current_buffer(_agent, xid)
  local buffer = vim.api.nvim_get_current_buf()
  local full_path = vim.api.nvim_buf_get_name(buffer)
  local file_type = vim.bo[buffer].ft

  if file_type == "typescriptreact" then
    file_type = "typescript"
  end

  local mds = {}
  for _, md in ipairs(_agent.md_files) do
    table.insert(mds, md)
  end

  return setmetatable({
    _agent = _agent,
    md_file_names = mds,
    ai_context = {},
    tmp_file = os.tmpname(),
    buffer = buffer,
    full_path = full_path,
    file_type = file_type,
    logger = Logger:set_id(xid),
    xid = xid,
    model = _agent.model,
    marks = {},
  }, RequestContext)
end

--- @param md_file_name string
--- @return self
function RequestContext:add_md_file_name(md_file_name)
  table.insert(self.md_file_names, md_file_name)
  return self
end

--- @param md_file_name string
function RequestContext:_read_md_file(md_path)
    local file = io.open(md_path, "r")
    if file then
        local content = file:read("*a")
        file:close()
        self.logger:info(
          "Context#adding md file to the context",
          "md_path",
          md_path
        )
        table.insert(self.ai_context, content)
    end
end

function RequestContext:_read_md_files()
  local cwd = vim.uv.cwd()
  local dir = vim.fn.fnamemodify(self.full_path, ":h")

  while dir:find(cwd, 1, true) == 1 do
    for _, md_file_name in ipairs(self.md_file_names) do
      local md_path = dir .. "/" .. md_file_name
      self:_read_md_file(md_path)
    end

    if dir == cwd then
      break
    end

    dir = vim.fn.fnamemodify(dir, ":h")
  end
end

--- @return string[]
function RequestContext:content()
  return self.ai_context
end

--- @param prompt string
function RequestContext:save_prompt(prompt)
  local prompt_file = self.tmp_file .. "-prompt"
  local file = io.open(prompt_file, "w")
  if file then
    file:write(prompt)
    file:close()
    self.logger:debug("saved prompt to file", "path", prompt_file)
  else
    self.logger:error("failed to save prompt", "path", prompt_file)
  end
end

--- @return self
function RequestContext:finalize()
  self:_read_md_files()
  -- Placeholder for prompt gathering logic
  return self
end

function RequestContext:clear_marks()
  for _, mark in pairs(self.marks) do
    mark:delete()
  end
end

return RequestContext
