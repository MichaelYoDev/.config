require("prose").setup()

vim.keymap.set("n", "<leader>te", "<CMD>LspTinymistExportPdf<CR>", { buf = 0, desc = "Export Typst to PDF" })
vim.keymap.set("n", "<leader>tp", "<CMD>TypstPreview<CR>", { buf = 0, desc = "Preview Typst" })

vim.opt_local.shiftwidth = 4
vim.opt_local.tabstop = 4
vim.opt_local.expandtab = true

vim.b.undo_ftplugin = vim.b.undo_ftplugin
    .. " | setlocal shiftwidth< tabstop< expandtab<"
    .. " | silent! execute 'nunmap <buffer> <leader>te'"
    .. " | silent! execute 'nunmap <buffer> <leader>tp'"
