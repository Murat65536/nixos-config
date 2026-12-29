-- GitHub Dark shifted halfway toward Everforest green, on Everforest's background.
local base46 = require("base46")
local theme = vim.deepcopy(base46.get_builtin_theme("github_dark"))
theme = base46.theme_harmonize(theme, "#a7c080", 0.5)
base46.theme_tables.forest = base46.theme_set_bg(theme, "#2d353b")
base46.load("forest")
vim.g.colors_name = "forest"
