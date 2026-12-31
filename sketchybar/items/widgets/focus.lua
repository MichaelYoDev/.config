local colors = require("colors")
local icons = require("icons")

local item = sbar.add("item", "widgets.focus", {
    position = "right",
    update_freq = 15,
    icon = { string = icons.focus, color = colors.grey },
    label = { drawing = false },
    popup = { align = "center" },
})
local popup = "popup." .. item.name
local header = sbar.add("item", "focus.picker.header", {
    position = popup,
    label = { string = "Focus modes", color = colors.grey, width = 240, padding_left = 8 },
})

local focus_settings = [[/usr/bin/open 'x-apple.systempreferences:com.apple.Focus-Settings.extension']]
local accessibility_settings = [[/usr/bin/open 'x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility']]
local focus_state = [[jq -nc \
    --slurpfile assertions "$HOME/Library/DoNotDisturb/DB/Assertions.json" \
    --slurpfile modes "$HOME/Library/DoNotDisturb/DB/ModeConfigurations.json" '
    $assertions[0].data[0] as $state
    | [$state.storeInvalidationRecords[]?.invalidationAssertion.assertionUUID] as $invalidated
    | ([$state.storeAssertionRecords[]? | select(.assertionUUID as $id | $invalidated | index($id) | not)]
       | max_by(.assertionStartDateTimestamp).assertionDetails.assertionDetailsModeIdentifier) as $active
    | ($modes[0].data[0].modeConfigurations // {}) as $config
    | {active: ($active // ""), name: ($config[$active // ""].mode.name // ""),
       modes: ([$config | to_entries[] | select(.value.mode.visibility == 0) | {id: .key, name: .value.mode.name}] | sort_by(.name))}
' 2>/dev/null]]

local rows, modes = {}, {}
local mode_key
local active, active_name = "", ""
local selecting = false
local function draw()
    item:set({
        icon = { color = active ~= "" and colors.magenta or colors.grey },
        label = { string = active_name, drawing = active_name ~= "", color = colors.white },
    })
    header:set({ label = { color = colors.grey } })
    for _, row in ipairs(rows) do
        row.item:set({
            icon = { string = row.id == active and "✓" or "", color = colors.magenta },
            label = { color = row.id == active and colors.white or colors.grey },
        })
    end
end

local refresh
local function quote(value)
    return "'" .. value:gsub("'", "'\\''") .. "'"
end

local focus_command = [[
    result=$(/usr/bin/mktemp -t sketchybar-focus) || exit 1
    trap '/bin/rm -f "$result"' EXIT
    /usr/bin/open -g -n -W -a "$CONFIG_DIR/helpers/bin/SketchyBarFocus.app" --stdout "$result" --args
]]

local function select_mode(option)
    if selecting then return end
    selecting = true
    item:set({ popup = { drawing = false } })
    local arguments = { quote(option.id == "" and "--off" or option.name) }
    if option.id == "" then
        for _, mode in ipairs(modes) do arguments[#arguments + 1] = quote(mode.name) end
    end
    local command = focus_command:gsub("%s+$", "") .. " " .. table.concat(arguments, " ") .. [[ && /bin/cat "$result"]]
    sbar.exec(command, function(result)
        selecting = false
        local message = result:match("[^\r\n]+")
        if message ~= "OK" then
            header:set({
                label = { string = message or "Could not change Focus" },
                click_script = message == "Allow Accessibility in Settings" and accessibility_settings or "",
            })
            item:set({ popup = { drawing = true } })
        end
        refresh()
    end)
end

local function create_rows()
    if #rows > 0 then sbar.remove("/focus\\.picker\\.mode\\..*/") end
    rows = {}
    local options = { { id = "", name = "Off" } }
    for _, mode in ipairs(modes) do options[#options + 1] = mode end
    for i, option in ipairs(options) do
        local row = sbar.add("item", "focus.picker.mode." .. i, {
            position = popup,
            icon = { width = 25, padding_left = 8 },
            label = { string = option.name, width = 215 },
        })
        row:subscribe("mouse.clicked", function() select_mode(option) end)
        rows[#rows + 1] = { item = row, id = option.id }
    end
end

refresh = function()
    sbar.exec(focus_state, function(state)
        if type(state) ~= "table" then return end
        active, active_name, modes = state.active, state.name, state.modes
        local keys = {}
        for _, mode in ipairs(modes) do keys[#keys + 1] = mode.id .. "=" .. mode.name end
        local next_key = table.concat(keys, "\n")
        if mode_key ~= next_key then
            mode_key = next_key
            create_rows()
        end
        draw()
    end)
end

sbar.add("event", "focus_enabled", "_NSDoNotDisturbEnabledNotification")
sbar.add("event", "focus_disabled", "_NSDoNotDisturbDisabledNotification")
item:subscribe({ "routine", "system_woke", "focus_enabled", "focus_disabled" }, refresh)
item:subscribe("theme_change", draw)
item:subscribe("mouse.clicked", function(env)
    if env.BUTTON == "right" then
        sbar.exec(focus_settings)
        return
    end
    local show = item:query().popup.drawing == "off"
    if show then
        header:set({ label = { string = #rows > 0 and "Focus modes" or "Focus modes unavailable" }, click_script = "" })
        refresh()
    end
    item:set({ popup = { drawing = show } })
end)
item:subscribe("mouse.exited.global", function()
    item:set({ popup = { drawing = false } })
end)
refresh()
