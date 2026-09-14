{ config, ... }:
{
  flake.wrappers.neovim =
    {
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      lazygit = config.flake.wrappers.lazygit.wrap { inherit pkgs; };
      neovimConfig = pkgs.writeTextDir "init.lua" ''
        vim.g.mapleader = " "
        vim.g.maplocalleader = ","
        vim.g.autoformat = true
        vim.g.deprecation_warnings = false

        local opt = vim.opt
        opt.number = true
        opt.relativenumber = true
        opt.signcolumn = "yes"
        opt.cursorline = true
        opt.termguicolors = true
        opt.ignorecase = true
        opt.smartcase = true
        opt.splitbelow = true
        opt.splitright = true
        opt.scrolloff = 8
        opt.updatetime = 100
        opt.tabstop = 2
        opt.shiftwidth = 2
        opt.softtabstop = 2
        opt.expandtab = true
        opt.autoindent = true
        opt.backspace = "indent,eol,start"
        opt.clipboard = "unnamedplus"
        opt.undofile = true
        opt.completeopt = { "menu", "menuone", "noselect", "popup" }

        vim.cmd.packloadall()

        require("tokyonight").setup({
          style = "night",
          transparent = true,
          styles = {
            sidebars = "transparent",
            floats = "transparent",
          },
        })
        vim.cmd.colorscheme("tokyonight-night")

        require("nvim-web-devicons").setup()
        require("which-key").setup()
        require("Comment").setup()
        require("fidget").setup()
        require("lualine").setup({
          options = {
            globalstatus = true,
            theme = "tokyonight",
          },
        })
        require("telescope").setup()
        require("snacks").setup({
          terminal = {
            win = {
              position = "float",
            },
          },
        })

        local cmp = require("cmp")
        cmp.setup({
          preselect = cmp.PreselectMode.None,
          completion = {
            completeopt = "menu,menuone,noinsert",
          },
          snippet = {
            expand = function(args)
              vim.snippet.expand(args.body)
            end,
          },
          mapping = cmp.mapping.preset.insert({
            ["<C-n>"] = cmp.mapping.select_next_item(),
            ["<C-p>"] = cmp.mapping.select_prev_item(),
            ["<C-Space>"] = cmp.mapping.complete(),
            ["<C-e>"] = cmp.mapping.abort(),
            ["<CR>"] = cmp.mapping.confirm({ select = false }),
          }),
          sources = cmp.config.sources({
            { name = "nvim_lsp" },
            { name = "path" },
          }, {
            { name = "buffer", keyword_length = 3 },
          }),
          window = {
            completion = cmp.config.window.bordered(),
            documentation = cmp.config.window.bordered(),
          },
        })

        vim.filetype.add({
          extension = {
            slint = "slint",
          },
        })

        vim.api.nvim_create_autocmd("FileType", {
          group = vim.api.nvim_create_augroup("treesitter-start", { clear = true }),
          callback = function(args)
            pcall(vim.treesitter.start, args.buf)
          end,
        })

        vim.diagnostic.config({
          float = {
            border = "rounded",
            source = "if_many",
          },
          severity_sort = true,
          signs = true,
          underline = true,
          update_in_insert = false,
          virtual_text = {
            spacing = 2,
          },
        })

        local servers = {
          {
            name = "nixd",
            cmd = { "nixd" },
            settings = {
              nixd = {
                formatting = {
                  command = { "nixfmt" },
                },
              },
            },
          },
          {
            name = "marksman",
            cmd = { "marksman", "server" },
          },
          {
            name = "bashls",
            cmd = { "bash-language-server", "start" },
          },
          {
            name = "rust_analyzer",
            cmd = { "rust-analyzer" },
          },
          {
            name = "slint_lsp",
            cmd = { "slint-lsp" },
          },
        }

        local capabilities = require("cmp_nvim_lsp").default_capabilities()

        for _, server in ipairs(servers) do
          vim.lsp.config(server.name, {
            capabilities = capabilities,
            cmd = server.cmd,
            settings = server.settings,
          })

          if vim.fn.executable(server.cmd[1]) == 1 then
            vim.lsp.enable(server.name)
          end
        end

        local function map(mode, lhs, rhs, desc, opts)
          vim.keymap.set(
            mode,
            lhs,
            rhs,
            vim.tbl_extend("force", {
              desc = desc,
              silent = true,
            }, opts or {})
          )
        end

        vim.api.nvim_create_autocmd("LspAttach", {
          group = vim.api.nvim_create_augroup("lsp-keymaps", { clear = true }),
          callback = function(args)
            local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
            local buffer_opts = { buffer = args.buf }

            map("n", "gd", vim.lsp.buf.definition, "LSP definition", buffer_opts)
            map("n", "gD", vim.lsp.buf.declaration, "LSP declaration", buffer_opts)
            map("n", "gi", vim.lsp.buf.implementation, "LSP implementation", buffer_opts)
            map("n", "gr", vim.lsp.buf.references, "LSP references", buffer_opts)
            map("n", "K", vim.lsp.buf.hover, "LSP hover", buffer_opts)
            map("n", "<leader>la", vim.lsp.buf.code_action, "LSP code action", buffer_opts)
            map("n", "<leader>lr", vim.lsp.buf.rename, "LSP rename", buffer_opts)
            map("n", "<leader>lf", function()
              vim.lsp.buf.format({ bufnr = args.buf })
            end, "LSP format", buffer_opts)

            if client:supports_method("textDocument/inlayHint", args.buf) then
              vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
            end
          end,
        })

        map("n", "[d", function()
          vim.diagnostic.jump({ count = -1, float = true })
        end, "Previous diagnostic")
        map("n", "]d", function()
          vim.diagnostic.jump({ count = 1, float = true })
        end, "Next diagnostic")
        map("n", "<leader>ld", vim.diagnostic.open_float, "Line diagnostics")
        map("n", "<leader>lq", vim.diagnostic.setloclist, "Diagnostic list")

        local function executable_report()
          local lines = {}

          for _, server in ipairs(servers) do
            local executable = server.cmd[1]
            local path = vim.fn.exepath(executable)
            table.insert(lines, ("%-20s %s"):format(executable, path ~= "" and path or "unavailable"))
          end

          return lines
        end

        vim.api.nvim_create_user_command("LspExecutables", function()
          vim.notify(table.concat(executable_report(), "\n"), vim.log.levels.INFO, {
            title = "LSP executables",
          })
        end, { desc = "Show configured LSP executable paths" })

        vim.api.nvim_create_user_command("LspClients", function()
          local clients = vim.lsp.get_clients({ bufnr = 0 })

          if #clients == 0 then
            vim.notify("No LSP clients attached to this buffer")
            return
          end

          local lines = {}
          for _, client in ipairs(clients) do
            local cmd = client.config.cmd
            local executable = type(cmd) == "table" and cmd[1] or nil
            local path = executable and vim.fn.exepath(executable) or "dynamic command"
            table.insert(
              lines,
              ("%s | root: %s | command: %s"):format(
                client.name,
                client.root_dir or "none",
                path ~= "" and path or "unavailable"
              )
            )
          end

          vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, {
            title = "Attached LSP clients",
          })
        end, { desc = "Show LSP clients attached to this buffer" })

        map("n", "<leader>li", "<cmd>LspClients<cr>", "LSP clients")

        local telescope = require("telescope.builtin")
        map("n", "<leader>ff", telescope.find_files, "Find files")
        map("n", "<leader>fg", telescope.live_grep, "Live grep")
        map("n", "<leader>fb", telescope.buffers, "Buffers")
        map("n", "<leader>fh", telescope.help_tags, "Help tags")

        local function terminal_root()
          local cwd = vim.fn.getcwd(0)
          local terminal = vim.b.snacks_terminal

          if terminal and terminal.cwd then
            return terminal.cwd
          end

          local bufname = vim.api.nvim_buf_get_name(0)
          local start = cwd

          if bufname ~= "" and not bufname:match("^%w+://") then
            start = vim.fs.dirname(vim.fs.normalize(bufname))
          end

          return vim.fs.root(start, {
            ".git",
            "Cargo.toml",
            "flake.nix",
            "devenv.nix",
            "devenv.yaml",
            "package.json",
            "pyproject.toml",
            "go.mod",
          }) or cwd
        end

        local function terminal_focus(opts)
          local terminal, created = Snacks.terminal.get(nil, opts)

          if terminal and not created and vim.api.nvim_get_current_buf() == terminal.buf then
            terminal:hide()
            return
          end

          if not created then
            assert(terminal):show():focus()
          end
        end

        map("n", "<leader>fT", function()
          Snacks.terminal(nil, { cwd = vim.fn.getcwd(0) })
        end, "Terminal (cwd)")
        map("n", "<leader>ft", function()
          Snacks.terminal(nil, { cwd = terminal_root() })
        end, "Terminal (root)")
        map({ "n", "t" }, "<C-/>", function()
          terminal_focus({ cwd = terminal_root() })
        end, "Terminal (root)")
        map({ "n", "t" }, "<C-_>", function()
          terminal_focus({ cwd = terminal_root() })
        end, "Terminal (root)")
        map("n", "<leader>gg", function()
          Snacks.lazygit.open({ cwd = terminal_root() })
        end, "Lazygit (root)")
      '';

      treesitter = pkgs.vimPlugins.nvim-treesitter.withPlugins (
        parsers:
        with parsers;
        [
          bash
          lua
          markdown
          markdown_inline
          nix
          rust
        ]
        ++ lib.optional (parsers ? slint) parsers.slint
      );
    in
    {
      imports = [ wlib.wrapperModules.neovim ];

      settings = {
        config_directory = neovimConfig;
        aliases = [
          "vi"
          "vim"
          "vimdiff"
        ];
      };

      specs.reference = {
        data = with pkgs.vimPlugins; [
          tokyonight-nvim
          nvim-lspconfig
          nvim-cmp
          cmp-nvim-lsp
          cmp-buffer
          cmp-path
          treesitter
          plenary-nvim
          telescope-nvim
          lualine-nvim
          which-key-nvim
          nvim-web-devicons
          fidget-nvim
          comment-nvim
          snacks-nvim
        ];
      };

      runtimePkgs = with pkgs; [
        bash-language-server
        fd
        git
        lazygit
        marksman
        nixd
        nixfmt
        ripgrep
      ];
    };

  flake.modules.nixos.neovim = {
    imports = [ config.flake.wrappers.neovim.install ];

    wrappers.neovim.enable = true;
  };
}
