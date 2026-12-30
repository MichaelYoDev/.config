-- The stock Markdown ftplugin also sources HTML's ftplugin.
if vim.bo.filetype ~= 'html' then return end

vim.keymap.set('n', '<leader>pc', '<CMD>LivePreview close<CR>', { buf = 0, desc = 'Stop HTML preview' })
vim.keymap.set('n', '<leader>ps', '<CMD>LivePreview start<CR>', { buf = 0, desc = 'Start HTML preview' })
vim.b.undo_ftplugin = vim.b.undo_ftplugin
    .. " | silent! execute 'nunmap <buffer> <leader>pc'"
    .. " | silent! execute 'nunmap <buffer> <leader>ps'"
