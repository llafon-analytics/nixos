-- Desktop-specific Hyprland settings.

-- Monitors are matched by EDID description, not by connector: the NVIDIA driver
-- renumbers DisplayPort connectors (DP-3 became DP-1), which silently dropped the
-- monitor and workspace rules and let both screens share workspaces.
local main = "desc:Acer Technologies KG271 TF5EE0098522"
local side = "desc:PKB Maestro222Ws D040C0044000"

hl.monitor({
  output = main,
  mode = "1920x1080@144",
  position = "1920x0",
  scale = 1,
  vrr = 3,
})
hl.monitor({
  output = side,
  mode = "1920x1080@60",
  position = "0x0",
  scale = 1,
})

for workspace = 1, 5 do
  hl.workspace_rule({
    workspace = tostring(workspace),
    monitor = main,
    default = workspace == 1,
  })
end

for workspace = 6, 10 do
  hl.workspace_rule({
    workspace = tostring(workspace),
    monitor = side,
  })
end
