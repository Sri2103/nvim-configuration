-- ~/.config/nvim/lua/config/markdownlint.lua
return {
	"--config",
	vim.json.encode({
		config = {
			MD013 = false, -- Disable line-length limit
			MD033 = false, -- Allow inline HTML
		},
	}),
}
