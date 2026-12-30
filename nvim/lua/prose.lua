local M = {}

function M.setup()
    vim.opt_local.linebreak = true
    vim.opt_local.spell = true
    vim.opt_local.spelllang = "en_us"
    vim.opt_local.wrap = true
    vim.opt_local.wrapmargin = 0

    local undo = "setlocal linebreak< spell< spelllang< wrap< wrapmargin<"
    for _, key in ipairs({ "j", "k" }) do
        vim.keymap.set({ "n", "x" }, key, function()
            return vim.v.count == 0 and "g" .. key or key
        end, { buf = 0, expr = true })
        undo = undo .. (" | silent! execute 'nunmap <buffer> %s' | silent! execute 'xunmap <buffer> %s'")
            :format(key, key)
    end

    local undo_ftplugin = vim.b.undo_ftplugin
    vim.b.undo_ftplugin = undo_ftplugin and undo_ftplugin .. " | " .. undo or undo
end

return M
