local Logger = require("neovim-ai-agent.logger.logger")
local Level = require("neovim-ai-agent.logger.level")
local get_id = require("neovim-ai-agent.id")
local RequestContext = require("neovim-ai-agent.request-context")
local implement_fn = require("neovim-ai-agent.ops.implement-fn")

local M = {}

--- @class neovim-ai-agent.State
--- @field model string
--- @field md_files string[]
--- @field restricted_paths string[]
--- @field __active_requests table<number, any>
local State = {}
State.__index = State

function State.new()
    local props = {
        model = "opencode/claude-sonnet-4-5",
        md_files = { "AGENTS.md", "PROGRESS.md", "README.md" },
        restricted_paths = { "src/", "lua/", "/Users/KhulnaSoft/projects/init.lua/" },
        __active_requests = {},
    }
    return setmetatable(props, State)
end

local _agent_state = State.new()

--- Execute the Smart Implement action
function M.implement()
    local xid = get_id()
    local context = RequestContext.from_current_buffer(_agent_state, xid)
    local logger = context.logger:set_area("main.implement")

    logger:info("Triggered implement")

    -- Check restricted paths (Skip if in development of this agent itself for testing)
    local is_allowed = false
    for _, path in ipairs(_agent_state.restricted_paths) do
        if context.full_path:find(path, 1, true) then
            is_allowed = true
            break
        end
    end

    if not is_allowed then
        logger:error("Access denied: Outside of restricted scopes", "path", context.full_path)
        print("❌ Error: Outside of restricted scopes.")
        return
    end

    -- Run the semantic implementation logic
    implement_fn(context)
end

function M.setup(opts)
    opts = opts or {}
    _agent_state.model = opts.model or _agent_state.model
    _agent_state.restricted_paths = opts.restricted_paths or _agent_state.restricted_paths
    
    vim.keymap.set("n", "<leader>ai", M.implement, { desc = "AI: Smart Implement" })
    
    -- Setup Logger
    Logger:configure({
        level = Level.DEBUG,
        type = "file",
        path = vim.fn.stdpath("cache") .. "/neovim-ai-agent.log",
        print_on_error = true,
    })

    print("🚀 Neovim AI Agent (Done Right) is live! <leader>ai to implement.")
end

return M
