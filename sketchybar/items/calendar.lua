local settings = require("settings")
local colors = require("colors")

-- Padding item required because of bracket
sbar.add("item", { position = "right", width = settings.group_paddings })

local cal = sbar.add("item", {
  icon = {
    color = colors.white,
    padding_left = 8,
    font = {
      style = settings.font.style_map["Black"],
      size = 13.0,
    },
  },
  label = {
    color = colors.white,
    padding_right = 8,
    width = 58,
    align = "right",
    font = {
      style = settings.font.numbers,
    },
  },
  position = "right",
  update_freq = 3,
  padding_left = 1,
  padding_right = 1,
  background = {
    color = colors.bg2,
    border_color = colors.black,
    border_width = 1
  },
  popup = { align = "right" },
})

-- Double border for calendar using a single item bracket
local cal_bracket = sbar.add("bracket", { cal.name }, {
  background = {
    color = colors.transparent,
    height = 26,
    border_color = colors.grey,
  }
})

-- Padding item required because of bracket
sbar.add("item", { position = "right", width = settings.group_paddings })

local agenda_position = "popup." .. cal.name
local header = sbar.add("item", "calendar.agenda.header", {
  position = agenda_position,
  label = { string = "Today's events", color = colors.white, width = 320, padding_left = 10 },
})
local message = sbar.add("item", "calendar.agenda.message", {
  position = agenda_position,
  label = { color = colors.grey, width = 320, padding_left = 10 },
})
local rows = {}
for i = 1, 8 do
  rows[i] = sbar.add("item", "calendar.agenda." .. i, {
    position = agenda_position,
    drawing = false,
    icon = { width = 78, color = colors.grey, padding_left = 10, font = { size = 12 } },
    label = { width = 242, color = colors.white, padding_right = 10, font = { size = 12 } },
  })
end
local footer = sbar.add("item", "calendar.agenda.open", {
  position = agenda_position,
  label = { string = "Open Calendar", color = colors.blue, width = 320, padding_left = 10 },
  click_script = "/usr/bin/open -a Calendar",
})

local agenda_command = [[
  result=$(/usr/bin/mktemp -t sketchybar-agenda) || exit 1
  trap '/bin/rm -f "$result"' EXIT
  /usr/bin/open -g -n -W -a "$CONFIG_DIR/helpers/bin/SketchyBarAgenda.app" \
    --stdout "$result" --args --request-access && /bin/cat "$result"
]]
local loading = false
local function load_agenda()
  if loading then return end
  loading = true
  message:set({ drawing = true, label = { string = "Loading events…" }, click_script = "" })
  footer:set({ label = { string = "Open Calendar" } })
  for _, row in ipairs(rows) do row:set({ drawing = false }) end

  sbar.exec(agenda_command, function(agenda)
    loading = false
    if type(agenda) ~= "table" or agenda.status == "unavailable" then
      message:set({ label = { string = "Calendar events unavailable" } })
      return
    end
    if agenda.status == "permission" then
      message:set({
        label = { string = "Allow Calendar access in Settings" },
        click_script = [[/usr/bin/open 'x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars']],
      })
      return
    end

    if agenda.total == 0 then
      message:set({ label = { string = "No events today" }, click_script = "" })
      return
    end
    message:set({ drawing = false })
    for i, event in ipairs(agenda.events) do
      rows[i]:set({ drawing = true, icon = { string = event.time }, label = { string = event.title } })
    end
    local more = agenda.total - #agenda.events
    if more > 0 then
      footer:set({ label = { string = "Open Calendar (" .. more .. " more)" } })
    end
  end)
end

cal:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("/usr/bin/open -a Calendar")
    return
  end
  local show = cal:query().popup.drawing == "off"
  cal:set({ popup = { drawing = show } })
  if show then load_agenda() end
end)
cal:subscribe("mouse.exited.global", function()
  cal:set({ popup = { drawing = false } })
end)

cal:subscribe({ "forced", "routine", "system_woke" }, function(env)
    cal:set({ icon = os.date("%a %b %d - "), label = os.date("%H:%M") })
end)

cal:subscribe("theme_change", function()
  cal:set({
    icon = { color = colors.white },
    label = { color = colors.white },
    background = {
      color = colors.bg2,
      border_color = colors.black,
    },
  })
  header:set({ label = { color = colors.white } })
  message:set({ label = { color = colors.grey } })
  footer:set({ label = { color = colors.blue } })
  for _, row in ipairs(rows) do
    row:set({ icon = { color = colors.grey }, label = { color = colors.white } })
  end
end)

cal_bracket:subscribe("theme_change", function()
  cal_bracket:set({ background = { border_color = colors.grey } })
end)
