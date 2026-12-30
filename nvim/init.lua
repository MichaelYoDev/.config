-- SET =========================================================================
vim.o.cursorline = true
vim.o.guicursor = ''
vim.o.number = true
vim.o.relativenumber = true
vim.o.scrolloff = 8
vim.o.signcolumn = 'yes'
vim.o.termguicolors = true
vim.o.winborder = 'rounded'
vim.o.showmode = false

vim.o.expandtab = true
vim.o.shiftwidth = 4
vim.o.smartindent = true
vim.o.softtabstop = 4
vim.o.tabstop = 4
vim.o.wrap = false

vim.o.clipboard = 'unnamedplus'
vim.o.swapfile = false
vim.o.undofile = true

vim.o.ignorecase = true
vim.o.smartcase = true

vim.o.completeopt = { 'fuzzy', 'menu', 'menuone', 'noselect', 'popup' }

vim.o.showtabline = 2
vim.o.statusline = [[%!v:lua.require('stuff').MyStatusLine()]]
vim.o.tabline = [[%!v:lua.require('stuff').BufferTabline()]]

vim.o.confirm = true
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.inccommand = "split"
vim.o.linebreak = true
vim.o.breakindent = true

-- LSP =========================================================================
vim.lsp.enable({
    'bashls',
    'blood',
    'cssls',
    'gopls',
    'harper_ls',
    'html',
    'jdtls',
    'lua_ls',
    'pylsp',
    'rust_analyzer',
    'tinymist',
    'tombi',
    'ts_ls'
})

vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('myLSP', {}),
    callback = function(args)
        local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
        if client:supports_method('textDocument/completion') then
            local chars = {}; for i = 32, 126 do table.insert(chars, string.char(i)) end
            client.server_capabilities.completionProvider.triggerCharacters = chars
            vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
        end
    end,
})

-- AUTOCOMMANDS =================================================================
vim.api.nvim_create_autocmd("TextYankPost", {
    group = vim.api.nvim_create_augroup("HighlightYank", {}),
    pattern = "*",
    callback = function()
        vim.hl.hl_op({ higroup = "IncSearch", timeout = 50 })
    end,
})

vim.api.nvim_create_autocmd("BufWritePre", {
    group = vim.api.nvim_create_augroup("TrimWhitespace", {
        clear = true,
    }),
    callback = function()
        if vim.bo.buftype ~= "" then return end
        if vim.bo.filetype == "markdown" then return end
        if not vim.bo.modifiable then return end

        local view = vim.fn.winsaveview()
        vim.cmd([[keeppatterns %s/\s\+$//e]])
        vim.fn.winrestview(view)
    end,
})

vim.api.nvim_create_autocmd("BufReadPost", {
    callback = function(args)
        local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
        local line_count = vim.api.nvim_buf_line_count(args.buf)
        if mark[1] > 0 and mark[1] <= line_count then
            vim.api.nvim_win_set_cursor(0, mark)
            vim.schedule(function()
                vim.cmd("normal! zz")
            end)
        end
    end,
})

-- COMMANDS ====================================================================
vim.api.nvim_create_user_command("Markdown2PDF", function()
    require("stuff").markdown2pdf()
end, {})

-- PLUGINS =====================================================================
vim.pack.add({
    { src = 'https://github.com/brianhuster/live-preview.nvim' },
    { src = 'https://github.com/chomosuke/typst-preview.nvim' },
    { src = 'https://github.com/f-person/auto-dark-mode.nvim' },
    { src = 'https://github.com/nvim-mini/mini.pick' },
    { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
    { src = 'https://github.com/rose-pine/neovim',                name = 'rose-pine' },
    { src = 'https://github.com/anomalyco/blood' },
})

require('mini.pick').setup()
vim.cmd.colorscheme('rose-pine')

-- BLOOD =======================================================================
vim.opt.rtp:append(vim.fn.stdpath('data') .. '/site/pack/core/opt/blood/editors/nvim')
vim.cmd('runtime! ftdetect/blood.lua')

vim.api.nvim_create_autocmd('User', {
    pattern = 'TSUpdate',
    callback = function()
        require('nvim-treesitter.parsers').blood = {
            tier = 3,
            install_info = {
                url = 'https://github.com/anomalyco/tree-sitter-blood',
                revision = 'main',
            },
        }
    end,
})

vim.api.nvim_create_autocmd('FileType', {
    pattern = 'blood',
    callback = function(args)
        vim.treesitter.start(args.buf)
    end,
})

-- KEYMAPS =====================================================================
vim.g.mapleader = ' '

local m = vim.keymap.set
local snippets = require('snippets')

m('i', '<C-e>', snippets.expand)
m('n', '<C-f>', '<CMD>Open .<CR>')

m('n', '<leader>bd', ':bdelete<CR>')

m('n', '<leader>e', '<CMD>Ex<CR>')
m('n', '<leader>f', '<CMD>Pick files<CR>')
m('n', '<leader>h', '<CMD>Pick help<CR>')
m('n', '<leader>g', '<CMD>Pick grep_live<CR>')

m('n', '<leader>lf', vim.lsp.buf.format)

local pluginStash = require('pluginStash')
m('n', '<leader>pl', pluginStash.list)
m('n', '<leader>pu', pluginStash.update_all)
m('n', '<leader>pd', pluginStash.delete)

m('x', '<leader>p', '"_dP')
m({ 'n', 'v' }, '<leader>d', '"_d')
