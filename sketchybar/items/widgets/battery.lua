local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

local battery = sbar.add("item", "widgets.battery", {
    position = "right",
    icon = { font = { style = settings.font.style_map.Regular, size = 19 } },
    label = { font = { style = settings.font.numbers }, color = colors.white },
    update_freq = 60,
    popup = { align = "center" },
})

local rows = {}
for _, name in ipairs({ "Power source", "Status", "Battery health", "Cycles" }) do
    rows[name] = sbar.add("item", {
        position = "popup." .. battery.name,
        icon = { string = name, color = colors.grey, width = 105, padding_left = 8 },
        label = { color = colors.white, width = 163, align = "right", padding_right = 8 },
    })
end

local bracket = sbar.add("bracket", "widgets.battery.bracket", { battery.name }, {
    background = { color = colors.bg1 },
})
sbar.add("item", "widgets.battery.padding", { position = "right", width = settings.group_paddings })

local level, charging, plugged_in = nil, false, false
local function draw()
    local symbol, color = icons.battery._0, colors.grey
    if charging or (plugged_in and level == 100) then
        symbol, color = icons.battery.charging, colors.green
    elseif level then
        color = level <= 10 and colors.red or level <= 20 and colors.yellow or colors.white
        if level > 80 then
            symbol = icons.battery._100
        elseif level > 60 then
            symbol = icons.battery._75
        elseif level > 40 then
            symbol = icons.battery._50
        elseif level > 20 then
            symbol = icons.battery._25
        end
    end
    battery:set({ icon = { string = symbol, color = color }, label = { string = level and level .. "%" or "—" } })
end

local function refresh_charge()
    sbar.exec("/usr/bin/pmset -g batt", function(info)
        local source = info:match("Now drawing from '([^']+)'")
        local percent, state = info:match("(%d+)%%;%s*([^;]+);")
        local hours, minutes = info:match("(%d+):(%d+) remaining")
        level = tonumber(percent)
        charging = state == "charging" or state == "finishing charge"
        plugged_in = source == "AC Power"

        local status = "No battery detected"
        if level then
            if charging then
                status = "Charging"
            elseif state == "charged" or (plugged_in and level == 100) then
                status = "Fully charged"
            elseif plugged_in then
                status = "Plugged in, not charging"
            else
                status = "On battery"
            end
            if hours and (charging or state == "discharging") and (tonumber(hours) + tonumber(minutes) > 0) then
                local time = tonumber(hours) > 0 and string.format("%dh %02dm", hours, minutes) or string.format("%dm", minutes)
                status = time .. (charging and " to full" or " remaining")
            end
        end

        rows["Power source"]:set({ label = { string = plugged_in and "Power Adapter" or source or "—" } })
        rows.Status:set({ label = { string = status } })
        draw()
    end)
end

local function refresh_health()
    sbar.exec([[/usr/sbin/system_profiler SPPowerDataType -json | jq -c '[.SPPowerDataType[] | .sppower_battery_health_info // empty][0] // {}']], function(info)
        if type(info) ~= "table" then info = {} end
        local capacity = info.sppower_battery_health_maximum_capacity
        local condition = info.sppower_battery_health
        local health = capacity and condition and (capacity .. " · " .. condition) or capacity or condition or "—"
        rows["Battery health"]:set({ label = { string = health } })
        rows.Cycles:set({ label = { string = tostring(info.sppower_battery_cycle_count or "—") } })
    end)
end

battery:subscribe({ "routine", "power_source_change", "system_woke" }, refresh_charge)
battery:subscribe("mouse.clicked", function()
    local show = battery:query().popup.drawing == "off"
    battery:set({ popup = { drawing = show } })
    if show then
        refresh_charge()
        refresh_health()
    end
end)
battery:subscribe("mouse.exited.global", function()
    battery:set({ popup = { drawing = false } })
end)
battery:subscribe("theme_change", function()
    battery:set({ label = { color = colors.white } })
    bracket:set({ background = { color = colors.bg1 } })
    for _, row in pairs(rows) do
        row:set({ icon = { color = colors.grey }, label = { color = colors.white } })
    end
    draw()
end)
refresh_charge()
