local colors = require("colors")
local icons = require("icons")
local settings = require("settings")

local popup_width = 268
local volume_percent = sbar.add("item", "widgets.volume1", {
    position = "right",
    icon = { drawing = false },
    label = { string = "—", color = colors.white, padding_left = -1, font = { style = settings.font.numbers } },
})
local volume_icon = sbar.add("item", "widgets.volume2", {
    position = "right",
    padding_right = -1,
    icon = { drawing = false },
    label = { string = icons.volume._0, width = 25, align = "left", color = colors.white, font = { size = 14 } },
})
local bracket = sbar.add("bracket", "widgets.volume.bracket", { volume_icon.name, volume_percent.name }, {
    background = { color = colors.bg1 },
    popup = { align = "center" },
})
sbar.add("item", "widgets.volume.padding", { position = "right", width = settings.group_paddings })

local popup = "popup." .. bracket.name
local slider = sbar.add("slider", popup_width, {
    position = popup,
    slider = {
        highlight_color = colors.blue,
        background = { height = 6, corner_radius = 3, color = colors.bg2 },
        knob = { string = "􀀁", drawing = true, color = colors.white },
    },
    click_script = 'osascript -e "set volume output volume $PERCENTAGE"',
})
local mute_button = sbar.add("item", "volume.mute", {
    position = popup,
    label = { width = popup_width, padding_left = 8, color = colors.white },
})
local output_header = sbar.add("item", "volume.output", {
    position = popup,
    label = { string = "Output device", width = popup_width, padding_left = 8, color = colors.grey },
})

local level, muted
local popup_open, device_request = false, 0
local refreshing = false
local device_rows = {}

local function draw()
    local icon = icons.volume._0
    if muted ~= true and level then
        if level > 60 then icon = icons.volume._100
        elseif level > 30 then icon = icons.volume._66
        elseif level > 10 then icon = icons.volume._33
        elseif level > 0 then icon = icons.volume._10 end
    end
    volume_icon:set({ label = { string = icon, color = muted and colors.grey or colors.white } })
    volume_percent:set({ label = { string = level and string.format("%02d%%", level) or "—", color = colors.white } })
    slider:set({ drawing = level ~= nil, slider = { percentage = level or 0 } })
    mute_button:set({
        drawing = muted ~= nil or level == nil,
        label = { string = muted == nil and "Volume controlled by output" or muted and "Unmute" or "Mute" },
    })
end

local function refresh_volume()
    if refreshing then return end
    refreshing = true
    sbar.exec([[/usr/bin/osascript -e 'get volume settings']], function(result)
        refreshing = false
        level = tonumber(result:match("output volume:(%d+)"))
        local mute_state = result:match("output muted:(%a+)")
        muted = nil
        if mute_state == "true" or mute_state == "false" then muted = mute_state == "true" end
        draw()
    end)
end

local function clear_devices()
    if #device_rows > 0 then sbar.remove("/volume\\.device\\..*/") end
    device_rows = {}
end

local function refresh_devices()
    device_request = device_request + 1
    local request = device_request
    sbar.exec([[
        active=$(SwitchAudioSource -t output -c -f json) || exit 1
        SwitchAudioSource -t output -a -f json | jq -sc --argjson active "$active" '{active: $active.id, devices: .}'
    ]], function(result)
        if not popup_open or request ~= device_request then return end
        clear_devices()
        if type(result) ~= "table" or #result.devices == 0 then
            output_header:set({ label = { string = "Output devices unavailable" } })
            return
        end
        output_header:set({ label = { string = "Output device" } })
        for _, device in ipairs(result.devices) do
            local id = tostring(device.id)
            if id:match("^%d+$") then
                local active = device.id == result.active
                local row = sbar.add("item", "volume.device." .. id, {
                    position = popup,
                    icon = { string = active and "✓" or "", width = 25, padding_left = 8, color = colors.green },
                    label = { string = device.name, width = popup_width - 25, color = active and colors.white or colors.grey },
                    click_script = active and "" or "SwitchAudioSource -t output -i " .. id .. " && sketchybar --trigger volume_output_changed",
                })
                device_rows[#device_rows + 1] = { item = row, active = active }
            end
        end
    end)
end

local function close_popup()
    if not popup_open then return end
    popup_open = false
    device_request = device_request + 1
    bracket:set({ popup = { drawing = false } })
    clear_devices()
end

local function toggle_popup(env)
    if env.BUTTON == "right" then
        sbar.exec([[/usr/bin/open 'x-apple.systempreferences:com.apple.Sound-Settings.extension']])
    elseif popup_open then
        close_popup()
    else
        popup_open = true
        bracket:set({ popup = { drawing = true } })
        refresh_volume()
        refresh_devices()
    end
end

local function scroll(env)
    if not level then return end
    local info = type(env.INFO) == "table" and env.INFO or {}
    local delta = tonumber(info.delta or env.SCROLL_DELTA)
    if not delta then return end
    local multiplier = (info.modifier or env.MODIFIER) == "ctrl" and 1 or 10
    local new_level = math.min(100, math.max(0, math.floor(level + delta * multiplier + 0.5)))
    sbar.exec(string.format([[/usr/bin/osascript -e 'set volume output volume %d']], new_level))
end

for _, item in ipairs({ volume_icon, volume_percent }) do
    item:subscribe("mouse.clicked", toggle_popup)
    item:subscribe("mouse.exited.global", close_popup)
    item:subscribe("mouse.scrolled", scroll)
end
mute_button:subscribe("mouse.clicked", function()
    if muted ~= nil then
        sbar.exec("SwitchAudioSource -t output -m toggle", refresh_volume)
    end
end)

sbar.add("event", "volume_output_changed")
volume_percent:subscribe("volume_output_changed", function()
    refresh_volume()
    if popup_open then refresh_devices() end
end)
volume_percent:subscribe("volume_change", function(env)
    if tonumber(env.INFO) then level = tonumber(env.INFO) end
    draw()
    refresh_volume()
end)
volume_percent:subscribe("system_woke", refresh_volume)
volume_percent:subscribe("theme_change", function()
    draw()
    bracket:set({ background = { color = colors.bg1 } })
    slider:set({ slider = { highlight_color = colors.blue, background = { color = colors.bg2 }, knob = { color = colors.white } } })
    mute_button:set({ label = { color = colors.white } })
    output_header:set({ label = { color = colors.grey } })
    for _, row in ipairs(device_rows) do
        row.item:set({ icon = { color = colors.green }, label = { color = row.active and colors.white or colors.grey } })
    end
end)
refresh_volume()
