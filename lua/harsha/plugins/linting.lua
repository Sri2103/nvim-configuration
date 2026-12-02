return {
	"mfussenegger/nvim-lint",
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		local status_ok, lint = pcall(require, "lint")
		if not status_ok then
			return
		end

		lint.linters_by_ft = {
			javascript = { "eslint_d" },
			typescript = { "eslint_d" },
			javascriptreact = { "eslint_d" },
			typescriptreact = { "eslint_d" },
			html = { "tidy" },
			css = { "stylelint" },
			scss = { "stylelint" },
			python = { "ruff" },
			lua = { "luacheck" },
			go = { "golangcilint" },
			bash = { "shellcheck" },
			sh = { "shellcheck" },
			json = { "jsonlint" },
			yaml = { "yamllint" },
			markdown = { "markdownlint-cli2" },
			dockerfile = { "hadolint" },
			terraform = { "tflint" },
			tf = { "tflint" },
		}

		lint.linters.luacheck.args = {
			"--globals",
			"vim",
			"--formatter",
			"plain",
			"--codes",
		}

		if lint.linters.ruff then
			lint.linters.ruff.args = {
				"check",
				"--force-exclude",
				"--quiet",
				"--output-format",
				"json",
				"--stdin-filename",
				function()
					return vim.api.nvim_buf_get_name(0)
				end,
			}
		end

		if lint.linters.eslint_d then
			local fallback_dir = vim.fs.joinpath(vim.fn.stdpath("config"), "fallback")
			local fallback_eslint = vim.fs.joinpath(fallback_dir, "eslint.config.mjs")

			local function has_local_eslint_config(dir)
				return vim.fs.find({
					"eslint.config.js",
					"eslint.config.mjs",
					"eslint.config.cjs",
					"eslint.config.ts",
					".eslintrc",
					".eslintrc.js",
					".eslintrc.cjs",
					".eslintrc.json",
					".eslintrc.yaml",
					".eslintrc.yml",
				}, { upward = true, path = dir })[1] ~= nil
			end

			-- Store the original args (which may be a function or a table in nvim-lint)
			table.insert(lint.linters.eslint_d.args, 1, function()
				local file_dir = vim.fn.expand("%:p:h")
				if not has_local_eslint_config(file_dir) and vim.fn.filereadable(fallback_eslint) == 1 then
					return "--config"
				end
				return nil
			end)

			table.insert(lint.linters.eslint_d.args, 2, function()
				local file_dir = vim.fn.expand("%:p:h")
				if not has_local_eslint_config(file_dir) and vim.fn.filereadable(fallback_eslint) == 1 then
					return fallback_eslint
				end
				return nil
			end)
		end

		if lint.linters["markdownlint-cli2"] then
			local markdownlint_args = require("harsha.tools.markdownlint_config")

			local md_linter = lint.linters["markdownlint-cli2"]
			md_linter.args = vim.list_extend(vim.deepcopy(md_linter.args or {}), markdownlint_args)
		end

		local lint_augroup = vim.api.nvim_create_augroup("linting_on_save", { clear = true })

		vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost" }, {
			group = lint_augroup,
			callback = function()
				if vim.bo.modifiable and vim.bo.buftype == "" then
					lint.try_lint()
				end
			end,
		})
	end,
}
