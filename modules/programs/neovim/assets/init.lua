require("vim._core.ui2").enable({})

require("gruvbox").setup({transparent_mode = true})
vim.o.background = "dark"
vim.cmd.colorscheme("gruvbox")

require("options")
require("keymaps")
require("plugins")
require("treesitter")
