local colors = require("colors")
local sbar = require("sketchybar")

-- get number of spaces for padding
local handle = io.popen("yabai -m query --spaces | jq length")
local result = handle:read("*a")
handle:close()
local total_spaces = tonumber(result)

-- first and last space on each display, so end padding is even per display
local first_on_display, last_on_display = {}, {}
local dhandle = io.popen("yabai -m query --displays | jq -r '.[].spaces | \"\\(.[0]) \\(.[-1])\"'")
for line in dhandle:read("*a"):gmatch("[^\n]+") do
	local first, last = line:match("(%d+)%s+(%d+)")
	if first then
		first_on_display[tonumber(first)] = true
		last_on_display[tonumber(last)] = true
	end
end
dhandle:close()

-- add spaces as dots with padding based on space number
for i = 1, total_spaces do
	local space = sbar.add("space", "space." .. i, {
		position = "left",
		space = i,
		icon = { width = 5 },
		background = {
			corner_radius = 15,
			height = 12,
			padding_left = first_on_display[i] and 7 or 2,
			padding_right = last_on_display[i] and 7 or 2,
		},
	})

    -- on space change, animate the workspace change with longer indicator
	space:subscribe("space_change", function (env)
		local selected = env.SELECTED == "true"
		sbar:animate("tanh", 15, function()
			space:set({
				icon = { width = selected and 35 or 5 },
				background = {
                    color = selected and colors.red or colors.white,
                },
			})
		end)
	end)
end

-- add bracket around the spaces
local spaces_bracket = sbar.add("bracket", { "/space\\.\\d*/" }, {
	background = {
		color = colors.transparent,
        border_color = colors.bg2,
        border_width = 2,
	},
})

spaces_bracket:subscribe("theme_change", function()
	spaces_bracket:set({
		background = { border_color = colors.bg2 },
	})
end)
