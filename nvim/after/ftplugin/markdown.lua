require("prose").setup()

vim.keymap.set("n", "<leader>mp", "<CMD>Markdown2PDF<CR>", {
    buf = 0,
    desc = "Export Markdown to PDF",
})
vim.b.undo_ftplugin = vim.b.undo_ftplugin .. " | silent! execute 'nunmap <buffer> <leader>mp'"

