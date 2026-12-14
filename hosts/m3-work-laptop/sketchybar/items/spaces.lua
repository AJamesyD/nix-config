local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local sbar = require("sbar")

local space = sbar.add("item", "aerospace", {
  position = "left",
  icon = {
    string = icons.aerospace.default,
    font = settings.font.icon_bold,
    color = colors.fg,
    y_offset = 1,
    padding_left = 6,
    padding_right = 6,
  },
  label = { drawing = false },
  background = {
    color = colors.blue,
    corner_radius = settings.item_radius,
    height = settings.item_height,
  },
  padding_left = 6,
  padding_right = 6,
})

-- NOTE: sketchybar's PATH has no nix profile, so call aerospace by absolute path.
-- Lua cannot interpolate the nix store path, and this symlink survives upgrades.
local aerospace = "/run/current-system/sw/bin/aerospace"

local function trim(s)
  return (s or ""):match("^%s*(.-)%s*$")
end

local function update_workspace(name)
  name = trim(name)
  if name == "" then
    return
  end
  space:set({ icon = { string = icons.aerospace[name] or icons.aerospace.default } })
end

sbar.add("event", "aerospace_workspace_change")

space:subscribe("aerospace_workspace_change", function(env)
  update_workspace(env.AEROSPACE_FOCUSED_WORKSPACE)
end)

-- AeroSpace may still be starting when sketchybar loads: retry every 2 s, 5 times.
local function query_workspace(attempt)
  sbar.exec(aerospace .. " list-workspaces --focused 2>/dev/null", function(result)
    if trim(result) ~= "" then
      update_workspace(result)
    elseif attempt < 5 then
      sbar.exec("sleep 2", function()
        query_workspace(attempt + 1)
      end)
    end
  end)
end

query_workspace(0)
