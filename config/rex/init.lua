dofile(os.getenv("HOME") .. "/.config/hammerspoon/Spoons/ITermPaneNavigator.spoon/rex.lua")

rex.bind("cmd+.", "pane.send_key", { key = "ctrl+c" })
rex.bind("alt+delete", function(ctx)
  if not ctx.block_id then return false end
  local result, err = rex.block.call("com.superlogical.terminal", "write", {
    block_id = ctx.block_id,
    data = "\27d",
  })
  if not result then error(err, 0) end
  return true
end)

rex.bind("cmd+delete", function(ctx)
  if not ctx.block_id then return false end
  local result, err = rex.block.call("com.superlogical.terminal", "write", {
    block_id = ctx.block_id,
    data = "\11",
  })
  if not result then error(err, 0) end
  return true
end)

rex.bind("cmd+r", function(ctx)
  if not ctx.block_id then return false end
  local result, err = rex.block.call("com.superlogical.terminal", "write", {
    block_id = ctx.block_id,
    data = "\18",
  })
  if not result then error(err, 0) end
  return true
end)

rex.bind("cmd+p", function(ctx)
  if not ctx.block_id then return false end
  local result, err = rex.block.call("com.superlogical.terminal", "write", {
    block_id = ctx.block_id,
    data = "\16",
  })
  if not result then error(err, 0) end
  return true
end)
rex.bind("cmd+z", function(ctx)
  if not ctx.block_id then return false end
  local result, err = rex.block.call("com.superlogical.terminal", "write", {
    block_id = ctx.block_id,
    data = "\31",
  })
  if not result then error(err, 0) end
  return true
end)

rex.bind("cmd+shift+z", function(ctx)
  if not ctx.block_id then return false end
  local result, err = rex.block.call("com.superlogical.terminal", "write", {
    block_id = ctx.block_id,
    data = "\24\31",
  })
  if not result then error(err, 0) end
  return true
end)
require("rexdiff")
rex.bind("ctrl+shift+[", "client.tab.move.backward")
rex.bind("ctrl+shift+]", "client.tab.move.forward")
rex.bind("cmd+d", "pane.split.auto")
rex.unbind("cmd+shift+d")

local function bind_scroll(key, action, args)
  rex.bind(key, function(ctx)
    if not ctx.block_id then return false end
    local process = rex.block.call("com.superlogical.terminal", "process", {
      block_id = ctx.block_id,
    })
    local foreground = process and process.foreground or {}
    if foreground.argv0 == "claude" then return false end
    local result, err = rex.call("client.action", {
      action = action,
      args = args,
      session_id = ctx.session_id,
      block_id = ctx.block_id,
      origin = "key",
    })
    if not result then error(err, 0) end
    return true
  end)
end

bind_scroll("alt+up", "client.scroll.lines", { count = -1 })
bind_scroll("alt+down", "client.scroll.lines", { count = 1 })
bind_scroll("shift+alt+up", "client.scroll.top")
bind_scroll("shift+alt+down", "client.scroll.bottom")

require("fleet_toggle")

dofile(os.getenv("HOME") .. "/Developer/private/src/jira-rex/rex/lua/jira-rex/init.lua").setup({
  projects = {
    {
      project = "INTLM",
      board = 7566,
      jql = "filter = 168632 AND (sprint in openSprints() OR (statusCategory = Done AND resolved >= -7d)) ORDER BY Rank ASC",
    },
    { project = "JUSTDE" },
  },
})
