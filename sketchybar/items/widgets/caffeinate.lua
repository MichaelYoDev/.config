local colors = require("colors")
local icons = require("icons")

local item = sbar.add("item", "widgets.caffeinate", {
    position = "right",
    update_freq = 30,
    icon = { string = icons.coffee, color = colors.grey },
    label = { drawing = false },
})

local job = "local.sketchybar.caffeinate"
local running = "/bin/launchctl list " .. job .. " >/dev/null 2>&1"
local busy, awake = false, false

local function draw()
    item:set({
        icon = { color = awake and colors.yellow or colors.grey },
    })
end

local function sync(command)
    if busy then return end
    busy = true
    sbar.exec(command .. running .. " && printf awake", function(result)
        busy = false
        awake = result == "awake"
        draw()
    end)
end

item:subscribe({ "routine", "system_woke" }, function() sync("") end)
item:subscribe("theme_change", draw)
item:subscribe("mouse.clicked", function()
    local command = "if " .. running .. "; then /bin/launchctl remove " .. job
        .. "; else /bin/launchctl submit -l " .. job .. " -- /usr/bin/caffeinate -di; fi; "
    sync(command)
end)
sync("")
