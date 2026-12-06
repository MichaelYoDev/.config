local prefix = "ctrl+space"
local home = assert(os.getenv("HOME"))
local home_prefix = home .. "/"
local terminal = "com.superlogical.terminal"
local shell = terminal .. ".shell"
local scripts = home .. "/.config/scripts/term/"

local function bind(key, action, args)
  rex.bind(prefix .. ">" .. key, action, args)
end

-- Pane navigation. Ctrl+R enters repeat mode; Esc or Enter leaves it.
bind(prefix, "pane.send_key", { key = prefix })
bind("ctrl+b", "pane.send_key", { key = prefix })
rex.mode("repeat", { exclusive = true })
bind("ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  local args = { direction = direction }
  bind(key, "pane.focus", args)
  bind(direction, "pane.focus", args)
  rex.bind("repeat/" .. key, "pane.focus", args)
end

bind("shift+5", "pane.split", { direction = "right" })
bind("shift+'", "pane.split", { direction = "down" })
bind("z", "pane.zoom")
bind("[", "pane.copy_mode.enter")
bind("]", "pane.paste")
bind("r", "client.config.reload")
bind("shift+;", "client.palette.toggle")

-- tmux windows are Rex tabs. Rex's back history includes panes and sessions.
bind("c", "client.tab.new")
bind("n", "client.tab.next")
bind("p", "client.tab.previous")
bind(",", "client.tab.rename")
bind("shift+6", "client.navigate.back")
rex.bind("repeat/shift+6", "client.navigate.back")
for index = 1, 9 do
  bind(tostring(index), "client.tab.goto", { index = index })
end
bind("s", "session.switch")
bind("w", "pane.go_to")
bind("shift+4", "session.rename")
bind("shift+9", "session.previous")
bind("shift+0", "session.next")

-- Keep the session shortcuts already in use.
bind("shift+j", "session.next")
bind("shift+k", "session.previous")

local function pane_cwd()
  local process = rex.block.call(terminal, "process", {})
  local foreground = process and process.foreground
  if foreground and foreground.cwd and foreground.cwd ~= "" then
    return foreground.cwd
  end
  local pwd = rex.block.call(terminal, "pwd", {})
  local path = pwd and pwd.pwd
  if path and path:sub(1, 1) == "/" then return path end

  local url_path = path and path:match("^file://[^/]*(/[^?#]*)$")
  if url_path then
    return (url_path:gsub("%%(%x%x)", function(byte)
      return string.char(tonumber(byte, 16))
    end))
  end
  return home
end

local function pick_path(title, icon, find_args, extra_path)
  local result = assert(rex.exec(find_args))
  local paths = extra_path and { extra_path } or {}
  for path in result.stdout:gmatch("([^%z]+)%z") do
    paths[#paths + 1] = path
  end
  if #paths == 0 then
    error(result.stderr ~= "" and result.stderr or "No matching paths found.", 0)
  end
  table.sort(paths)

  local items = {}
  local seen = {}
  for _, path in ipairs(paths) do
    if not seen[path] then
      seen[path] = true
      local label = path
      if path == home then
        label = "~"
      elseif path:sub(1, #home_prefix) == home_prefix then
        label = "~/" .. path:sub(#home_prefix + 1)
      end
      items[#items + 1] = { id = path, title = label, icon = icon }
    end
  end
  local selected, reason, detail = rex.ui.pick{ title = title, items = items }
  if not selected and reason ~= "cancelled" then
    error(detail or reason, 0)
  end
  return selected
end

rex.action{
  name = "project_session",
  title = "Open Project Session…",
  run = function()
    local directory = pick_path("Open project session", "folder", {
      "/usr/bin/find", home .. "/.config", home .. "/personal-site", home .. "/Desktop/code",
      home .. "/Desktop/notes", home .. "/Desktop/website",
      "-maxdepth", "1", "-type", "d", "!", "-name", ".git", "-print0",
    }, home)
    if not directory then return end

    local label = directory == home and "home" or directory:match("[^/]+$")
    local tmux_label = label:gsub("%.", "_")
    local sessions = assert(rex.call("session.list")).sessions or {}
    for _, session in ipairs(sessions) do
      if session.label == label or session.label == tmux_label then
        rex.client.queue("session.select", { session_id = session.session_id })
        return
      end
    end

    local session = assert(rex.call("session.create", {
      label = label,
      initial_windows = {
        { layout = rex.layout.block{ flavor = shell, options = { cwd = directory } } },
      },
    }))
    rex.client.queue("session.select", { session_id = session.session_id })
  end,
}

rex.action{
  name = "open_github",
  title = "Open Repository on GitHub",
  run = function()
    local result = assert(rex.exec({ scripts .. "open-github.sh" }, {
      cwd = pane_cwd(),
      env = { HERDR_ACTIVE_PANE_CWD = false },
    }))
    if not result.ok then error(result.stderr, 0) end
    if result.stdout ~= "" then rex.log("info", result.stdout) end
  end,
}

rex.action{
  name = "close_pane",
  title = "Close Pane with Confirmation…",
  run = function(ctx)
    if not ctx.block_id then return end
    local choice = rex.ui.pick{
      title = "Close this pane?",
      items = { { id = "cancel", title = "Cancel" }, { id = "close", title = "Close pane" } },
    }
    if choice == "close" then
      assert(rex.call("block.close", {
        session_id = ctx.session_id,
        block_id = ctx.block_id,
        undoable = true,
      }))
    end
  end,
}

local function popup(ctx, command, width, height)
  if not ctx.block_id then return end
  local pane = assert(rex.session.describe_block{ block_id = ctx.block_id }).block
  assert(rex.session.new_layer{
    window_id = pane.window_id,
    bounds = { (1 - width) / 2, (1 - height) / 2, width, height },
    focus = true,
    layout = rex.layout.block{
      flavor = shell,
      options = { cwd = pane_cwd(), command = command },
    },
  })
end

rex.action{
  name = "lazygit_popup",
  title = "Open LazyGit Popup",
  run = function(ctx)
    popup(ctx, { "lazygit" }, 0.85, 0.85)
  end,
}

rex.action{
  name = "stocks_popup",
  title = "Show Stock Quotes",
  run = function(ctx)
    popup(ctx, { "/bin/bash", "-c", [[
      curl -s https://terminal-stocks.dev/PBR,AAPL,AMZN,GOOGL,NVDA,SMCI,MSFT,SPCX,FIG,ACHR,RIVN
      read -r -s -n 1 -p "Press any key to close..."
    ]] }, 0.90, 0.75)
  end,
}

bind("f", "project_session")
bind("g", "open_github")
bind("x", "close_pane")
bind("shift+g", "lazygit_popup")
bind("shift+s", "stocks_popup")
