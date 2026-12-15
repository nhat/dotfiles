local FLAG = os.getenv("HOME") .. "/.config/rex/golden_ratio.disabled"

rex.action{
  name = "golden_ratio_toggle",
  title = "Golden Ratio: Toggle",
  description = "Pause or resume resizing the focused pane to the golden ratio",
  category = "Golden Ratio",
  keywords = "golden ratio resize focus pane split enable disable",
  run = function()
    local file = io.open(FLAG, "r")
    if file then
      file:close()
      local ok, err = os.remove(FLAG)
      if not ok then error(err, 0) end
      return "Golden ratio enabled"
    end
    file = assert(io.open(FLAG, "w"))
    file:close()
    return "Golden ratio disabled"
  end,
}
