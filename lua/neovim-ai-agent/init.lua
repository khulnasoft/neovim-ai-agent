local M = {}

-- Working Scopes Configuration
M.config = {
    restricted_paths = { "src/", "lua/" }, -- Areas the agent is allowed to touch
}

-- Virtual Text Namespace
local ns_id = vim.api.nvim_create_namespace("neovim_ai_agent")

--- Display status using Virtual Text
function M.show_status(line, text)
    vim.api.nvim_buf_set_extmark(0, ns_id, line, 0, {
        virt_text = { { "󱚧 " .. text, "Comment" } },
        virt_text_pos = "eol",
    })
end

--- The "Implement" Function
-- This is where the magic happens: streamlining requests to restricted areas.
function M.implement()
    local current_file = vim.fn.expand("%:p")
    local is_allowed = false
    
    for _, path in ipairs(M.config.restricted_paths) do
        if current_file:find(path) then
            is_allowed = true
            break
        end
    end

    if not is_allowed then
        print("❌ Error: Current file is outside of restricted scopes.")
        return
    end

    M.show_status(vim.fn.line(".") - 1, "Agent is thinking...")
    -- Integration with LLM would go here
end

function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
    
    vim.keymap.set("n", "<leader>ai", M.implement, { desc = "AI: Implement" })
    print("🚀 Neovim AI Agent (Done Right) initialized!")
end

return M
