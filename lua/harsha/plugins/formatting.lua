return {
	{

		"stevearc/conform.nvim",
		event = { "BufWritePre" },
		cmd = { "ConformInfo" },

		dependencies = {

			"williamboman/mason.nvim",
			"WhoIsSethDaniel/mason-tool-installer.nvim",
		},

		config = function()
			--- 1. Map filetypes to Formatters (Language tier arch)
			local conform = require("conform")

			local fallback_dir = vim.fs.joinpath(vim.fn.stdpath("config"), "fallback")
			local fallback_prettier = vim.fs.joinpath(fallback_dir, ".prettierrc.json")
			local prettier = { "prettierd", "prettier", stop_after_first = true }
			conform.setup({

				formatters_by_ft = {
					gotmpl = { "gotmplfmt" },

					javascript = prettier,
					typescript = prettier,
					javascriptreact = prettier,
					typescriptreact = prettier,
					html = function(bufnr)
						if vim.bo[bufnr].filetype == "html.gotmpl" then
							return {}
						end
						return prettier
					end,
					css = prettier,
					scss = prettier,

					--- Data & backend
					python = { "ruff_organize_imports", "ruff_format", "ruff_fix" },
					go = { "golines", "gofumpt", "gci", "goimports" },
					rust = { "rustfmt" },

					-- system and scripting
					bash = { "shfmt" },
					sh = { "shfmt" },
					zsh = { "shfmt" },
					lua = { "stylua" },

					-- Data formats and devops

					json = { "prettier" },
					yaml = { "prettier" },
					markdown = { "prettier", "markdownlint-cli2" },
					dockerfile = { "dockerfmt" },

					-- infrastructure
					terraform = { "terraform_fmt", "terraformls" },
					["terraform_vars"] = { "terraform_fmt" },
					tf = { "terraform_fmt", "terraformls" },
				},

				format_on_save = {
					--	lsp_format = "fallback",
					lsp_format = "fallback",
					timeout_ms = 3000,
				},

				formatters = {

					prettierd = {
						env = {
							PRETTIERD_DEFAULT_CONFIG = fallback_prettier,
						},
					},
					prettier = {
						prepend_args = function(self, ctx)
							local has_config = vim.fs.find({
								".prettierrc",
								".prettierrc.json",
								".prettierrc.yml",
								".prettierrc.yaml",
								".prettierrc.js",
								".prettierrc.cjs",
								".prettierrc.mjs",
								"prettier.config.js",
								"prettier.config.cjs",
								"prettier.config.mjs",
							}, { upward = true, path = ctx.dirname })[1]

							if not has_config then
								return { "--single-quote", "--print-width", "100", "--tab-width", "4" }
							end
							return {}
						end,
					},

					golines = {
						prepend_args = { "--max-len=80", "--base-formatter=gofumpt" },
					},

					shfmt = {
						prepend_args = { "-i", "2" },
					},

					["markdownlint-cli2"] = {
						prepend_args = require("harsha.tools.markdownlint_config"),
					},

					stylua = {
						prepend_args = { "--column-width", "120", "--line-endings=Unix" },
					},
					gotmplfmt = {
						command = "gotmplfmt",
						args = { "-w", "$FILENAME" },
						stdin = false,
					},
				},
			})

			-- require("mason-tool-installer").setup({
			--
			-- 	ensure_installed = {
			-- 		"prettierd",
			-- 		"prettier",
			--
			-- 		-- backend tools
			-- 		"ruff",
			-- 		"goimports",
			-- 		"gofumpt",
			-- 		-- scripting
			-- 		"shfmt",
			-- 		"stylua",
			-- 	},
			-- })
		end,
	},
}
