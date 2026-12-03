local Workspace = game:GetService("Workspace")

local Services = script.Parent:WaitForChild("Services")
local Map = require(Services.Map)
Workspace:SetAttribute("WingsReady", false)
local ok, err = pcall(Map.build)
if not ok then warn("[Wings] map failed: " .. tostring(err)) end

require(Services.Net)
local Data = require(Services.Data)
require(Services.Game)
require(Services.Race)
Data.start()
Workspace:SetAttribute("WingsReady", true)
print(string.format("[Wings] ready: %d map parts, %d feathers, %d worlds", Map.partCount or 0, #Map.feathers, #Map.rings))
