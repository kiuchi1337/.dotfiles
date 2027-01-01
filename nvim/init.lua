--------------------------------------------------
-- Plugins (Neovim 0.13+)
-- mini.nvim
--   Modules: ai, align, animate, basics, clue, comment, completion, diff, files,
--            git, icons, indentscope, pairs, pick, statuscolumn, statusline,
--            tabline, surround
-- mini.extra
-- mini.notify
-- kanagawa.nvim (colorscheme)
--------------------------------------------------

vim.pack.add({
    "https://github.com/nvim-mini/mini.nvim",
    "https://github.com/echasnovski/mini.extra",
    "https://github.com/nvim-mini/mini.notify",
    "https://github.com/rebelot/kanagawa.nvim",
})

--------------------------------------------------
-- Matrix Intro
--------------------------------------------------

vim.api.nvim_create_autocmd("VimEnter", {
  callback = function()
    if vim.fn.argc() == 0 then
      dofile(vim.fn.stdpath("config") .. "/matrix.lua").start()
    end
  end,
})

-- ASCII Fallback: matrix.lua -> matrix_ascii.lua
-- Skip with Anykey

--------------------------------------------------
-- Core options
--------------------------------------------------

-- Leader Key (Space)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

local opt = vim.opt
-- shortens vim.opt to opt

-- UI
opt.termguicolors = true
opt.cursorline = true
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.foldcolumn = "auto:1"

-- Indentation
opt.tabstop = 4
opt.shiftwidth = 4
opt.softtabstop = 4
opt.expandtab = true
opt.smartindent = true

-- Search
opt.ignorecase = true
opt.smartcase = true

-- Split behavior
opt.splitright = true
opt.splitbelow = true

-- Persistent undo
opt.undofile = true

-- Startup message
opt.shortmess:append("Ic")

-- Disable mouse
opt.mouse = ""

-- Show whitespace
opt.list = true
opt.listchars = { tab = "→ ", space = "·", trail = "•", nbsp = "␣" }
-- opt.listchars = { tab = ">-", space = "·", trail = "~", nbsp = "_" }

-- Theme
vim.cmd.colorscheme("kanagawa-wave")
-- vim.cmd.colorscheme("kanagawa-dragon")
-- vim.cmd.colorscheme("habamax")

--------------------------------------------------
-- Spellcheck
--------------------------------------------------

opt.spell = true
opt.spelllang = { "en" }

local map = vim.keymap.set
local spell_languages = { { "en" }, { "de" }, { "de", "en" } }
local spell_index = 1

local function spell_status()
    return vim.wo.spell
        and "SPELL: " .. table.concat(opt.spelllang:get(), ","):upper()
        or "SPELL: OFF"
end

map("n", "<leader>st", function()
    vim.wo.spell = not vim.wo.spell
    local state = vim.wo.spell and "ACTIVATED (" .. table.concat(opt.spelllang:get(), ",") .. ")" or "DEACTIVATED"
    vim.notify("Spellcheck: " .. state, vim.log.levels.INFO)
    vim.cmd.redrawstatus()
end, { desc = "Toggle Spellcheck (On/Off)" })

map("n", "<leader>sl", function()
    spell_index = spell_index % #spell_languages + 1
    opt.spelllang = spell_languages[spell_index]
    vim.wo.spell = true
    vim.notify("Spellcheck language changed to: " .. table.concat(opt.spelllang:get(), ","):upper(), vim.log.levels.INFO)
    vim.cmd.redrawstatus()
end, { desc = "Switch Spellcheck Language (EN -> DE -> DE+EN)" })
map("n", "<leader>ss", function() MiniExtra.pickers.spellsuggest() end, { desc = "Spelling suggestions" })
map("n", "<leader>sd", function()
    local word = vim.fn.expand("<cword>")
    if word == "" then
        vim.notify("No word under cursor", vim.log.levels.WARN)
        return
    end

    vim.cmd.normal({ args = { "zg" }, bang = true })
    vim.notify("Added to dictionary: " .. word, vim.log.levels.INFO)
end, { desc = "Add word to dictionary" })
map("n", "<leader>sn", "]s", { desc = "Next spelling error" })
map("n", "<leader>sp", "[s", { desc = "Previous spelling error" })
map("n", "<leader>sD", function()
    local spellfile = vim.bo.spellfile
    if spellfile == "" then
        local language = vim.split(vim.bo.spelllang, ",", { plain = true })[1]
        if not language or language == "" then
            vim.notify("No spell language is configured", vim.log.levels.ERROR)
            return
        end

        local runtime_dir
        for _, dir in ipairs(vim.opt.runtimepath:get()) do
            if vim.fn.filewritable(dir) == 2 then
                runtime_dir = dir
                break
            end
        end
        if not runtime_dir then
            vim.notify("No writable runtime directory for the spell dictionary", vim.log.levels.ERROR)
            return
        end

        spellfile = vim.fs.joinpath(runtime_dir, "spell", language .. "." .. vim.o.encoding .. ".add")
    end

    local path = vim.fn.expand(vim.split(spellfile, ",", { plain = true })[1])
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    vim.cmd({ cmd = "edit", args = { path } })
end, { desc = "Edit spelling dictionary" })

vim.api.nvim_create_autocmd("BufWritePost", {
    pattern = "*.add",
    callback = function(args)
        vim.cmd({ cmd = "mkspell", bang = true, args = { args.file } })
        vim.notify("Spell dictionary rebuilt", vim.log.levels.INFO)
    end,
})

--------------------------------------------------
-- mini.nvim: modules with default settings
--------------------------------------------------

local icons = require("mini.icons")
icons.setup()
icons.tweak_lsp_kind()

for _, module in ipairs({
    "ai", "align", "comment", "extra", "files", "git", "indentscope", "notify", "pairs", "pick", "surround",
}) do
    require("mini." .. module).setup()
end

require("mini.basics").setup({
    mappings = {
        windows = true,
        search = true,
    },
    autocommands = {
        basic = true,
    },
})

--------------------------------------------------
-- mini.clue: keymap hints
--------------------------------------------------

require("mini.clue").setup({
    triggers = {
        { mode = "n", keys = "<Leader>" },
        { mode = "x", keys = "<Leader>" },
        { mode = "n", keys = "<LocalLeader>" },
        { mode = "x", keys = "<LocalLeader>" },
        { mode = "n", keys = "g" },
        { mode = "x", keys = "g" },
        { mode = "n", keys = "z" },
        { mode = "x", keys = "z" },
        { mode = "n", keys = "[" },
        { mode = "n", keys = "]" },
        { mode = "n", keys = '"' },
        { mode = "x", keys = '"' },
        { mode = "n", keys = "<C-w>" },
    },
    clues = {
        { mode = "n", keys = "<Leader>c", desc = "Code" },
        { mode = "n", keys = "<Leader>b", desc = "Checkboxes" },
        { mode = "x", keys = "<Leader>b", desc = "Checkboxes" },
        { mode = "n", keys = "<Leader>f", desc = "Pick" },
        { mode = "n", keys = "<Leader>g", desc = "Git" },
        { mode = "n", keys = "<Leader>gh", desc = "Hunks" },
        { mode = "n", keys = "<Leader>m", desc = "Animation" },
        { mode = "n", keys = "<Leader>s", desc = "Spellcheck" },
        { mode = "n", keys = "<Leader>ss", desc = "Spelling suggestions" },
        { mode = "n", keys = "<Leader>sd", desc = "Add word to dictionary" },
        { mode = "n", keys = "<Leader>sn", desc = "Next spelling error" },
        { mode = "n", keys = "<Leader>sp", desc = "Previous spelling error" },
        { mode = "n", keys = "<Leader>sD", desc = "Edit spelling dictionary" },
        { mode = "n", keys = "<Leader>t", desc = "Typst" },
        { mode = "n", keys = "<Leader>N", desc = "Notification history" },
        { mode = "n", keys = "<Leader>R", desc = "Restart Neovim" },
        { mode = "n", keys = "<Leader>U", desc = "Update plugins" },
        { mode = "n", keys = "<Leader><Tab>", desc = "Tabs" },
        { mode = "n", keys = "<Leader><Tab><Tab>", desc = "New tab" },
        { mode = "n", keys = "<Leader><Tab>n", desc = "Next tab" },
        { mode = "n", keys = "<Leader><Tab>p", desc = "Previous tab" },
        { mode = "n", keys = "<Leader><Tab>c", desc = "Close tab" },
        { mode = "n", keys = "<Leader><Tab>o", desc = "Keep current tab only" },
        require("mini.clue").gen_clues.builtin_completion(),
        require("mini.clue").gen_clues.g(),
        require("mini.clue").gen_clues.marks(),
        require("mini.clue").gen_clues.registers(),
        require("mini.clue").gen_clues.windows(),
        require("mini.clue").gen_clues.z(),
    },
    window = {
        delay = 300,
        config = {
            width = "auto",
        },
    },
})

vim.api.nvim_create_autocmd("FileType", {
    pattern = "diff",
    callback = function(args)
        MiniClue.ensure_buf_triggers(args.buf)
    end,
})

--------------------------------------------------
-- mini.animate: animations
--------------------------------------------------

local animate = require("mini.animate")
vim.api.nvim_set_hl(0, "MiniAnimateCursor", {
    fg = "#000000",
    bg = "#00FF00",
})

animate.setup({
    cursor = {
        enable = true,
        timing = animate.gen_timing.linear({ duration = 200, unit = "total" }),
        path = animate.gen_path.walls({ width = 10 }),
    },
    scroll = {
        enable = true,
        timing = animate.gen_timing.linear({ duration = 150, unit = "total" }),
        subscroll = animate.gen_subscroll.equal({ max_output_steps = 120 }),
    },
    resize = {
        enable = true,
        timing = animate.gen_timing.linear({ duration = 150, unit = "total" }),
    },
    open = {
        enable = true,
        timing = animate.gen_timing.linear({ duration = 300, unit = "total" }),
    },
    close = {
        enable = true,
        timing = animate.gen_timing.linear({ duration = 300, unit = "total" }),
    },
})

local animate_enabled = true
map("n", "<leader>ma", function()
    animate_enabled = not animate_enabled
    vim.g.minianimate_disable = not animate_enabled
    vim.notify("mini.animate: " .. (animate_enabled and "enabled" or "disabled"), vim.log.levels.INFO)
end, { desc = "Toggle mini.animate" })

--------------------------------------------------
-- mini.nvim: interface and completion
--------------------------------------------------

-- Diff signs
require("mini.diff").setup({
    view = { style = "sign", signs = { add = "▒", change = "▒", delete = "▒" } },
})

-- Statuscolumn, tabline, and statusline
local statuscolumn = require("mini.statuscolumn")
statuscolumn.setup({
    content = statuscolumn.gen_content.main({
        { format = "=lfs", sep = "▏" },
        { pos = "cursor", sep = "▍" },
        { ltype = "virt", lnum = "•" },
        { ltype = "wrap", lnum = "↳" },
        { win = "inactive", sep = " " },
    }),
    dim_inactive = true,
})
require("mini.tabline").setup()

local statusline = require("mini.statusline")
statusline.setup({
    content = {
        active = function()
            local mode, mode_hl = statusline.section_mode({ trunc_width = 120 })
            return statusline.combine_groups({
                { hl = mode_hl, strings = { mode } },
                {
                    hl = "MiniStatuslineDevinfo",
                    strings = {
                        statusline.section_git({ trunc_width = 75 }),
                        statusline.section_diagnostics({ trunc_width = 75 }),
                    },
                },
                "%<",
                { hl = "MiniStatuslineFilename", strings = { statusline.section_filename({ trunc_width = 140 }) } },
                "%=",
                { hl = "MiniStatuslineModeOther", strings = { spell_status() } },
                { hl = "MiniStatuslineFileinfo", strings = { statusline.section_fileinfo({ trunc_width = 120 }) } },
                { hl = mode_hl, strings = { statusline.section_location({ trunc_width = 75 }) } },
            })
        end,
    },
})

-- Completion
require("mini.completion").setup({
    sources = {
        { name = "lsp", freq = 1 },
        { name = "omni", freq = 2 },
        { name = "keyword", freq = 3 },
    },
    window = { info = { border = "solid" }, signature = { border = "solid" } },
    fallback_action = function() return "" end,
})

--------------------------------------------------
-- Language servers
--------------------------------------------------

-- Python: basedpyright and Ruff
vim.api.nvim_create_autocmd("FileType", {
    pattern = "python",
    callback = function(args)
        local name = vim.api.nvim_buf_get_name(args.buf)
        local found = vim.fs.find(
            { "pixi.toml", "pyproject.toml", "setup.py", ".git" },
            { upward = true, path = name ~= "" and name or nil }
        )
        local root = found[1] and vim.fs.dirname(found[1]) or vim.fn.getcwd()
        local bin = root .. "/.pixi/envs/default/bin"
        local executables = {
            basedpyright = { bin .. "/basedpyright-langserver", "basedpyright-langserver" },
            ruff = { bin .. "/ruff", "ruff" },
            python = { bin .. "/python", "python" },
        }

        for key, paths in pairs(executables) do
            if vim.fn.executable(paths[1]) == 1 then
                executables[key] = paths[1]
            else
                executables[key] = paths[2]
            end
        end

        local clients = vim.lsp.get_clients({ bufnr = args.buf })
        local function active(name)
            for _, client in ipairs(clients) do
                if client.name == name then return true end
            end
        end

        if not active("basedpyright") and vim.fn.executable(executables.basedpyright) == 1 then
            vim.lsp.start({
                name = "basedpyright",
                cmd = { executables.basedpyright, "--stdio" },
                root_dir = root,
                settings = { python = { pythonPath = executables.python } },
            }, { bufnr = args.buf })
        end
        if not active("ruff") and vim.fn.executable(executables.ruff) == 1 then
            vim.lsp.start({
                name = "ruff",
                cmd = { executables.ruff, "server" },
                root_dir = root,
            }, { bufnr = args.buf })
        end
    end,
})

-- Markdown: rumdl
local function markdown_project(bufnr)
    local name = vim.api.nvim_buf_get_name(bufnr)
    local found = vim.fs.find(
        { "pixi.toml", ".rumdl.toml", "rumdl.toml", "pyproject.toml", ".git" },
        { upward = true, path = name ~= "" and name or nil }
    )
    local root = found[1] and vim.fs.dirname(found[1]) or vim.fn.getcwd()
    local local_rumdl = root .. "/.pixi/envs/default/bin/rumdl"
    local rumdl = vim.fn.executable(local_rumdl) == 1 and local_rumdl or "rumdl"

    return root, vim.fn.executable(rumdl) == 1 and rumdl or nil
end

vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function(args)
        local root, rumdl = markdown_project(args.buf)
        if not rumdl then return end

        for _, client in ipairs(vim.lsp.get_clients({ bufnr = args.buf })) do
            if client.name == "rumdl" then return end
        end

        vim.lsp.start({
            name = "rumdl",
            cmd = { rumdl, "server" },
            root_dir = root,
        }, { bufnr = args.buf })
    end,
})

local function toggle_markdown_checkboxes(first_line, last_line)
    if vim.bo.filetype ~= "markdown" then
        vim.notify("Current buffer is not a Markdown file", vim.log.levels.WARN)
        return
    end

    local lines = vim.api.nvim_buf_get_lines(0, first_line - 1, last_line, false)
    local changed = false
    for i, line in ipairs(lines) do
        local prefix, state, suffix = line:match("^(%s*[-+*]%s+%[)([ xX])(%].*)$")
        if prefix then
            lines[i] = prefix .. (state == " " and "x" or " ") .. suffix
            changed = true
        end
    end

    if not changed then
        vim.notify("No Markdown checkboxes in the selected line(s)", vim.log.levels.WARN)
        return
    end

    vim.api.nvim_buf_set_lines(0, first_line - 1, last_line, false, lines)
end

map("n", "<leader>bb", function()
    local line = vim.fn.line(".")
    toggle_markdown_checkboxes(line, line)
end, { desc = "Toggle Markdown checkbox" })
map("x", "<leader>bb", function()
    local anchor = vim.fn.getpos("v")[2]
    local cursor = vim.fn.line(".")
    toggle_markdown_checkboxes(math.min(anchor, cursor), math.max(anchor, cursor))
end, { desc = "Toggle Markdown checkboxes" })

-- Typst: Tinymist
local function typst_project()
    local name = vim.api.nvim_buf_get_name(0)
    local found = vim.fs.find({ "typst.toml", "pixi.toml", ".git" }, {
        upward = true,
        path = name ~= "" and name or nil,
    })
    local root = found[1] and vim.fs.dirname(found[1]) or vim.fn.getcwd()
    local local_tinymist = root .. "/.pixi/envs/default/bin/tinymist"
    local tinymist = vim.fn.executable(local_tinymist) == 1 and local_tinymist or "tinymist"

    return root, vim.fn.executable(tinymist) == 1 and tinymist or nil
end

vim.api.nvim_create_autocmd("FileType", {
    pattern = "typst",
    callback = function(args)
        local root, tinymist = typst_project()
        if not tinymist then return end

        for _, client in ipairs(vim.lsp.get_clients({ bufnr = args.buf })) do
            if client.name == "tinymist" then return end
        end

        vim.lsp.start({
            name = "tinymist",
            cmd = { tinymist, "lsp" },
            root_dir = root,
            settings = {
                formatterMode = "typstyle",
                formatterIndentSize = 4,
                formatterProseWrap = "sentence",
            },
        }, { bufnr = args.buf })
    end,
})

local notified_lsp_clients = {}
vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if not client or notified_lsp_clients[client.id] then return end

        notified_lsp_clients[client.id] = true
        vim.notify("Connected: " .. client.name, vim.log.levels.INFO)
    end,
})

--------------------------------------------------
-- Typst commands
--------------------------------------------------

map("n", "<leader>tc", function()
    if vim.bo.filetype ~= "typst" then
        vim.notify("Current buffer is not a Typst file", vim.log.levels.WARN)
        return
    end

    local root, tinymist = typst_project()
    if not tinymist then
        vim.notify("Tinymist not found in Pixi environment or PATH", vim.log.levels.ERROR)
        return
    end

    if vim.bo.modified then vim.cmd.write() end
    local file = vim.api.nvim_buf_get_name(0)
    vim.notify("Compiling Typst...", vim.log.levels.INFO)
    vim.system({ tinymist, "compile", file }, { cwd = root }, function(result)
        vim.schedule(function()
            if result.code == 0 then
                vim.notify("Typst compiled successfully", vim.log.levels.INFO)
            else
                vim.notify(result.stderr ~= "" and result.stderr or "Typst compilation failed", vim.log.levels.ERROR)
            end
        end)
    end)
end, { desc = "Typst: Compile file" })

--------------------------------------------------
-- LSP information command
--------------------------------------------------

vim.api.nvim_create_user_command("LspInfo", function()
    local clients = vim.lsp.get_clients({ bufnr = 0 })
    if #clients == 0 then
        print("No active LSP clients attached to current buffer.")
        return
    end
    print("--- Active LSP Clients ---")
    for _, client in ipairs(clients) do
        print("Name: " .. client.name .. " (ID: " .. client.id .. ")")
        print("Root Dir: " .. (client.config.root_dir or "N/A"))
        local python = client.config.settings and client.config.settings.python
        if python then print("Python Path: " .. (python.pythonPath or "N/A")) end
        print("--------------------------")
    end
end, { desc = "Show active LSP client info for current buffer" })

--------------------------------------------------
-- File and completion keymaps
--------------------------------------------------

map("n", "<leader>U", function() vim.pack.update() end, { desc = "Update plugins" })
map("n", "<leader>R", "<cmd>restart<cr>", { desc = "Restart Neovim" })
map("n", "<leader>N", function() MiniNotify.show_history() end, { desc = "Notification history" })

map("n", "<leader><Tab><Tab>", "<cmd>tabnew<cr>", { desc = "New tab" })
map("n", "<leader><Tab>n", "<cmd>tabnext<cr>", { desc = "Next tab" })
map("n", "<leader><Tab>p", "<cmd>tabprevious<cr>", { desc = "Previous tab" })
map("n", "<leader><Tab>c", "<cmd>tabclose<cr>", { desc = "Close tab" })
map("n", "<leader><Tab>o", "<cmd>tabonly<cr>", { desc = "Keep current tab only" })

map("n", "-", function() MiniFiles.open() end, { desc = "Open MiniFiles" })
map("i", "<Tab>", [[pumvisible() ? "\<C-n>" : "\<Tab>"]], { expr = true, replace_keycodes = false })
map("i", "<S-Tab>", [[pumvisible() ? "\<C-p>" : "\<S-Tab>"]], { expr = true, replace_keycodes = false })

local pick = {
    ["<leader>ff"] = { MiniPick.builtin.files, "Pick files" },
    ["<leader>fg"] = { MiniPick.builtin.grep_live, "Live grep (search in files)" },
    ["<leader>fb"] = { MiniPick.builtin.buffers, "Pick buffers" },
}
for key, value in pairs(pick) do map("n", key, value[1], { desc = value[2] }) end

--------------------------------------------------
-- LSP keymaps
--------------------------------------------------

for key, value in pairs({
    gd = { vim.lsp.buf.definition, "LSP: Go to definition" },
    K = { vim.lsp.buf.hover, "LSP: Hover documentation" },
    ["<leader>cr"] = { vim.lsp.buf.rename, "LSP: Rename symbol" },
    ["<leader>ca"] = { vim.lsp.buf.code_action, "LSP: Code action" },
    ["<leader>cf"] = {
        function()
            local clients = vim.lsp.get_clients({ bufnr = 0, method = "textDocument/formatting" })
            if #clients == 0 then
                vim.notify("No LSP client provides document formatting", vim.log.levels.WARN)
                return
            end
            vim.lsp.buf.format({
                async = true,
                filter = function(client)
                    return client.name == "tinymist" or client.name == "ruff" or client.name == "rumdl"
                end,
            })
        end,
        "LSP: Format file",
    },
}) do
    map("n", key, value[1], { desc = value[2] })
end

--------------------------------------------------
-- Git and diff keymaps
--------------------------------------------------

map("n", "]h", function() MiniDiff.goto_hunk("next") end, { desc = "Next hunk" })
map("n", "[h", function() MiniDiff.goto_hunk("prev") end, { desc = "Previous hunk" })
for _, mode in ipairs({ "n", "x" }) do
    map(mode, "<leader>ghs", 'v:lua.MiniDiff.operator("apply")', { expr = mode == "n", desc = "Stage hunk" })
    map(mode, "<leader>ghr", 'v:lua.MiniDiff.operator("reset")', { expr = mode == "n", desc = "Reset hunk" })
end
map("n", "<leader>gc", function() MiniGit.show_at_cursor() end, { desc = "Git details at cursor" })
map("n", "<leader>gB", function() MiniExtra.pickers.git_branches() end, { desc = "Git: Browse branches" })
map("n", "<leader>gC", function() MiniExtra.pickers.git_commits() end, { desc = "Git: Browse commits" })
map("n", "<leader>gf", function() MiniExtra.pickers.git_files() end, { desc = "Git: Browse tracked files" })
map("n", "<leader>ghU", function() MiniExtra.pickers.git_hunks() end, { desc = "Git: Browse unstaged hunks" })
map("n", "<leader>ghS", function() MiniExtra.pickers.git_hunks({ scope = "staged" }) end, {
    desc = "Git: Browse staged hunks",
})

--------------------------------------------------
-- Register picker
--------------------------------------------------

map("n", "<leader>fr", function()
    local registers = { '"', "-", ":", ".", "%", "#", "/", "=", "?", "_" }
    for i = 0, 9 do registers[#registers + 1] = tostring(i) end
    for i = 0, 25 do registers[#registers + 1] = string.char(string.byte("a") + i) end

    local items = {}
    for _, reg in ipairs(registers) do
        local value = vim.fn.getreg(reg)
        if value and value ~= "" then
            local display = value:gsub("\n", "\\n")
            if #display > 50 then display = display:sub(1, 47) .. "..." end
            items[#items + 1] = { text = string.format(":%s: %s", reg, display), value = value }
        end
    end
    MiniPick.start({
        source = {
            name = "Registers",
            items = items,
            choose = function(item)
                if item then
                    vim.schedule(function() vim.api.nvim_put(vim.split(item.value, "\n"), "c", true, true) end)
                end
            end,
        },
    })
end, { desc = "Pick registers" })