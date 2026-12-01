return {
	"mistweaverco/kulala.nvim",
	version = "5.3.4",
	submodules = false,
	ft = { "http", "rest" },
	keys = {
		{ "<leader>Rs", desc = "Send request" },
		{ "<leader>Ra", desc = "Send all requests" },
		{ "<leader>Rb", desc = "Open scratchpad" },
	},
	opts = {
		-- Enable default global keymaps under <leader>R
		global_keymaps = true,
		global_keymaps_prefix = "<leader>R",
		kulala_keymaps_prefix = "",

		-- UI layout
		ui = {
			display_mode = "split",
			split_direction = "right",
			default_view = "body",
			winbar = true,
			default_winbar_panes = { "body", "headers", "verbose", "script_output", "report" },
		},

		-- Built-in LSP for autocompletion and diagnostics in .http/.rest files
		lsp = {
			enable = true,
			filetypes = { "http", "rest", "javascript", "typescript", "lua" },
		},
	},
}
