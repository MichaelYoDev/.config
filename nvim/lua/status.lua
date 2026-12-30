local M = {}

function M.MyStatusLine()
    local mode_map = {
        n = 'Normal',
        i = 'Insert',
        R = 'Replace',
        v = 'Visual',
        V = 'V-Line',
        [''] = 'V-Block',
        c = 'Command',
        s = 'Select',
        S = 'S-Line',
        [''] = 'S-Block',
        t = 'Terminal',
    }
    local mode = vim.fn.mode()
    local mode_name = mode_map[mode] or mode:upper()

    local filepath = vim.fn.expand('%:~:.')
    if filepath == '' then filepath = '[No Name]' end
    filepath = filepath:gsub('%%', '%%%%')

    local ft = vim.bo.filetype
    if ft == '' then ft = 'none' end

    local enc = vim.bo.fenc ~= '' and vim.bo.fenc or vim.o.enc
    local fmt = vim.bo.fileformat == 'dos' and 'CRLF' or 'LF'

    local function size()
        local b = vim.fn.getfsize(vim.fn.expand('%:p'))
        if b <= 0 then return '0B' end
        local s = { 'B', 'K', 'M', 'G' }
        local i = 1
        while b >= 1024 and i < 4 do
            b = b / 1024; i = i + 1
        end
        return ('%.1f%s'):format(b, s[i])
    end

    local l, c, tot = vim.fn.line('.'), vim.fn.virtcol('.'), vim.fn.line('$')
    local pct       = tot > 0 and math.floor(l * 100 / tot) or 0

    local left      = (' %s | %s '):format(mode_name, filepath)
    local right     = table.concat({ ft, enc .. '[' .. fmt .. ']', size(), pct .. '%% ' .. tot, l .. ':' .. c }, ' │ ')

    return left .. '%=' .. right .. ' '
end

return M
