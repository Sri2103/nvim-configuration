vim.diagnostic.config({
	float = {
		focus = true,
		border = "rounded",
	},
})

if vim.fn.has("wsl") == 1 then
	vim.g.clipboard = {
		name = "win32yank-wsl",
		copy = {
			["+"] = "win32yank.exe -i --crlf",
			["*"] = "win32yank.exe -i --crlf",
		},
		paste = {
			["+"] = "win32yank.exe -o --lf",
			["*"] = "win32yank.exe -o --lf",
		},
		cache_enabled = 0,
	}
end

local configPath = vim.fs.normalize(vim.fn.stdpath("config"))
-- autoreload vim config
vim.api.nvim_create_autocmd("BufWritePost", {
	group = vim.api.nvim_create_augroup("AutoReloadConfig", { clear = true }),
	pattern = configPath .. "/**/*.lua",
	callback = function()
		vim.cmd.restart()
	end,
})

vim.filetype.add({
	extension = {
		mmd = "mermaid",
		mermaid = "mermaid",
		gohtml = "html.gotmpl",
		gotmpl = "html.gotmpl",
	},
})
vim.api.nvim_create_autocmd("FileType", {
	pattern = "html.gotmpl",
	callback = function(args)
		-- Start Tree-sitter using the "gotmpl" parser for {{ ... }} directives
		vim.treesitter.start(args.buf, "gotmpl")
		-- Re-enable Vim's built-in HTML syntax highlighting for the HTML tags/attributes
		vim.bo[args.buf].syntax = "html"
	end,
})
local linter_configs = {
	golangcilint = { ".golangci.yml", ".golangci.yaml", ".golangci.toml", ".golangci.json" },
	eslint_d = {
		"eslint.config.js",
		"eslint.config.mjs",
		"eslint.config.cjs",
		"eslint.config.ts",
		".eslintrc",
		".eslintrc.js",
		".eslintrc.cjs",
		".eslintrc.yaml",
		".eslintrc.yml",
		".eslintrc.json",
	},
	ruff = { "ruff.toml", ".ruff.toml", "pyproject.toml" },
	luacheck = { ".luacheckrc" },
	stylelint = {
		"stylelint.config.js",
		"stylelint.config.cjs",
		"stylelint.config.mjs",
		".stylelintrc",
		".stylelintrc.json",
		".stylelintrc.yaml",
		".stylelintrc.yml",
		".stylelintrc.js",
	},
	yamllint = { ".yamllint", ".yamllint.yaml", ".yamllint.yml" },
	markdownlint = { ".markdownlint.json", ".markdownlint.yaml", ".markdownlint.yml", ".markdownlintrc" },
	hadolint = { ".hadolint.yaml", ".hadolint.yml" },
	shellcheck = { ".shellcheckrc" },
}

local function find_linter_config(linter_name, buf_path)
	local candidates = linter_configs[linter_name]
	if not candidates then
		return "not mapped"
	end

	local start_dir = buf_path ~= "" and vim.fn.fnamemodify(buf_path, ":h") or vim.fn.getcwd()
	local found = vim.fs.find(candidates, {
		upward = true,
		path = start_dir,
		stop = vim.uv.os_homedir(),
	})

	if #found > 0 then
		return found[1]
	end
	return "none (using defaults)"
end

vim.api.nvim_create_user_command("LintInfo", function()
	local lint = require("lint")
	local ft = vim.bo.filetype
	local buf_path = vim.api.nvim_buf_get_name(0)
	local linters = lint.linters_by_ft[ft] or {}
	local running = lint.get_running()

	local lines = {
		"Filetype: " .. (ft ~= "" and ft or "none"),
		"Buffer dir: " .. (buf_path ~= "" and vim.fn.fnamemodify(buf_path, ":h") or vim.fn.getcwd()),
		"Configured linters: " .. (#linters > 0 and table.concat(linters, ", ") or "none"),
		"Currently running: " .. (#running > 0 and table.concat(running, ", ") or "none"),
		"",
		"Linter details:",
	}

	for _, name in ipairs(linters) do
		local linter = lint.linters[name]
		if type(linter) == "function" then
			linter = linter()
		end
		if linter then
			local cmd = type(linter.cmd) == "function" and linter.cmd() or linter.cmd
			local exists = vim.fn.executable(cmd) == 1 and "OK" or "NOT FOUND"
			local cfg_path = find_linter_config(name, buf_path)
			table.insert(lines, string.format("  - %s (cmd: %s [%s])", name, cmd, exists))
			table.insert(lines, string.format("    config: %s", cfg_path))
		else
			table.insert(lines, string.format("  - %s (not defined in lint.linters)", name))
		end
	end

	vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "nvim-lint" })
end, {})
