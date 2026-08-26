return {
  {
    "ethanholz/nvim-lastplace",
    event = "BufReadPre",
    config = function()
      require("nvim-lastplace").setup()
    end,
  },
  {
    "stevearc/conform.nvim",
    -- event = 'BufWritePre', -- uncomment for format on save
    opts = require "configs.conform",
  },
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },
  -- Smooth scrolling
  {
    "karb94/neoscroll.nvim",
    event = "BufRead",
    config = function()
      require("neoscroll").setup({
        mappings = { "<C-u>", "<C-d>", "<C-b>", "<C-f>" },
        duration_multiplier = 0.6,
        hide_cursor = true,
        stop_eof = true,
        respect_scrolloff = true,
        cursor_scrolls_alone = true,
      })
    end,
  },
  {
    "github/copilot.vim",
    event = "InsertEnter",
    config = function()
      -- Start Copilot automatically when entering insert mode
      if not Copilot_loaded then
        Copilot_loaded = true
        vim.cmd("Copilot")
      end

      vim.g.copilot_no_tab_map = true  -- disable default Tab mapping

      -- vim.api.nvim_set_keymap("i", "<A-l>", 'copilot#Accept("<CR>")', { expr = true, silent = true })
      vim.keymap.set('i', '<A-l>', 'copilot#Accept("\\<S-Tab>")', { expr = true, replace_keycodes = false })
      vim.keymap.set('i', '<A-j>', 'copilot#Next()', { expr = true, silent = true })
      vim.keymap.set('i', '<A-k>', 'copilot#Previous()', { expr = true, silent = true })
    end,
  },
  {
    "nickjvandyke/opencode.nvim",
    event = "InsertEnter",
    version = "*", -- Latest stable release
    config = function()
      ---@type opencode.Opts
      vim.g.opencode_opts = {
        -- Your configuration, if any; goto definition on the type for details
      }
  
      -- Recommended/example keymaps
      vim.keymap.set({ "n", "x" }, "<A-i>",   function() require("opencode").ask("@this: ") end,                    { desc = "Ask OpenCode…" })
      -- vim.keymap.set({ "n", "x" }, "<C-x>",   function() require("opencode").select() end,                          { desc = "Select OpenCode…" })
      vim.keymap.set({ "n", "x" }, "<A-o>",      function() return require("opencode").operator("@this ") end,         { desc = "Append range to OpenCode", expr = true })
      vim.keymap.set({ "n" },      "<A-o>",     function() return require("opencode").operator("@this ") .. "_" end,  { desc = "Append line to OpenCode", expr = true })
      vim.keymap.set({ "n" },      "<S-C-u>", function() require("opencode").command("session.half.page.up") end,   { desc = "Scroll OpenCode up" })
      vim.keymap.set({ "n" },      "<S-C-d>", function() require("opencode").command("session.half.page.down") end, { desc = "Scroll OpenCode down" })
    end,
  },
}

