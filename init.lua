local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.opt.termguicolors = true

-- close buffer
vim.keymap.set("n", "<leader>x", "<cmd>bdelete<cr>", { desc = "Close buffer" })

-- tabs
vim.keymap.set("n", "<Tab>", "<cmd>bnext<CR>", { desc = "Next buffer" })
vim.keymap.set("n", "<S-Tab>", "<cmd>bprevious<CR>", { desc = "Previous buffer" })

-- Indentation
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.softtabstop = 2

-- Disable line wrapping
vim.opt.wrap = false

-- Line numbers
vim.opt.number = true

-- Centered search navigation
vim.keymap.set("n", "n", "nzz")
vim.keymap.set("n", "N", "Nzz")
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")

-- R directive highlighting (#> comments)
vim.api.nvim_set_hl(0, "@keyword.directive.r", { fg = "#7A7A7A", bold = true })

vim.diagnostic.config({ virtual_text = true })

-- don't show parse errors in a separate window
vim.g.zig_fmt_parse_errors = 0
-- disable format-on-save from `ziglang/zig.vim`
vim.g.zig_fmt_autosave = 0
-- enable  format-on-save from vim.lsp + ZLS
--
-- Formatting with ZLS matches `zig fmt`.
vim.api.nvim_create_autocmd("BufWritePre", {
	pattern = { "*.zig", "*.zon" },
	callback = function(ev)
		vim.lsp.buf.format()
	end,
})

if not vim.uv.fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable",
		lazypath,
	})
end

vim.opt.rtp:prepend(lazypath)

-- Setup lazy.nvim with plugins
require("lazy").setup({
	{
		"nvim-treesitter/nvim-treesitter",
		build = ":TSUpdate",
		opts = {
			ensure_installed = { "vim", "lua", "vimdoc", "html", "css", "go", "javascript", "r", "c", "zig" },
			highlight = { enable = true },
		},
	},
	{
		"devOpifex/veem",
		lazy = false,
		priority = 1000,
		config = function()
			vim.cmd.colorscheme("veem")
			for _, s in ipairs({ "Error", "Warn", "Info", "Hint" }) do
				vim.api.nvim_set_hl(0, "DiagnosticVirtualText" .. s, { link = "Diagnostic" .. s })
			end
		end,
	},
	{
		"nvim-telescope/telescope.nvim",
		version = "*",
		config = function()
			require("telescope").setup({
				defaults = {
					layout_config = {
						prompt_position = "top",
					},
					sorting_strategy = "ascending",
				},
			})
			require("telescope").load_extension("fzf")

			local builtin = require("telescope.builtin")
			vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope find files" })
			vim.keymap.set("n", "<leader>fw", builtin.live_grep, { desc = "Telescope live grep" })
			vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Telescope buffers" })
		end,
		dependencies = {
			"nvim-lua/plenary.nvim",
			-- optional but recommended
			{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
		},
	},

	-- File tree
	{
		"nvim-tree/nvim-tree.lua",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		keys = {
			{ "<leader>e", "<cmd>NvimTreeToggle<cr>", desc = "Toggle file tree" },
		},
		opts = {
			view = {
				width = 30,
			},
			filters = {
				dotfiles = false,
				custom = {},
				git_ignored = false,
			},
			renderer = {
				icons = {
					show = {
						file = true,
						folder = true,
						folder_arrow = false,
						git = false,
					},
				},
			},
			git = {
				enable = false,
			},
		},
	},
	-- Mason: LSP server installer
	{
		"williamboman/mason.nvim",
		opts = {},
	},
	{
		"williamboman/mason-lspconfig.nvim",
		dependencies = { "mason.nvim" },
		opts = {
			ensure_installed = { "gopls", "ts_ls" },
		},
	},
	{
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		dependencies = { "mason.nvim" },
		opts = {
			ensure_installed = { "eslint_d", "prettier", "goimports" },
		},
	},

	-- LSP configuration (nvim 0.11+ native API)
	{
		"neovim/nvim-lspconfig",
		dependencies = { "mason-lspconfig.nvim", "blink.cmp" },
		config = function()
			local capabilities = require("blink.cmp").get_lsp_capabilities()

			vim.lsp.config("gopls", { capabilities = capabilities })
			vim.lsp.config("ts_ls", { capabilities = capabilities })

			vim.lsp.config("zls", {
				capabilities = capabilities,
				filetypes = { "zig", "zon" },
				root_markers = { "build.zig" },
				settings = {
					zls = {},
				},
			})

			-- R language server (formatting disabled, air handles it)
			vim.lsp.config("r_language_server", {
				capabilities = capabilities,
				on_attach = function(client, _)
					client.server_capabilities.documentFormattingProvider = false
					client.server_capabilities.documentRangeFormattingProvider = false
				end,
			})

			-- Air formatter for R (with 3s timeout for format-on-save)
			vim.lsp.config("air", {
				capabilities = capabilities,
				on_attach = function(_, bufnr)
					vim.api.nvim_create_autocmd("BufWritePre", {
						buffer = bufnr,
						callback = function()
							vim.lsp.buf.format({ timeout_ms = 3000 })
						end,
					})
				end,
			})

			-- LSP keymaps (only active when LSP is attached)
			vim.api.nvim_create_autocmd("LspAttach", {
				callback = function(args)
					local opts = { buffer = args.buf }
					vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
					vim.keymap.set("i", "<C-k>", vim.lsp.buf.signature_help, opts)
				end,
			})

			vim.lsp.enable({ "gopls", "ts_ls", "zls", "r_language_server", "air" })
		end,
	},
	-- Completion
	{
		"saghen/blink.cmp",
		version = "*",
		opts = {
			keymap = {
				preset = "none",
				["<Tab>"] = { "select_next", "fallback" },
				["<S-Tab>"] = { "select_prev", "fallback" },
				["<CR>"] = { "accept", "fallback" },
				["<C-Space>"] = { "show" },
				["<C-e>"] = { "hide" },
			},
			completion = {
				list = {
					selection = { preselect = true, auto_insert = false },
				},
			},
			sources = {
				default = { "lsp", "path", "buffer" },
			},
			signature = { enabled = true },
		},
	},

	-- Formatting
	{
		"stevearc/conform.nvim",
		event = "BufWritePre",
		opts = {
			formatters_by_ft = {
				lua = { "stylua" },
				javascript = { "eslint_d" },
				css = { "prettier" },
				go = { "goimports" },
			},
			format_on_save = {
				timeout_ms = 2000,
				lsp_fallback = false,
			},
		},
	},
	{
		"lewis6991/gitsigns.nvim",
		config = function()
			require("gitsigns").setup({
				signs = {
					add = { text = "┃" },
					change = { text = "┃" },
					delete = { text = "_" },
					topdelete = { text = "‾" },
					changedelete = { text = "~" },
					untracked = { text = "┆" },
				},
				signs_staged = {
					add = { text = "┃" },
					change = { text = "┃" },
					delete = { text = "_" },
					topdelete = { text = "‾" },
					changedelete = { text = "~" },
					untracked = { text = "┆" },
				},
				signs_staged_enable = true,
				signcolumn = true, -- Toggle with `:Gitsigns toggle_signs`
				numhl = false, -- Toggle with `:Gitsigns toggle_numhl`
				linehl = false, -- Toggle with `:Gitsigns toggle_linehl`
				word_diff = false, -- Toggle with `:Gitsigns toggle_word_diff`
				watch_gitdir = {
					follow_files = true,
				},
				auto_attach = true,
				attach_to_untracked = false,
				current_line_blame = false, -- Toggle with `:Gitsigns toggle_current_line_blame`
				current_line_blame_opts = {
					virt_text = true,
					virt_text_pos = "eol", -- 'eol' | 'overlay' | 'right_align'
					delay = 1000,
					ignore_whitespace = false,
					virt_text_priority = 100,
					use_focus = true,
				},
				current_line_blame_formatter = "<author>, <author_time:%R> - <summary>",
				sign_priority = 6,
				update_debounce = 100,
				status_formatter = nil, -- Use default
				max_file_length = 40000, -- Disable if file is longer than this (in lines)
				preview_config = {
					-- Options passed to nvim_open_win
					style = "minimal",
					relative = "cursor",
					row = 0,
					col = 1,
				},
			})
		end,
	},
	{
		"mfussenegger/nvim-dap",
		dependencies = {
			"leoluz/nvim-dap-go",
			"rcarriga/nvim-dap-ui",
			"theHamsta/nvim-dap-virtual-text",
			"nvim-neotest/nvim-nio",
			"williamboman/mason.nvim",
		},
		config = function()
			local dap = require("dap")
			local ui = require("dapui")

			require("dapui").setup()
			require("dap-go").setup()

			vim.keymap.set("n", "<space>b", dap.toggle_breakpoint)
			vim.keymap.set("n", "<space>gb", dap.run_to_cursor)

			vim.keymap.set("n", "<leader>?", function()
				require("dapui").eval(nil, { enter = true })
			end)

			vim.keymap.set("n", "<leader>c", dap.continue)
			vim.keymap.set("n", "<leader>i", dap.step_into)
			vim.keymap.set("n", "<eader>n", dap.step_over)
			vim.keymap.set("n", "<leader>o", dap.step_out)
			vim.keymap.set("n", "<leader>c", dap.step_back)
			vim.keymap.set("n", "<leader>r", dap.restart)

			dap.listeners.before.attach.dapui_config = function()
				ui.open()
			end
			dap.listeners.before.launch.dapui_config = function()
				ui.open()
			end
			dap.listeners.before.event_terminated.dapui_config = function()
				ui.close()
			end
			dap.listeners.before.event_exited.dapui_config = function()
				ui.close()
			end
		end,
	},
	{
		"akinsho/bufferline.nvim",
		version = "*",
		dependencies = "nvim-tree/nvim-web-devicons",
		config = function()
			vim.opt.termguicolors = true
			require("bufferline").setup({
				options = {
					-- render as: [filetype] filename
					name_formatter = function(buf)
						return string.format("%s", buf.name)
					end,

					show_buffer_icons = false, -- kill the devicon
					show_buffer_close_icons = false, -- kill the per-buffer x
					show_close_icon = false, -- kill the global x on the far right
				},
			})
		end,
	},
	{
		"vapourlang/vapour-nvim",
		config = function()
			require("vapour").setup()
		end,
	},
})
