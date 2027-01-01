local colors = require("colors")
local sbar = require("sketchybar")

sbar.add("event", "spaceman_workspaces")
local watcher = sbar.add("item", "spaceman_watcher", {
    drawing = false,
    updates = true,
})

local dots, brackets = {}, {}
local layout = ""
local snapshot = ""

local function appearance(active)
    return {
        icon = { width = active and 35 or 5 },
        background = { color = active and colors.red or colors.white },
    }
end

local function rebuild(groups)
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
            local style = appearance(workspace.visible)
            style.position = "left"
            style.display = display
            style.drawing = drawing
            style.background.drawing = true
            style.background.corner_radius = 15
            style.background.height = 12
            style.background.padding_left = i == 1 and 7 or 2
            style.background.padding_right = i == #workspaces and 7 or 2

            dots[workspace.id] = { item = sbar.add("item", name, style), active = workspace.visible }
            names[#names + 1] = name
            moves[#moves + 1] = "--move " .. name .. " before front_app"
        end

        brackets[#brackets + 1] = sbar.add("bracket", "space.bracket." .. display, names, {
            display = display,
            drawing = drawing,
            background = { color = colors.transparent, border_color = colors.bg2, border_width = 2 },
        })
    end

    -- Keep the workspace group before the front app, even when it appears after startup.
    if #moves > 0 then
        sbar.exec("sketchybar " .. table.concat(moves, " "))
    end
end

local function update()
    local displays, groups, assignments, visible = {}, {}, {}, {}
    for _, display in ipairs(sbar.query("displays")) do
        displays[display.UUID:lower()] = display["arrangement-id"]
    end
    for id, uuid, selected in snapshot:gmatch("([0-9A-Z]+):([%w%-]+):([01])") do
        local display = displays[uuid:lower()]
        if display then
            visible[id] = selected == "1"
            groups[display] = groups[display] or {}
            table.insert(groups[display], { id = id, visible = visible[id] })
            table.insert(assignments, id .. ":" .. display)
        end
    end

    local next_layout = table.concat(assignments, ",")
    if next_layout ~= layout then
        rebuild(groups)
        layout = next_layout
        return
    end

    for id, dot in pairs(dots) do
        if dot.active ~= visible[id] then
            dot.active = visible[id]
            sbar.animate("tanh", 14, function()
                dot.item:set(appearance(dot.active))
            end)
        end
    end
end

watcher:subscribe("spaceman_workspaces", function(env)
    snapshot = env.WORKSPACES or ""
    update()
end)
watcher:subscribe("display_change", update)
watcher:subscribe("theme_change", function()
    for _, dot in pairs(dots) do
        dot.item:set(appearance(dot.active))
    end
    for _, bracket in ipairs(brackets) do
        bracket:set({ background = { border_color = colors.bg2 } })
    end
end)

local function start_listener()
    sbar.exec([[exec /usr/bin/python3 "$CONFIG_DIR/helpers/spaceman_watch.py"]], function(_, status)
        io.stderr:write("Spaceman workspace listener exited (" .. tostring(status) .. "). Restarting.\n")
        sbar.delay(1, start_listener)
    end)
end

sbar.delay(0, start_listener)
