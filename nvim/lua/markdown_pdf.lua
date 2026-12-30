local M = {}

function M.export()
    local input = vim.api.nvim_buf_get_name(0)
    if input == "" or vim.bo.buftype ~= "" then
        vim.notify("Open a Markdown file before exporting", vim.log.levels.WARN)
        return
    end

    if vim.fn.executable("pandoc") ~= 1 then
        vim.notify("Pandoc not installed", vim.log.levels.ERROR)
        return
    end

    vim.cmd.update()
    if vim.fn.filereadable(input) ~= 1 then
        vim.notify("Cannot read " .. input, vim.log.levels.ERROR)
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
    }, { text = true, cwd = vim.fs.dirname(input) }, vim.schedule_wrap(function(result)
        if result.code == 0 then
            vim.notify("PDF saved to " .. output)
        else
            local message = vim.trim(result.stderr or "")
            vim.notify(message ~= "" and message or "Conversion failed", vim.log.levels.ERROR)
        end
    end))
end

return M
