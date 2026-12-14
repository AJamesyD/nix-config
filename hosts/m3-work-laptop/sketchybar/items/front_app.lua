local colors = require("colors")
local settings = require("settings")
local sbar = require("sbar")

-- Cache app name -> bundle ID to avoid repeated lookups
local bundle_cache = {}

local front_app_icon = sbar.add("item", "front_app.icon", {
  position = "left",
  icon = {
    drawing = false,
  },
  label = {
    drawing = false,
  },
  background = {
    color = colors.transparent,
    image = { scale = 1.0 },
    padding_left = 4,
    padding_right = 0,
  },
  padding_left = 4,
  padding_right = 0,
})

local front_app_name = sbar.add("item", "front_app.name", {
  position = "left",
  icon = { drawing = false },
  label = {
    string = "…",
    font = settings.font.label_medium,
    color = colors.fg,
    padding_left = 0,
    padding_right = settings.label_right_padding,
  },
  background = { color = colors.transparent },
  padding_left = 0,
  padding_right = 0,
})

sbar.add("bracket", "front_app.bracket", {
  front_app_icon.name,
  front_app_name.name,
}, {
  background = {
    color = colors.item_bg,
    corner_radius = settings.item_radius,
    height = settings.item_height,
  },
})

local function set_app_icon(bundle_id)
  front_app_icon:set({
    background = {
      image = "app." .. bundle_id,
      drawing = true,
    },
  })
end

front_app_icon:subscribe("front_app_switched", function(env)
  local app_name = env.INFO or ""
  front_app_name:set({
    label = { string = app_name },
  })

  local cached = bundle_cache[app_name]
  if cached then
    set_app_icon(cached)
    return
  end

  -- NOTE: lsappinfo asks the running app list. osascript "id of app" resolves
  -- through LaunchServices by name and fails for apps outside /Applications,
  -- such as Kiro Crew, which left the previous icon in place.
  local quoted = "'" .. app_name:gsub("'", "'\\''") .. "'"
  sbar.exec("lsappinfo info -only bundleid " .. quoted .. " 2>/dev/null", function(result)
    local bundle_id = result and result:match('="([^"]+)"%s*$') or ""
    if bundle_id ~= "" then
      bundle_cache[app_name] = bundle_id
      set_app_icon(bundle_id)
    end
  end)
end)
