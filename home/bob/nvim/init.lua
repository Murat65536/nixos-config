vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.mouse = ""
vim.opt.clipboard = "unnamedplus"
vim.opt.wrap = true
vim.opt.scrolloff = 10

vim.filetype.add({
	extension = {
		wgsl = "wgsl",
	},
})

vim.keymap.set("t", "<C-w>h", "<C-\\><C-n><C-w>h", { silent = true })

vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true -- Convert tabs to spaces
vim.opt.smartindent = true -- Insert indents automatically

-- Search settings
vim.opt.ignorecase = true -- Ignore case in search patterns
vim.opt.smartcase = true -- Override ignorecase if search contains capitals
vim.opt.hlsearch = false -- Do not keep search matches highlighted
vim.opt.incsearch = true -- Show search matches as you type
if vim.fn.executable("rg") == 1 then
	vim.env.FZF_DEFAULT_COMMAND = 'rg --files --hidden --glob "!.git/*"'
end

-- Window splitting
vim.opt.splitright = true -- Put new windows right of current
vim.opt.splitbelow = true -- Put new windows below current

-- Appearance
vim.opt.termguicolors = true -- True color support
vim.opt.signcolumn = "yes" -- Always show signcolumn

-- Basic keymaps
local map = vim.keymap.set

-- Clear highlights on search when pressing <Esc> in normal mode
map("n", "<Esc>", "<cmd>nohlsearch<CR>")

-- Better window navigation
map("n", "<C-h>", "<C-w>h", { desc = "Go to left window" })
map("n", "<C-j>", "<C-w>j", { desc = "Go to lower window" })
map("n", "<C-k>", "<C-w>k", { desc = "Go to upper window" })
map("n", "<C-l>", "<C-w>l", { desc = "Go to right window" })

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out, "WarningMsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

-- Setup lazy.nvim
require("lazy").setup({
	{
		"catppuccin/nvim",
		name = "catppuccin",
		lazy = false,
		priority = 1000,
		config = function()
			vim.cmd.colorscheme("catppuccin-mocha")
		end,
	},
	{
		"nvim-tree/nvim-web-devicons",
		lazy = false,
		config = function()
			local devicons = require("nvim-web-devicons")
			devicons.setup()

			-- Defer icon refreshes until colorscheme changes have finished.
			for _, autocmd in
				ipairs(vim.api.nvim_get_autocmds({
					event = "OptionSet",
					pattern = "background",
				}))
			do
				if autocmd.callback == devicons.refresh then
					vim.api.nvim_del_autocmd(autocmd.id)
				end
			end

			vim.api.nvim_create_autocmd("OptionSet", {
				pattern = "background",
				callback = function()
					vim.schedule(devicons.refresh)
				end,
			})
		end,
	},
	{
		"romgrk/barbar.nvim",
		dependencies = {
			"lewis6991/gitsigns.nvim", -- git status in the tabline (configured in its own spec below)
			"nvim-tree/nvim-web-devicons", -- OPTIONAL: for file icons
		},
		init = function()
			vim.g.barbar_auto_setup = false
		end,
		opts = {
			-- Snappier tab updates. NOTE: barbar's own `maximum_length` option is
			-- dead code in v1.9.1 (its truncation fn `format_name` is never
			-- called), so name truncation is patched in below instead.
			animation = false,
		},
		version = "^1.0.0", -- optional: only update when a new 1.x version is released
	},
	{
		"lewis6991/gitsigns.nvim",
		config = function()
			require("gitsigns").setup()
		end,
	},
	{
		"tpope/vim-fugitive",
	},
	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		opts = {
			enable_moveright = true,
			check_ts = true,
		},
	},
	{
		"https://github.com/neovim/nvim-lspconfig",
	},
	{
		"saghen/blink.cmp",
		-- A version tag makes lazy download a prebuilt fuzzy-matcher binary, so
		-- no Rust/cargo toolchain is needed to build it locally.
		version = "1.*",
		opts = {
			-- <Tab> accepts/advances the menu, <S-Tab> goes back — mirrors the
			-- old native-completion keys. <C-space> opens/toggles; <C-e> hides.
			keymap = { preset = "super-tab" },
			appearance = { nerd_font_variant = "mono" },
			-- Pop suggestions from the LSP, filesystem paths, snippets, and words
			-- already in open buffers.
			sources = {
				default = { "lsp", "path", "snippets", "buffer" },
			},
			fuzzy = { implementation = "prefer_rust_with_warning" },
		},
		opts_extend = { "sources.default" },
	},
	{
		"xeluxee/competitest.nvim",
		dependencies = "MunifTanjim/nui.nvim",
		config = function()
			require("competitest").setup({
				runner_ui = {
					interface = "split",
				},
				split_ui = {
					position = "right",
				},
				template_file = vim.fn.stdpath("config") .. "/competitive-templates/template.$(FEXT)",
				received_problems_path = "$(HOME)/Competitive Programming/$(JUDGE)/$(CONTEST)/$(PROBLEM)/main.$(FEXT)",
				received_problems_prompt_path = false,
				received_contests_directory = "$(HOME)/Competitive Programming/$(JUDGE)/$(CONTEST)",
				received_contests_problems_path = "$(PROBLEM)/main.$(FEXT)",
				received_contests_prompt_directory = false,
				received_contests_prompt_extension = false,
				evaluate_template_modifiers = true,
				compile_command = {
					cpp = {
						args = { "-O2", "-Wall", "$(FNAME)", "-o", "$(FNOEXT)" },
					},
				},
			})

			vim.keymap.set("n", "<leader>cr", "<cmd>CompetiTest run<CR>", { desc = "Run CompetiTest" })
		end,
	},
	{
		"nvim-tree/nvim-tree.lua",
		version = "*",
		lazy = false,
		dependencies = {
			"nvim-tree/nvim-web-devicons",
		},
		config = function()
			require("nvim-tree").setup({
				view = { width = 35 },
				renderer = { group_empty = true },
				filters = { dotfiles = false },
				git = {
					enable = true,
					timeout = 2000,
				},
			})
			local m = vim.keymap.set
			m("n", "<C-n>", "<cmd>NvimTreeToggle<CR>", { desc = "Toggle file tree" })
			m("n", "<leader>tf", "<cmd>NvimTreeFindFile<CR>", { desc = "Reveal current file in tree" })
		end,
	},
	{
		-- 3D model viewer, from the local checkout
		dir = "~/programs/dcat.nvim",
		lazy = false, -- must load at startup to catch model files opened with :e
		opts = {
			-- The cargo build only finds the Vulkan loader through the nix-ld library path
			cmd = {
				"env",
				"LD_LIBRARY_PATH=/run/current-system/sw/share/nix-ld/lib",
				vim.fn.expand("~/programs/dcat/target/release/dcat"),
			},
		},
		config = function()
			local dcat = require("dcat")
			dcat.setup({
				cmd = "dcat", -- the dcat executable
				args = {}, -- flags passed on every launch
				output = "truecolor", -- "kitty", "sixel", "truecolor", "palette" or "block"; nil picks automatically
				layout = "current", -- "current", "fullscreen", "float", "split", "vsplit" or "tab"
			})
		end,
	},
	{
		"stevearc/conform.nvim",
		event = { "BufWritePre" }, -- load in time for format-on-save
		cmd = { "ConformInfo" },
		opts = {
			-- filetype -> formatter. Formatters must be installed on PATH
			-- (clang-format ships with clangd/LLVM; stylua via cargo/winget).
			formatters_by_ft = {
				c = { "clang_format" },
				cpp = { "clang_format" },
				javascript = { "prettierd", "prettier", stop_after_first = true },
				javascriptreact = { "prettierd", "prettier", stop_after_first = true },
				json = { "prettierd", "prettier", stop_after_first = true },
				lua = { "stylua" },
				typescript = { "prettierd", "prettier", stop_after_first = true },
				typescriptreact = { "prettierd", "prettier", stop_after_first = true },
				zig = { "zigfmt" },
			},
			formatters = {
				-- 4 spaces, unless the project has its own .clang-format.
				clang_format = {
					prepend_args = function(_, ctx)
						if vim.fs.root(ctx.dirname, { ".clang-format", "_clang-format" }) then
							return {}
						end
						return { "--style={BasedOnStyle: LLVM, IndentWidth: 4, AccessModifierOffset: -4}" }
					end,
				},
			},
			-- <leader>f and :w both route here. If no formatter is configured
			-- for the filetype, fall back to the LSP's own formatting.
			format_on_save = {
				timeout_ms = 3000,
				lsp_format = "fallback",
			},
		},
	},
	{ "wakatime/vim-wakatime", lazy = false },
	{
		"nvim-telescope/telescope.nvim",
		version = "*",
		dependencies = {
			"nvim-lua/plenary.nvim",
			{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
		},
		config = function()
			local telescope = require("telescope")
			telescope.setup({
				extensions = {
					fzf = {
						fuzzy = true,
						override_generic_sorter = true,
						override_file_sorter = true,
						case_mode = "smart_case",
					},
				},
			})
			pcall(telescope.load_extension, "fzf")
		end,
	},
	{
		"MagicDuck/grug-far.nvim",
		opts = { headerMaxWidth = 80 },
		cmd = "GrugFar",
		keys = {
			{
				"<leader>sr",
				function()
					local grug = require("grug-far")
					local ext = vim.bo.buftype == "" and vim.fn.expand("%:e")
					grug.open({
						transient = true,
						prefills = {
							filesFilter = ext and ext ~= "" and ("*." .. ext) or nil,
						},
					})
				end,
				mode = { "n", "v" },
				desc = "Search and Replace (GrugFar)",
			},
		},
	},
	{ "DingDean/wgsl.vim", ft = "wgsl" },
	{
		"chomosuke/typst-preview.nvim",
		ft = "typst",
		version = "1.*",
		opts = {},
	},
	{
		-- somsed filetype, syntax, and language server config, from the local checkout
		dir = "~/programs/somsed/editors/neovim",
		lazy = false,
	},
})

-- Format the current buffer via conform (clang-format/stylua), LSP as fallback.
map("n", "<leader>f", function()
	require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format buffer" })

map("n", "<leader>t", "<cmd>split | terminal<cr>", { desc = "Spawn terminal" })

-- barbar tab navigation. <Tab>/<S-Tab> cycle tabs (normal mode only; insert-mode
-- <Tab> stays bound to completion above). <leader>x closes the current tab.
map("n", "<Tab>", "<cmd>BufferNext<CR>", { desc = "Next tab" })
map("n", "<S-Tab>", "<cmd>BufferPrevious<CR>", { desc = "Prev tab" })
map("n", "<leader>x", "<cmd>BufferClose<CR>", { desc = "Close tab" })

vim.lsp.config("*", {
	capabilities = require("blink.cmp").get_lsp_capabilities(),
})

vim.lsp.enable("clangd")

vim.lsp.config("ts_ls", {})
vim.lsp.enable("ts_ls")

vim.lsp.config("rust_analyzer", {
	settings = {
		["rust-analyzer"] = {
			checkOnSave = true,
			check = { command = "clippy" },
		},
	},
})
vim.lsp.enable("rust_analyzer")

vim.lsp.config("hls", {})
vim.lsp.enable("hls")

vim.lsp.config("zls", {})
vim.lsp.enable("zls")

vim.lsp.config("wgsl_analyzer", {})
vim.lsp.enable("wgsl_analyzer")

-- somsed-lsp (cargo install --path ~/programs/somsed/crates/somsed-lsp). Its
-- config in editors/neovim/lsp/somsed.lua turns on the cost inlay hints.
vim.lsp.enable("somsed")

vim.diagnostic.config({
	virtual_text = true, -- message text after the line
	signs = true, -- E/W in the gutter
	underline = true, -- underline the offending code
	float = { border = "rounded", source = true },
})

vim.api.nvim_create_autocmd("LspAttach", {
	desc = "LSP actions",
	callback = function(event)
		local opts = { buffer = event.buf }
		map("n", "gd", vim.lsp.buf.definition, vim.tbl_extend("force", opts, { desc = "Go to definition" }))
		map("n", "gD", vim.lsp.buf.declaration, vim.tbl_extend("force", opts, { desc = "Go to declaration" }))
		map("n", "gi", vim.lsp.buf.implementation, vim.tbl_extend("force", opts, { desc = "Go to implementation" }))
		map("n", "gr", vim.lsp.buf.references, vim.tbl_extend("force", opts, { desc = "List references" }))
		map("n", "K", vim.lsp.buf.hover, vim.tbl_extend("force", opts, { desc = "Hover docs" }))
		map("n", "<leader>rn", vim.lsp.buf.rename, vim.tbl_extend("force", opts, { desc = "Rename symbol" }))
		map("n", "<leader>ca", vim.lsp.buf.code_action, vim.tbl_extend("force", opts, { desc = "Code action" }))
		map(
			"n",
			"<leader>e",
			vim.diagnostic.open_float,
			vim.tbl_extend("force", opts, { desc = "Show diagnostic detail" })
		)
		-- Completion itself is driven by blink.cmp, not vim.lsp.completion.
	end,
})

local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope find files" })
vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Telescope live grep" })
vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Telescope buffers" })
vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Telescope help tags" })
