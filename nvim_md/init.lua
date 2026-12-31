-- SET =========================================================================
local o = vim.opt

o.guicursor = ""
o.scrolloff = 8
o.signcolumn = "yes"
o.termguicolors = true
o.winborder = "rounded"

o.tabstop = 4
o.shiftwidth = 4
o.expandtab = true
o.smartindent = true

o.clipboard = "unnamedplus"
o.swapfile = false
o.undofile = true

o.ignorecase = true
o.smartcase = true

vim.g.mapleader = " "

local m = vim.keymap.set
local au = vim.api.nvim_create_autocmd

-- MARKDOWN ====================================================================
o.wrap = true
o.linebreak = true
o.breakindent = true
o.breakindentopt = "shift:2"
o.textwidth = 0
o.wrapmargin = 0
o.formatoptions:remove("t")

o.spell = true
o.spelllang = "en_us"

m({ "n", "x" }, "j", function()
    return vim.v.count == 0 and "gj" or "j"
end, { expr = true })

m({ "n", "x" }, "k", function()
    return vim.v.count == 0 and "gk" or "k"
end, { expr = true })

-- AUTO-SAVE ===================================================================
o.autowriteall = true

au({ "InsertLeave", "TextChanged", "BufLeave", "FocusLost" }, {
    group = vim.api.nvim_create_augroup("AutoSave", { clear = true }),
    callback = function(args)
        local b = vim.bo[args.buf]

        if b.buftype == ""
            and b.modified
            and b.modifiable
            and not b.readonly
            and vim.api.nvim_buf_get_name(args.buf) ~= ""
        then
            vim.api.nvim_buf_call(args.buf, function()
                vim.cmd("silent update")
            end)
        end
    end,
})

-- PLUGINS =====================================================================
vim.pack.add({
    { src = "https://github.com/MeanderingProgrammer/render-markdown.nvim" },
    -- { src = "https://github.com/neanias/everforest-nvim", name = "everforest" },
    { src = "https://github.com/rose-pine/neovim",                         name = "rose-pine" },
})

require("render-markdown").setup({
    checkbox = {
        checked = {
            scope_highlight = "@markup.strikethrough",
        },
    },
})

-- require("everforest").setup({
--     background = "hard",
--     transparent_background_level = 1,
-- })

vim.cmd.colorscheme("rose-pine")

-- SNIPPETS ====================================================================
local function next_weekday(target)
    local days = {
        sun = 1,
        mon = 2,
        tue = 3,
        wed = 4,
        thu = 5,
        fri = 6,
        sat = 7,
    }

    local today = os.date("*t")
    local diff = (days[target] - today.wday + 7) % 7

    if diff == 0 then diff = 7 end

    today.day = today.day + diff

    return os.date("--> %m/%d", os.time(today))
end

local snippet = {
    date  = function() return os.date("%Y-%m-%d") end,
    warn  = "> [!WARNING]\n> ${1}",
    info  = "> [!INFO]\n> ${1}",
    tip   = "> [!TIP]\n> ${1}",
    note  = "> [!NOTE]\n> ${1}",
    link  = "[${1:alt text}](${2:link})",
    img   = "![${1:alt text}](${2:path/to/image.png})",
    table = [[
| ${1:Header 1} | ${2:Header 2} |
| --- | --- |
| ${3:Row 1 Col 1} | ${4:Row 1 Col 2} |
]],

    mon   = function() return next_weekday("mon") end,
    tue   = function() return next_weekday("tue") end,
    wed   = function() return next_weekday("wed") end,
    thu   = function() return next_weekday("thu") end,
    fri   = function() return next_weekday("fri") end,
    sat   = function() return next_weekday("sat") end,
    sun   = function() return next_weekday("sun") end,
    tod   = function() return os.date("--> %m/%d") end,
}

local function expand_snippet()
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    local line = vim.api.nvim_get_current_line()
    local trigger = line:sub(1, col):match("(%w+)$")

    if not trigger then return end

    local snip = snippet[trigger]

    if snip then
        local start_col = col - #trigger
        local expansion = type(snip) == "function" and snip() or snip

        vim.api.nvim_buf_set_text(
            0, row - 1, start_col, row - 1, col, { "" }
        )

        vim.snippet.expand(expansion)
    end
end

-- CHECKBOXES ==================================================================
local function checkbox(state)
    local line = vim.api.nvim_get_current_line()

    local updated, count = line:gsub(
        "^(%s*[-*+]%s+)%[([ xX%-])%]",
        function(prefix, current)
            local next_state = state

            if not next_state then
                next_state = (current == "x" or current == "X")
                    and " " or "x"
            end

            return prefix .. "[" .. next_state .. "]"
        end,
        1
    )

    if count > 0 then
        vim.api.nvim_set_current_line(updated)
    end
end

-- PDF EXPORT ==================================================================
local function markdown2pdf()
    local input = vim.api.nvim_buf_get_name(0)

    if input == "" or vim.fn.expand("%:e") ~= "md" then
        vim.notify("Not a Markdown file", vim.log.levels.WARN)
        return
    end

    if vim.fn.executable("pandoc") ~= 1 then
        vim.notify("Pandoc is not installed", vim.log.levels.ERROR)
        return
    end

    vim.cmd("update")

    local output = vim.fn.expand("~/Downloads/")
        .. vim.fn.expand("%:t:r") .. ".pdf"

    vim.system({
        "pandoc",
        input,
        "-o", output,
        "-V", "geometry:margin=1in",
    }, {
        text = true,
        cwd = vim.fn.fnamemodify(input, ":h"),
    }, function(result)
        vim.schedule(function()
            if result.code == 0 then
                vim.notify("PDF saved to " .. output)
            else
                vim.notify(
                    result.stderr or "Conversion failed",
                    vim.log.levels.ERROR
                )
            end
        end)
    end)
end

-- KEYMAPS =====================================================================
m("i", "<C-e>", expand_snippet, {
    desc = "Expand snippet",
})

m("n", "<leader>e", vim.cmd.Explore, {
    desc = "File explorer",
})

m("n", "<leader>c", function()
    checkbox()
end, {
    desc = "Toggle checkbox",
})

m("n", "<leader>i", function()
    checkbox("-")
end, {
    desc = "Mark checkbox in progress",
})

m("n", "<leader>n", "0i- [ ] ", {
    desc = "New checkbox",
})

m("n", "<leader>s", "1z=", {
    desc = "Replace word with first spelling suggestion",
})

m("n", "<leader>mp", markdown2pdf, {
    desc = "Export Markdown to PDF",
})

m("x", "<leader>p", '"_dP', {
    desc = "Paste without yanking",
})

m({ "n", "v" }, "<leader>d", '"_d', {
    desc = "Delete without yanking",
})
