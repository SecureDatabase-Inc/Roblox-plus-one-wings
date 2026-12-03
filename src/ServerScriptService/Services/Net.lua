local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Net = {}
local handlers = {}
local limits = {}
local buckets = {}

local folder = Instance.new("Folder")
folder.Name = "WingsRemotes"
local action = Instance.new("RemoteEvent")
action.Name = "Action"
action.Parent = folder
local state = Instance.new("RemoteEvent")
state.Name = "State"
state.Parent = folder
local fx = Instance.new("RemoteEvent")
fx.Name = "Fx"
fx.Parent = folder
local query = Instance.new("RemoteFunction")
query.Name = "Query"
query.Parent = folder
folder.Parent = ReplicatedStorage

function Net.on(name, perSecond, burst, fn)
	handlers[name] = fn
	limits[name] = { rate = perSecond, burst = burst or perSecond }
end

local function allow(player, name)
	local lim = limits[name]
	local now = os.clock()
	buckets[player] = buckets[player] or {}
	local b = buckets[player][name]
	if not b then
		b = { tokens = lim.burst, last = now }
		buckets[player][name] = b
	end
	b.tokens = math.min(lim.burst, b.tokens + (now - b.last) * lim.rate)
	b.last = now
	if b.tokens < 1 then return false end
	b.tokens = b.tokens - 1
	return true
end
Net.allow = allow

Net.rejected = 0
action.OnServerEvent:Connect(function(player, name, ...)
	if type(name) ~= "string" or not handlers[name] then
		Net.rejected = Net.rejected + 1
		return
	end
	if not allow(player, name) then
		Net.rejected = Net.rejected + 1
		return
	end
	local ok, err = pcall(handlers[name], player, ...)
	if not ok then warn("[Wings] action " .. name .. " failed: " .. tostring(err)) end
end)

local queries = {}
function Net.answer(name, fn) queries[name] = fn end
query.OnServerInvoke = function(player, name, ...)
	if type(name) ~= "string" or not queries[name] then return nil end
	if not allow(player, "__query") then return nil end
	return queries[name](player, ...)
end
limits.__query = { rate = 2, burst = 6 }

function Net.state(player, snapshot) state:FireClient(player, snapshot) end
function Net.fx(player, kind, data) fx:FireClient(player, kind, data) end
function Net.fxAll(kind, data) fx:FireAllClients(kind, data) end

function Net.int(v, lo, hi)
	if type(v) ~= "number" or v ~= v or v % 1 ~= 0 then return nil end
	if lo and v < lo or hi and v > hi then return nil end
	return v
end
function Net.str(v, maxLen)
	if type(v) ~= "string" or #v > (maxLen or 64) then return nil end
	return v
end

Players.PlayerRemoving:Connect(function(p) buckets[p] = nil end)
return Net
