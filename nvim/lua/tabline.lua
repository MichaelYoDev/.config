local M = {}

function M.BufferTabline()
    local current = vim.api.nvim_get_current_buf()
    local parts = {}

    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local options = vim.bo[buf]
        if options.buflisted and (buf == current or options.filetype ~= "directory") then
            local name = vim.fn.fnamemodify(
                vim.api.nvim_buf_get_name(buf), ":t"
            )

            if name == "" then
                name = "[No Name]"
            end

            name = name:gsub("%%", "%%%%")

            if options.modified then
                name = name .. "*"
            end

            local hl = buf == current
                and "%#TabLineSel#" or "%#TabLine#"

            parts[#parts + 1] = hl .. " " .. name .. " "
        end
    end

    return table.concat(parts) .. "%#TabLineFill#"
end

return M
