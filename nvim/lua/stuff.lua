local M = {}

function M.markdown2pdf(input)
    input = vim.fn.fnamemodify(
        input or vim.api.nvim_buf_get_name(0), ":p"
    )

    if vim.fn.filereadable(input) ~= 1 then
        vim.notify("Invalid input file", vim.log.levels.ERROR)
        return
    end

    if vim.fn.executable("pandoc") ~= 1 then
        vim.notify("Pandoc not installed", vim.log.levels.ERROR)
        return
    end

    local output = vim.fs.joinpath(
        vim.fn.expand("~/Downloads"),
        vim.fn.fnamemodify(input, ":t:r") .. ".pdf"
    )

    vim.system({
        "pandoc",
        input,
        "-o", output,
        "-V", "geometry:margin=1in",
    }, { text = true }, vim.schedule_wrap(function(result)
        if result.code == 0 then
            vim.notify("PDF saved to " .. output)
        else
            vim.notify(
                result.stderr or "Conversion failed",
                vim.log.levels.ERROR
            )
        end
    end))
end

function M.BufferTabline()
    local current = vim.api.nvim_get_current_buf()
    local parts = {}

    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].buflisted then
            local name = vim.fn.fnamemodify(
                vim.api.nvim_buf_get_name(buf), ":t"
            )

            if name == "" then
                name = "[No Name]"
            end

            name = name:gsub("%%", "%%%%")

            if vim.bo[buf].modified then
                name = name .. " ●"
            end

            local hl = buf == current
                and "%#TabLineSel#" or "%#TabLine#"

            parts[#parts + 1] = hl .. " " .. name .. " "
        end
    end

    return table.concat(parts) .. "%#TabLineFill#"
end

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
