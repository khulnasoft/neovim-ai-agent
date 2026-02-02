local Request = require("neovim-ai-agent.request")
local editor = require("neovim-ai-agent.editor.treesitter")
local geo = require("neovim-ai-agent.geo")
local Point = geo.Point
local Mark = require("neovim-ai-agent.ops.marks")
local RequestStatus = require("neovim-ai-agent.ops.request_status")

--- @param context neovim-ai-agent.RequestContext
--- @param response string
local function apply_implementation(context, response)
  local mark = context.marks.code_placement
  local point = Point.from_mark(mark)
  local buffer = context.buffer

  local row, col = point:to_vim()
  local lines = vim.split(response, "\n")
  
  -- Add a newline if needed
  table.insert(lines, "")
  
  vim.api.nvim_buf_set_text(buffer, row, col, row, col, lines)
end

--- @param context neovim-ai-agent.RequestContext
local function implement(context)
  local buffer = context.buffer
  local cursor = Point:from_cursor()
  local logger = context.logger:set_area("ops.implement")

  -- 1. Intent Detection via Treesitter
  local fn_call = editor.fn_call(context, cursor)
  local containing_fn = editor.containing_function(context, cursor)

  local mode = "general"
  if fn_call then
    mode = "implement_function"
    logger:info("Intent detected: Implementing function call")
  elseif containing_fn then
    mode = "refactor_function"
    logger:info("Intent detected: Refactoring containing function")
  else
    logger:info("Intent detected: General implementation")
  end

  -- 2. Setup Marks and Status
  local placement_mark = Mark.mark_above_range(geo.Range:new(buffer, cursor, cursor))
  context.marks.code_placement = placement_mark

  local status = RequestStatus.new(200, 3, "AI Agent: " .. mode, placement_mark)
  status:start()
  status:push("Analyzing code structure...")

  local request = Request.new(context)
  
  -- 3. Prompt Construction based on Intent
  if mode == "implement_function" then
    request:add_prompt_content("The user wants to implement the function call at the current cursor.")
  elseif mode == "refactor_function" then
    request:add_prompt_content("The user wants to refactor the following function.")
  else
    request:add_prompt_content("The user wants to generate code at the current location.")
  end

  -- 4. Execute
  request:start({
    on_stdout = function(line)
      status:push(line)
    end,
    on_complete = function(status_code, response)
      status:stop()
      if status_code == "success" then
        vim.schedule(function()
          apply_implementation(context, response)
          placement_mark:delete()
        end)
      else
        logger:error("Request failed")
      end
    end
  })

  return request
end

return implement
