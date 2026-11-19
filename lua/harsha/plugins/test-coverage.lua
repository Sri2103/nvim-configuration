return {
	{
		"andythigpen/nvim-coverage",
		version = "*",
		lazy = false,

		dependencies = {
			"nvim-lua/plenary.nvim",
		},

		keys = {
			-- =================================
			-- GENERATION
			-- =================================
			{
				"<leader>tg",
				"<cmd>CoverageGenerate<cr>",
				desc = "Generate coverage for current language",
			},

			-- =================================
			-- LOADING
			-- =================================
			{
				"<leader>tl",
				"<cmd>Coverage<cr>",
				desc = "Load and show coverage",
			},
			{
				"<leader>tL",
				"<cmd>CoverageLoad<cr>",
				desc = "Load coverage only",
			},

			-- =================================
			-- VISUALIZATION
			-- =================================
			{
				"<leader>tv",
				"<cmd>CoverageToggle<cr>",
				desc = "Toggle coverage signs",
			},
			{
				"<leader>th",
				"<cmd>CoverageHide<cr>",
				desc = "Hide coverage signs",
			},
			{
				"<leader>tV",
				"<cmd>CoverageShow<cr>",
				desc = "Show coverage signs",
			},

			-- =================================
			-- SUMMARY
			-- =================================
			{
				"<leader>m",
				"<cmd>CoverageSummary<cr>",
				desc = "Coverage summary",
			},

			-- =================================
			-- NAVIGATION
			-- =================================
			{
				"<leader>tn",
				function()
					require("coverage").jump_next("uncovered")
				end,
				desc = "Next uncovered line",
			},
			{
				"<leader>tp",
				function()
					require("coverage").jump_prev("uncovered")
				end,
				desc = "Previous uncovered line",
			},
			{
				"<leader>tN",
				function()
					require("coverage").jump_next("covered")
				end,
				desc = "Next covered line",
			},

			-- =================================
			-- CLEANUP
			-- =================================
			{
				"<leader>tc",
				"<cmd>CoverageClear<cr>",
				desc = "Clear coverage",
			},

			-- =================================
			-- DEBUGGING
			-- =================================
			{
				"<leader>tD",
				"<cmd>CoverageDebug<cr>",
				desc = "Coverage diagnostics",
			},
		},

		config = function()
			local coverage = require("coverage")

			-- =====================================
			-- LANGUAGE CONFIGURATION
			-- =====================================

			local languages = {
				go = {
					report = "coverage.out",
					markers = { "go.mod" },
				},

				python = {
					report = ".coverage",
					markers = {
						"pyproject.toml",
						"pytest.ini",
						"setup.cfg",
						"tox.ini",
					},
				},

				javascript = {
					report = "coverage/lcov.info",
					markers = { "package.json" },
				},

				typescript = {
					report = "coverage/lcov.info",
					markers = { "package.json" },
				},
			}

			-- =====================================
			-- PLUGIN SETUP
			-- =====================================

			coverage.setup({
				commands = true,

				auto_reload = true,
				auto_reload_timeout_ms = 500,

				sign_group = "coverage",

				highlights = {
					covered = {
						fg = "#A6E3A1",
					},

					uncovered = {
						fg = "#F38BA8",
					},

					partial = {
						fg = "#F9E2AF",
					},

					summary_border = {
						link = "FloatBorder",
					},

					summary_normal = {
						link = "NormalFloat",
					},

					summary_cursor_line = {
						link = "CursorLine",
					},

					summary_header = {
						style = "bold,underline",
						sp = "#89B4FA",
					},

					summary_pass = {
						link = "CoverageCovered",
					},

					summary_fail = {
						link = "CoverageUncovered",
					},
				},

				signs = {
					covered = {
						hl = "CoverageCovered",
						text = "✓",
					},

					uncovered = {
						hl = "CoverageUncovered",
						text = "✗",
					},

					partial = {
						hl = "CoveragePartial",
						text = "~",
					},
				},

				summary = {
					min_coverage = 80.0,
					width_percentage = 0.75,
					height_percentage = 0.50,
					--	borders = "rounded",
				},

				-- Report locations are relative to project root.
				lang = {
					go = {
						coverage_file = "coverage.out",
					},

					python = {
						coverage_file = ".coverage",
					},

					javascript = {
						coverage_file = "coverage/lcov.info",
					},

					typescript = {
						coverage_file = "coverage/lcov.info",
					},
				},

				load_coverage_cb = function(filetype)
					vim.notify("Loaded " .. filetype .. " coverage", vim.log.levels.INFO)
				end,
			})

			-- =====================================
			-- HIGHLIGHT GROUPS
			-- =====================================

			vim.api.nvim_set_hl(0, "CoverageCovered", {
				fg = "#A6E3A1",
				bold = true,
			})

			vim.api.nvim_set_hl(0, "CoverageUncovered", {
				fg = "#F38BA8",
				bold = true,
			})

			vim.api.nvim_set_hl(0, "CoveragePartial", {
				fg = "#F9E2AF",
				bold = true,
			})

			-- =====================================
			-- HELPER: PROJECT ROOT
			-- =====================================

			local function get_project_root(language)
				local config = languages[language]

				return vim.fs.root(0, config.markers) or vim.fn.getcwd()
			end

			-- =====================================
			-- HELPER: FILETYPE DETECTION
			-- =====================================

			local function get_language()
				local filetype = vim.bo.filetype

				if languages[filetype] then
					return filetype
				end

				return nil
			end

			-- =====================================
			-- HELPER: PACKAGE JSON
			-- =====================================

			local function get_js_runner(root)
				local package_file = vim.fs.joinpath(root, "package.json")

				if vim.fn.filereadable(package_file) ~= 1 then
					return nil, "package.json not found"
				end

				local content = table.concat(vim.fn.readfile(package_file), "\n")

				local ok, package = pcall(vim.json.decode, content)

				if not ok or type(package) ~= "table" then
					return nil, "Invalid package.json"
				end

				local dependencies = vim.tbl_extend("force", package.dependencies or {}, package.devDependencies or {})

				local test_script = (package.scripts or {}).test or ""

				-- Prefer the runner mentioned in test script.
				if test_script:match("vitest") then
					return "vitest"
				end

				if test_script:match("jest") then
					return "jest"
				end

				if dependencies.vitest then
					return "vitest"
				end

				if dependencies.jest then
					return "jest"
				end

				return nil, "Neither Vitest nor Jest found in package.json"
			end

			-- =====================================
			-- HELPER: GENERATION COMMAND
			-- =====================================

			local function get_generation_command(language, root)
				if language == "go" then
					return {
						"go",
						"test",
						"-timeout=30m",
						"-coverprofile=coverage.out",
						"-covermode=atomic",
						"./...",
					}
				end

				if language == "python" then
					local python = vim.fn.exepath("python")

					if python == "" then
						python = vim.fn.exepath("python3")
					end

					if python == "" then
						return nil, "Python executable not found"
					end

					return {
						python,
						"-m",
						"coverage",
						"run",
						"-m",
						"pytest",
					}
				end

				if language == "javascript" or language == "typescript" then
					local runner, err = get_js_runner(root)

					if not runner then
						return nil, err
					end

					if runner == "vitest" then
						return {
							"npx",
							"--no-install",
							"vitest",
							"run",
							"--coverage",
							"--coverage.reporter=lcov",
						}
					end

					return {
						"npx",
						"--no-install",
						"jest",
						"--coverage",
						"--coverageReporters=lcov",
					}
				end

				return nil, "Unsupported language: " .. language
			end

			-- =====================================
			-- HELPER: RUN COMMAND
			-- =====================================

			local function run_command(command, root, callback)
				-- Windows .cmd executables such as npx
				-- need to run through cmd.exe.
				if vim.fn.has("win32") == 1 and command[1] == "npx" then
					local command_string = table.concat(command, " ")

					return vim.system({
						"cmd.exe",
						"/d",
						"/s",
						"/c",
						command_string,
					}, {
						cwd = root,
						text = true,
					}, callback)
				end

				return vim.system(command, {
					cwd = root,
					text = true,
				}, callback)
			end

			-- =====================================
			-- HELPER: REPORT VALIDATION
			-- =====================================

			local function validate_report(language, report)
				local stat = vim.uv.fs_stat(report)

				if not stat or stat.size == 0 then
					return false, "Report missing or empty"
				end

				if language == "go" then
					local first_line = vim.fn.readfile(report, "", 1)[1]

					if not first_line or not first_line:match("^mode:") then
						return false, "Invalid Go coverage profile"
					end
				end

				if language == "javascript" or language == "typescript" then
					local lines = vim.fn.readfile(report, "", 20)

					local found = false

					for _, line in ipairs(lines) do
						if line:match("^SF:") then
							found = true
							break
						end
					end

					if not found then
						return false, "Invalid LCOV report"
					end
				end

				return true, stat.size
			end

			-- =====================================
			-- COVERAGE GENERATION
			-- =====================================

			local function generate_coverage()
				local language = get_language()

				if not language then
					vim.notify("Unsupported filetype: " .. vim.bo.filetype, vim.log.levels.ERROR)
					return
				end

				local root = get_project_root(language)

				local config = languages[language]

				local report = vim.fs.joinpath(root, config.report)

				local command, err = get_generation_command(language, root)

				if not command then
					vim.notify(err, vim.log.levels.ERROR)
					return
				end

				-- Ensure Go/JS report directories exist
				if language == "javascript" or language == "typescript" then
					vim.fn.mkdir(vim.fs.dirname(report), "p")
				end

				-- Remove old report to avoid stale results.
				vim.fn.delete(report)

				print("========== COVERAGE GENERATION ==========")
				print("Language: " .. language)
				print("Project root: " .. root)
				print("Report: " .. report)
				print("Command: " .. table.concat(command, " "))
				print("==========================================")

				vim.notify("Generating " .. language .. " coverage...", vim.log.levels.INFO)

				run_command(command, root, function(result)
					vim.schedule(function()
						print("========== COVERAGE RESULT ==========")
						print("Exit code: " .. tostring(result.code))
						print("STDOUT:\n" .. (result.stdout or ""))
						print("STDERR:\n" .. (result.stderr or ""))
						print("Report: " .. report)
						print("=====================================")

						if result.code ~= 0 then
							vim.notify(
								"Coverage generation failed.\n"
									.. (result.stderr or "")
									.. "\n"
									.. (result.stdout or ""),
								vim.log.levels.ERROR
							)
							return
						end

						local valid, info = validate_report(language, report)

						if not valid then
							vim.notify("Coverage validation failed: " .. info, vim.log.levels.ERROR)
							return
						end

						vim.notify(
							"Coverage generated successfully!\n" .. report .. "\nSize: " .. info .. " bytes",
							vim.log.levels.INFO
						)

						-- Load and show generated report.
						local ok, load_error = pcall(function()
							coverage.load(true)
						end)

						if not ok then
							vim.notify(
								"Report generated, but loading failed:\n" .. tostring(load_error),
								vim.log.levels.ERROR
							)
						end
					end)
				end)
			end

			-- =====================================
			-- DEBUG COMMAND
			-- =====================================

			vim.api.nvim_create_user_command("CoverageDebug", function()
				local language = get_language()

				if not language then
					print("Unsupported filetype: " .. vim.bo.filetype)
					return
				end

				local root = get_project_root(language)

				local report = vim.fs.joinpath(root, languages[language].report)

				local stat = vim.uv.fs_stat(report)

				print("========== COVERAGE DEBUG ==========")
				print("Filetype: " .. vim.bo.filetype)
				print("Language: " .. language)
				print("Current CWD: " .. vim.fn.getcwd())
				print("Project root: " .. root)
				print("Report path: " .. report)
				print("Exists: " .. tostring(stat ~= nil))
				print("Size: " .. tostring(stat and stat.size or 0))
				print("====================================")
			end, {
				desc = "Debug current coverage configuration",
			})

			-- =====================================
			-- GENERATION COMMANDS
			-- =====================================

			vim.api.nvim_create_user_command("CoverageGenerate", generate_coverage, {
				desc = "Generate coverage for current language",
			})

			-- Preserve the old Go-specific command.
			vim.api.nvim_create_user_command("GoCoverageGenerate", function()
				if vim.bo.filetype ~= "go" then
					vim.notify("Open a Go file before running Go coverage", vim.log.levels.WARN)
					return
				end

				generate_coverage()
			end, {
				desc = "Generate Go coverage",
			})

			vim.api.nvim_create_user_command("PythonCoverageGenerate", function()
				if vim.bo.filetype ~= "python" then
					vim.notify("Open a Python file first", vim.log.levels.WARN)
					return
				end

				generate_coverage()
			end, {
				desc = "Generate Python coverage",
			})

			vim.api.nvim_create_user_command("JSCoverageGenerate", function()
				local ft = vim.bo.filetype

				if ft ~= "javascript" and ft ~= "typescript" then
					vim.notify("Open a JavaScript or TypeScript file first", vim.log.levels.WARN)
					return
				end

				generate_coverage()
			end, {
				desc = "Generate JavaScript/TypeScript coverage",
			})

			print("nvim-coverage initialized")
		end,
	},
}
