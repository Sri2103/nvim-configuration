return {
	-- =========================================
	-- NEOTEST
	-- =========================================
	{
		"nvim-neotest/neotest",

		dependencies = {
			"nvim-neotest/nvim-nio",
			"nvim-lua/plenary.nvim",
			"antoinemadec/FixCursorHold.nvim",
			{
				"nvim-treesitter/nvim-treesitter",
				branch = "main",
			},

			-- Test adapters
			"nvim-neotest/neotest-python",
			{
				"fredrikaverpil/neotest-golang",
				version = "*",
			},
			"nvim-neotest/neotest-jest",
			"marilari88/neotest-vitest",
		},

		keys = {
			{
				"<leader>tt",
				function()
					require("neotest").run.run()
				end,
				desc = "Run nearest test",
			},
			{
				"<leader>tf",
				function()
					require("neotest").run.run(vim.fn.expand("%:p"))
				end,
				desc = "Run current file tests",
			},
			{
				"<leader>ta",
				function()
					require("neotest").run.run(vim.uv.cwd())
				end,
				desc = "Run all tests",
			},
			{
				"<leader>td",
				function()
					require("neotest").run.run({
						strategy = "dap",
					})
				end,
				desc = "Debug nearest test",
			},
			{
				"<leader>ts",
				function()
					require("neotest").summary.toggle()
				end,
				desc = "Toggle test summary",
			},
			{
				"<leader>to",
				function()
					require("neotest").output.open({
						enter = true,
					})
				end,
				desc = "Open test output",
			},
			{
				"<leader>tO",
				function()
					require("neotest").output_panel.toggle()
				end,
				desc = "Toggle output panel",
			},
			{
				"<leader>tS",
				function()
					require("neotest").run.stop()
				end,
				desc = "Stop test execution",
			},
		},

		config = function()
			-- Python
			local python_adapter = require("neotest-python")({
				dap = {
					justMyCode = false,
				},
				args = {
					"--capture=no",
				},
				pytest_discover_instances = true,
			})

			-- Go: native runner, no Gotestsum
			local golang_adapter = require("neotest-golang")({
				runner = "go",

				go_test_args = {
					"-v",
					"-count=1",
					"-timeout=30m",
				},

				dap_mode = "dap-go",
				log_level = vim.log.levels.DEBUG,
			})

			-- Jest
			local jest_adapter = require("neotest-jest")({
				jestCommand = "npm test --",
				env = {
					CI = true,
				},
			})

			-- Vitest
			local vitest_adapter = require("neotest-vitest")

			require("neotest").setup({
				adapters = {
					python_adapter,
					golang_adapter,
					jest_adapter,
					vitest_adapter,
				},

				status = {
					virtual_text = true,
				},

				output = {
					enabled = true,
					open_on_run = "short",
				},

				output_panel = {
					enabled = true,
					open = "botright split | resize 15",
				},

				summary = {
					enabled = true,
					animated = true,
					follow = true,
					expand_errors = true,
				},

				running = {
					concurrent = true,
					max_concurrent = 1,
				},
			})
		end,
	},

	-- =========================================
	-- COVERAGE
	-- =========================================
}
