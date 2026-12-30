local M = {}
local list_buf

function M.list()
    local plugins = vim.pack.get()
    if #plugins == 0 then
        vim.notify('No plugins installed', vim.log.levels.INFO)
        return
    end

    local lines = { 'Installed plugins:', '' }
    for _, p in ipairs(plugins) do
        local status = p.active and '[active]' or '[inactive]'
        local update = p.rev_to and p.rev_to ~= p.rev and ' (update available)' or ''
        table.insert(lines, ('  %s %s%s'):format(status, p.spec.name, update))
        table.insert(lines, ('    src: %s'):format(p.spec.src))
        table.insert(lines, ('    rev: %s'):format(p.rev or 'unknown'))
        table.insert(lines, '')
    end

    if not list_buf or not vim.api.nvim_buf_is_valid(list_buf) then
        list_buf = vim.api.nvim_create_buf(false, true)
        vim.bo[list_buf].bufhidden = 'wipe'
        vim.api.nvim_buf_set_name(list_buf, 'pluginStash')
    end

    vim.bo[list_buf].modifiable = true
    vim.api.nvim_buf_set_lines(list_buf, 0, -1, false, lines)
    vim.bo[list_buf].modified = false
    vim.bo[list_buf].modifiable = false
    vim.cmd.buffer({ args = { tostring(list_buf) }, mods = { hide = true } })
end

function M.delete()
    local inactive = vim.tbl_filter(function(p)
        return not p.active
    end, vim.pack.get())

    if #inactive == 0 then
        vim.notify('No inactive plugins to remove', vim.log.levels.INFO)
        return
    end

    local names = vim.tbl_map(function(p) return p.spec.name end, inactive)
    vim.ui.select(names, { prompt = 'Remove plugin:' }, function(choice)
        if not choice then return end
        vim.pack.del({ choice })
        vim.notify('Removed: ' .. choice, vim.log.levels.INFO)
    end)
end

return M
