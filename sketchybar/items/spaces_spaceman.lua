local colors = require("colors")
local sbar = require("sketchybar")

local workspace_event = "spaceman_workspace_change"
sbar.add("event", workspace_event, "anomaly.spaceman.workspace-changed")
local watcher = sbar.add("item", "spaceman_watcher", {
    drawing = false,
    updates = true,
})

local dots, brackets = {}, {}
local layout = ""
local revision = 0
local front_app_pending = true

local function appearance(active)
    return {
        icon = { width = active and 35 or 5 },
        background = { color = active and colors.red or colors.white },
    }
end

local function rebuild(groups, counts)
    if next(dots) then
        sbar.remove("/space\\..*/")
    end
    dots, brackets = {}, {}
    local drawing = sbar.query("menu.1").geometry.drawing == "off"
    local moves = {}

    for display, workspaces in pairs(groups) do
        local names = {}
        for i, workspace in ipairs(workspaces) do
            local name = "space." .. workspace.id
            if counts[workspace.id] > 1 then
                name = name .. "." .. display
            end
            local style = appearance(workspace.visible)
            style.position = "left"
            style.display = display
            style.drawing = drawing
            style.click_script = "/Applications/Spaceman.app/Contents/MacOS/spaceman ctl switch-target " .. workspace.id
            style.background.drawing = true
            style.background.corner_radius = 15
            style.background.height = 12
            style.background.padding_left = i == 1 and 7 or 2
            style.background.padding_right = i == #workspaces and 7 or 2

            dots[workspace.key] = { item = sbar.add("item", name, style), active = workspace.visible }
            names[#names + 1] = name
            moves[#moves + 1] = "--move " .. name .. " before front_app"
        end

        brackets[#brackets + 1] = sbar.add("bracket", "space.bracket." .. display, names, {
            display = display,
            drawing = drawing,
            background = { color = colors.transparent, border_color = colors.bg2, border_width = 2 },
        })
    end

    -- Reveal the app name in the same batch that positions the dots on startup.
    if front_app_pending then
        moves[#moves + 1] = "--set front_app label.drawing=on"
        front_app_pending = false
    end
    if #moves > 0 then
        sbar.exec("sketchybar " .. table.concat(moves, " "))
    end
end

local function update(workspaces)
    local displays, groups, assignments, visible, counts = {}, {}, {}, {}, {}
    for _, display in ipairs(sbar.query("displays")) do
        displays[display.UUID:lower()] = display["arrangement-id"]
    end
    for _, workspace in ipairs(workspaces) do
        local display = type(workspace.display) == "string" and displays[workspace.display:lower()]
        local id = workspace.id
        if display and type(id) == "string" and id:match("^[0-9A-Z]+$") then
            local key = display .. ":" .. id
            visible[key] = workspace.visible == true
            counts[id] = (counts[id] or 0) + 1
            groups[display] = groups[display] or {}
            table.insert(groups[display], { id = id, key = key, visible = visible[key] })
            table.insert(assignments, key)
        end
    end

    local next_layout = table.concat(assignments, ",")
    if next_layout ~= layout then
        rebuild(groups, counts)
        layout = next_layout
        return
    end

    for key, dot in pairs(dots) do
        local active = visible[key]
        if dot.active ~= active then
            dot.active = active
            sbar.animate("tanh", 13, function()
                dot.item:set(appearance(dot.active))
            end)
        end
    end
end

local function refresh()
    revision = revision + 1
    local request = revision
    -- The notification covers visible workspaces. State also lists the hidden dots.
    local function read_state(attempts_left)
        if request ~= revision then return end
        sbar.exec([[/Applications/Spaceman.app/Contents/MacOS/spaceman ctl state 2>/dev/null]], function(state)
            if request ~= revision then return end
            if type(state) == "table" and type(state.workspaces) == "table" then
                update(state.workspaces)
            elseif attempts_left > 1 then
                -- Spaceman can reject control requests while a switch is in progress.
                sbar.delay(0.12, function() read_state(attempts_left - 1) end)
                return
            end
            -- The app name can stand alone when Spaceman has no layout to show.
            if front_app_pending then
                front_app_pending = false
                sbar.set("front_app", { label = { drawing = true } })
            end
        end)
    end
    read_state(5)
end

watcher:subscribe({ workspace_event, "display_change", "system_woke" }, refresh)
watcher:subscribe("theme_change", function()
    for _, dot in pairs(dots) do
        dot.item:set(appearance(dot.active))
    end
    for _, bracket in ipairs(brackets) do
        bracket:set({ background = { border_color = colors.bg2 } })
    end
end)

sbar.delay(0, refresh)
