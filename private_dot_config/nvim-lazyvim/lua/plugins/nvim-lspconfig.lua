local auto_format = false

return {
  "neovim/nvim-lspconfig",
  -- other settings removed for brevity
  opts = {
    ---@type table<string, vim.lsp.Config>
    servers = {
      eslint = {
        settings = {
          -- helps eslint find the eslintrc when it's placed in a subfolder instead of the cwd root
          workingDirectories = { mode = "auto" },
          format = auto_format,
        },
      },

      qmlls = {
        cmd = { "qmlls", "-E" },
        filetypes = { "qml", "qmljs" },
        -- root_dir = function(bufnr, on_dir)
        -- return require("lspconfig.util").root_pattern(".qmlls.ini", "shell.qml", "CMakeLists.txt", ".git")(fname)
        -- end,
      },

      vtsls = {
        settings = {
          -- complete_function_calls = true,
          -- vtsls = {
          --   enableMoveToFileCodeAction = true,
          --   autoUseWorkspaceTsdk = true,
          --   experimental = {
          --     maxInlayHintLength = 30,
          --     completion = {
          --       enableServerSideFuzzyMatch = true,
          --     },
          --   },
          -- },
          typescript = {
            tsserver = {
              maxTsServerMemory = 6144,
              nodePath = "~/.local/share/fnm/node-versions/v24.13.0/installation/bin/node",
            },
            -- updateImportsOnFileMove = { enabled = "always" },
            -- suggest = {
            --   completeFunctionCalls = true,
            -- },
            -- inlayHints = {
            --   enumMemberValues = { enabled = true },
            --   functionLikeReturnTypes = { enabled = true },
            --   parameterNames = { enabled = "literals" },
            --   parameterTypes = { enabled = true },
            --   propertyDeclarationTypes = { enabled = true },
            --   variableTypes = { enabled = false },
            -- },
          },
        },
      },
    },
    setup = {
      eslint = function()
        if not auto_format then
          return
        end

        local formatter = LazyVim.lsp.formatter({
          name = "eslint: lsp",
          primary = false,
          priority = 200,
          filter = "eslint",
        })

        -- register the formatter with LazyVim
        LazyVim.format.register(formatter)
      end,
    },
  },
}
