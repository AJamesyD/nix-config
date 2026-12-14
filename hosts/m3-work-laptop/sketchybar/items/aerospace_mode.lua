local colors = require("colors")
local settings = require("settings")
local sbar = require("sbar")

-- Mode indicator: shows in the bar when a non-main mode is active
local mode_item = sbar.add("item", "aerospace_mode", {
  position = "left",
  drawing = false,
  updates = "on",
  associated_display = 1,
  ignore_association = true,
  icon = {
    font = settings.font.label_bold,
    color = colors.bg1,
  },
  label = { drawing = false },
  background = {
    color = colors.yellow,
    corner_radius = settings.item_radius,
    height = settings.item_height,
  },
  padding_left = 6,
  padding_right = 6,
  popup = {
    align = "left",
    height = 30,
  },
})

-- Key descriptions for each mode (the "which-key" data)
local mode_keys = {
  service = {
    { key = "r", desc = "flatten (reset layout)" },
    { key = "b", desc = "balance sizes" },
    { key = "f", desc = "toggle float/tile" },
    { key = "x", desc = "close other windows" },
    { key = "h/j/k/l", desc = "join with direction" },
    { key = "H/J/K/L", desc = "swap direction" },
    { key = "esc", desc = "back to main" },
  },
  resize = {
    { key = "h/j/k/l", desc = "resize width/height" },
    { key = "-/=", desc = "resize smart" },
    { key = "b", desc = "balance sizes" },
    { key = "f", desc = "fullscreen" },
    { key = "esc/enter", desc = "back to main" },
  },
}

-- Create popup items for each mode
local popup_items = {}
for mode_name, keys in pairs(mode_keys) do
  popup_items[mode_name] = {}
  for i, entry in ipairs(keys) do
    local item = sbar.add("item", "mode_key_" .. mode_name .. "_" .. i, {
      position = "popup.aerospace_mode",
      drawing = false,
      icon = {
        string = entry.key,
        font = settings.font.label_bold,
        color = colors.yellow,
        width = 90,
        align = "right",
        padding_left = settings.icon_padding,
      },
      label = {
        string = entry.desc,
        font = {
          family = settings.font.label.family,
          style = settings.font.label.style,
          size = 14.0,
        },
        color = colors.fg,
        padding_right = settings.icon_padding,
      },
      background = {
        color = colors.transparent,
        height = settings.popup_item_height,
        corner_radius = settings.item_radius - 3,
      },
    })
    table.insert(popup_items[mode_name], item)
  end
end

-- Mode colors for visual feedback (one color per aerospace mode)
local mode_colors = {
  service = colors.yellow,
  resize = colors.green,
}

local default_border_color = string.format("0xff%06x", colors.border_active % 0x01000000)

-- NOTE: the Homebrew launchd PATH that starts sketchybar lacks the nix-darwin
-- profile, where services.jankyborders installs borders.
local borders = "/run/current-system/sw/bin/borders"

-- Listen for mode change events
sbar.add("event", "aerospace_mode_change")

mode_item:subscribe("aerospace_mode_change", function(env)
  local mode = env.AEROSPACE_MODE or "main"

  if mode == "main" then
    -- Restore defaults: hide indicator, dismiss popup, restore colors
    mode_item:set({
      drawing = false,
      popup = { drawing = false },
    })
    for _, items in pairs(popup_items) do
      for _, item in ipairs(items) do
        item:set({ drawing = false })
      end
    end
    -- Restore bar and border colors
    sbar.bar({ color = colors.bar.bg })
    sbar.exec(borders .. " active_color=" .. default_border_color)
  else
    local label = mode:upper():sub(1, 3)
    local mode_color = mode_colors[mode] or colors.yellow
    -- Strip alpha byte for JankyBorders hex format (0xffRRGGBB)
    local mode_color_hex = string.format("0xff%06x", mode_color % 0x01000000)

    mode_item:set({
      drawing = true,
      icon = { string = label },
      background = { color = mode_color },
      popup = { drawing = true },
    })
    for mode_name, items in pairs(popup_items) do
      local show = (mode_name == mode)
      for _, item in ipairs(items) do
        item:set({ drawing = show })
      end
    end
    -- Tint bar and borders to match mode color
    sbar.bar({ color = colors.with_alpha(mode_color, 0x44) })
    sbar.exec(borders .. " active_color=" .. mode_color_hex)
  end
end)
