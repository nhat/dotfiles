local FLAG = os.getenv("HOME") .. "/.config/rex/golden_ratio.disabled"

local function flag_present()
  local ok, err = os.rename(FLAG, FLAG)
  return ok ~= nil or not tostring(err):match(": no such file or directory$")
end

rex.action{
  name = "golden_ratio_toggle",
  title = "Golden Ratio: Toggle",
  description = "Pause or resume resizing the focused pane to the golden ratio",
  category = "Golden Ratio",
  keywords = "golden ratio resize focus pane split enable disable",
  run = function()
    if flag_present() then
      local ok, err = os.remove(FLAG)
      if not ok then error(err, 0) end
      return "Golden ratio enabled"
    end
    local file = assert(io.open(FLAG, "w"))
    file:close()
    return "Golden ratio disabled"
  end,
}

local function find_path(node, block_id, path)
  if node.block_id then
    return node.block_id == block_id and path or nil
  end
  local split = node.split
  if not split then return nil end
  for _, side in ipairs({ "before", "after" }) do
    path[#path + 1] = split.direction
    local found = find_path(split[side], block_id, path)
    if found then return found end
    path[#path] = nil
  end
  return nil
end

local function focused_leaf(view)
  for _, window in ipairs(view.windows or {}) do
    if window.window_id == view.active_window_id then
      for _, layer in ipairs(window.layers or {}) do
        if layer.kind == "tiled" and layer.layout then
          return layer.layout, window.focused_block_id
        end
      end
    end
  end
end

local function find_rect(node, block_id)
  if node.block_id then
    return node.block_id == block_id and node.rect or nil
  end
  local split = node.split
  if not split then return nil end
  return find_rect(split.before, block_id) or find_rect(split.after, block_id)
end

rex.action{
  name = "golden_ratio_split",
  title = "Golden Ratio: Split Pane",
  description = "Split the focused pane right or down, as auto split would with the splits even",
  category = "Golden Ratio",
  keywords = "golden ratio split auto pane",
  run = function(ctx)
    local direction = "auto"
    local view = rex.session.view{ session_id = ctx.session_id }
    local layout, block_id = nil, nil
    if view then layout, block_id = focused_leaf(view) end
    local size = block_id and rex.block.call("com.superlogical.terminal", "size", { block_id = block_id })
    local rect = layout and find_rect(layout, block_id)
    if size and rect and rect[3] > 0 and rect[4] > 0 then
      local width = size.columns * size.cell_width_px / rect[3]
      local height = size.rows * size.cell_height_px / rect[4]
      if flag_present() then
        width, height = width * rect[3], height * rect[4]
      else
        for _, split_direction in ipairs(find_path(layout, block_id, {}) or {}) do
          if split_direction == "horizontal" then
            width = width / 2
          else
            height = height / 2
          end
        end
      end
      direction = width >= height and "right" or "down"
    end
    rex.client.queue("pane.split", { direction = direction })
    return direction
  end,
}

rex.bind("cmd+d", "golden_ratio_split")
