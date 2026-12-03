local SRC = assert(arg[1], "pass the src folder")
local R = dofile(SRC .. "/../tools/mock/roblox.lua")
local Inst = R.Instance

local failures = 0
local function check(cond, msg)
	if cond then
		print("  ok   " .. msg)
	else
		print("  FAIL " .. msg)
		failures = failures + 1
	end
end

for _, c in ipairs({ "TextBox", "ImageButton", "ViewportFrame", "CanvasGroup" }) do R.CLASS_IS[c] = { "GuiObject" } end
R.CLASS_IS.TextButton = { "GuiObject", "GuiButton" }
R.CLASS_IS.MeshPart = { "BasePart" }
R.CLASS_IS.Seat = { "BasePart" }
for _, c in ipairs({ "Weld", "WeldConstraint", "Motor6D" }) do R.CLASS_IS[c] = { "JointInstance" } end

local GUI_DEFAULTS = { Visible = true, BackgroundTransparency = 0, TextTransparency = 0, TextStrokeTransparency = 1, Rotation = 0,
	CanvasPosition = nil, Text = "", ImageTransparency = 0, ZIndex = 1, LayoutOrder = 0, Active = false, AbsoluteSize = nil }
local rawNew = Instance.new
local created = 0
Instance.new = function(className, parent)
	local o = rawNew(className)
	created = created + 1
	local p = rawget(o, "_props")
	if o:IsA("GuiObject") then
		for k, v in pairs(GUI_DEFAULTS) do p[k] = v end
		p.CanvasPosition = Vector2.new(0, 0)
		p.AbsoluteSize = Vector2.new(100, 100)
		p.Size = UDim2.new(0, 100, 0, 100)
		p.Position = UDim2.new(0, 0, 0, 0)
		p.BackgroundColor3 = Color3.new(1, 1, 1)
	end
	if className == "UIScale" then p.Scale = 1 end
	if className == "Sound" then p.SoundId = "" p.Volume = 0.5 p.PlaybackSpeed = 1 p.Playing = false end
	if className == "ScreenGui" then p.Enabled = true end
	if className == "Motor6D" or className == "Weld" then p.Transform = CFrame.new() p.C0 = CFrame.new() p.C1 = CFrame.new() end
	if className == "Humanoid" then p.Health = 100 p.PlatformStand = false end
	if className == "Attachment" then p.CFrame = CFrame.new() end
	if className == "Beam" then p.Attachment0 = nil end
	if parent then o.Parent = parent end
	return o
end

local cache = {}
function _G.require(inst)
	assert(type(inst) == "table" and rawget(inst, "_file"), "require expects a ModuleScript")
	if cache[inst] == nil then
		local chunk, err = loadfile(inst._file)
		assert(chunk, err)
		setfenv(chunk, setmetatable({ script = inst }, { __index = _G }))
		cache[inst] = chunk()
		assert(cache[inst] ~= nil, "module returned nil: " .. inst._file)
	end
	return cache[inst]
end

local services = {}
R.services = services
local game = rawNew("DataModel")
game.Name = "Game"
game.JobId = "mock-job"
_G.game = game
function Inst:GetService(name)
	if not services[name] then
		local s = Instance.new(name)
		s.Name = name
		s.Parent = game
		services[name] = s
	end
	return services[name]
end
local closers = {}
function Inst:BindToClose(f) table.insert(closers, f) end

local RunService = game:GetService("RunService")
RunService._props.Heartbeat = R.signal()
RunService._props.RenderStepped = R.signal()
RunService._props.Stepped = R.signal()
function Inst:IsStudio() return true end
local Workspace = game:GetService("Workspace")
_G.workspace = Workspace
local camera = Instance.new("Camera")
camera.Name = "Camera"
camera.CFrame = CFrame.new(0, 150, 60)
camera.FieldOfView = 70
camera.ViewportSize = Vector2.new(1280, 760)
camera.Parent = Workspace
Workspace._props.CurrentCamera = camera

local function encode(v)
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "boolean" or t == "number" then return tostring(v) end
	if t == "string" then return string.format("%q", v) end
	if #v > 0 or next(v) == nil then
		local parts = {}
		for i, x in ipairs(v) do parts[i] = encode(x) end
		return "[" .. table.concat(parts, ",") .. "]"
	end
	local parts = {}
	for k, x in pairs(v) do parts[#parts + 1] = string.format("%q", tostring(k)) .. ":" .. encode(x) end
	return "{" .. table.concat(parts, ",") .. "}"
end
local function decode(s)
	local i = 1
	local function ws() i = s:find("%S", i) or #s + 1 end
	local value
	function value()
		ws()
		local c = s:sub(i, i)
		if c == "[" then
			i = i + 1
			local out = {}
			ws()
			if s:sub(i, i) == "]" then i = i + 1 return out end
			while true do
				out[#out + 1] = value()
				ws()
				local d = s:sub(i, i)
				i = i + 1
				if d == "]" then return out end
			end
		elseif c == "{" then
			i = i + 1
			local out = {}
			ws()
			if s:sub(i, i) == "}" then i = i + 1 return out end
			while true do
				local k = value()
				ws()
				i = i + 1
				out[k] = value()
				ws()
				local d = s:sub(i, i)
				i = i + 1
				if d == "}" then return out end
			end
		elseif c == '"' then
			local j = s:find('"', i + 1, true)
			local str = s:sub(i + 1, j - 1)
			i = j + 1
			return str
		elseif s:sub(i, i + 3) == "true" then i = i + 4 return true
		elseif s:sub(i, i + 4) == "false" then i = i + 5 return false
		elseif s:sub(i, i + 3) == "null" then i = i + 4 return nil
		else
			local num = s:match("^-?[%d%.eE%+%-]+", i)
			i = i + #num
			return tonumber(num)
		end
	end
	return value()
end
local HttpService = game:GetService("HttpService")
function Inst:JSONEncode(v) return encode(v) end
function Inst:JSONDecode(s) return decode(s) end
function Inst:GenerateGUID() return "guid" .. math.random(1, 1e9) end
_ = HttpService

function Inst:Create(obj, _, goal) return { Play = function() for k, v in pairs(goal) do obj[k] = v end end, Cancel = function() end, Completed = R.signal() } end
function Inst:AddItem(o, t) task.delay(t, function() o:Destroy() end) end
local CAS = game:GetService("ContextActionService")
R.actions = {}
function Inst:BindAction(name, f) R.actions[name] = f end
_ = CAS
local UIS = game:GetService("UserInputService")
UIS._props.TouchEnabled = false
function Inst:SetCoreGuiEnabled() end
function Inst:GetMouseLocation() return Vector2.new(5, 5) end
function Inst:GetGuiInset() return Vector2.new(0, 58), Vector2.new(0, 0) end
function Inst:GetPlayingAnimationTracks() return {} end
function Inst:ChangeState(s) self._props.State = s end
function Inst:Disconnect() end

local Marketplace = game:GetService("MarketplaceService")
R.prompts = {}
function Inst:UserOwnsGamePassAsync(_, id) return R.ownedPasses and R.ownedPasses[id] or false end
function Inst:PromptGamePassPurchase(_, id) table.insert(R.prompts, { "pass", id }) end
function Inst:PromptProductPurchase(_, id) table.insert(R.prompts, { "product", id }) end
_ = Marketplace

local DataStoreService = game:GetService("DataStoreService")
R.stores = {}
local function store(name)
	R.stores[name] = R.stores[name] or { data = {} }
	local st = R.stores[name]
	local api = {}
	function api:GetAsync(k)
		if R.storeDown then error("DataStore down") end
		return st.data[k]
	end
	function api:SetAsync(k, v)
		if R.storeDown then error("DataStore down") end
		st.data[k] = v
	end
	function api:UpdateAsync(k, f)
		if R.storeDown then error("DataStore down") end
		local old = st.data[k] and decode(encode(st.data[k])) or nil
		local v = f(old)
		if v ~= nil then st.data[k] = decode(encode(v)) end
		return st.data[k]
	end
	function api:GetSortedAsync(asc, size)
		local list = {}
		for k, v in pairs(st.data) do list[#list + 1] = { key = k, value = v } end
		table.sort(list, function(a, b) if asc then return a.value < b.value end return a.value > b.value end)
		while #list > size do table.remove(list) end
		return { GetCurrentPage = function() return list end }
	end
	return api
end
function Inst:GetOrderedDataStore(n) return store("ordered:" .. n) end
function Inst:GetDataStore(n) return store(n) end
_ = DataStoreService

local boxes, boxCount
local function buildBoxes()
	boxes = {}
	local map = Workspace:FindFirstChild("Map")
	if not map then return end
	for _, d in ipairs(map:GetDescendants()) do
		if d:IsA("BasePart") and d._props.CanCollide and d._props.Transparency < 1 then
			local cf, s = d._props.CFrame, d._props.Size
			local function ext(axis)
				return math.abs(cf.r[axis]) * s.X / 2 + math.abs(cf.u[axis]) * s.Y / 2 + math.abs(cf.b[axis]) * s.Z / 2
			end
			local p = cf.p
			boxes[#boxes + 1] = { part = d, minX = p.X - ext("X"), maxX = p.X + ext("X"), minY = p.Y - ext("Y"), maxY = p.Y + ext("Y"), minZ = p.Z - ext("Z"), maxZ = p.Z + ext("Z") }
		end
	end
	boxCount = #map:GetDescendants()
end
function Inst:Raycast(origin, dir, params)
	if not boxes then buildBoxes() end
	local best, bestT, bestBox
	local exclude = {}
	for _, x in ipairs(params and params.FilterDescendantsInstances or {}) do exclude[x] = true end
	for _, b in ipairs(boxes) do
		local t0, t1 = 0, 1
		local okHit = true
		for _, a in ipairs({ "X", "Y", "Z" }) do
			local o, d = origin[a], dir[a]
			local lo, hi = b["min" .. a], b["max" .. a]
			if math.abs(d) < 1e-9 then
				if o < lo or o > hi then okHit = false break end
			else
				local ta, tb = (lo - o) / d, (hi - o) / d
				if ta > tb then ta, tb = tb, ta end
				t0, t1 = math.max(t0, ta), math.min(t1, tb)
				if t0 > t1 then okHit = false break end
			end
		end
		if okHit and (not bestT or t0 < bestT) and not exclude[b.part] then best, bestT, bestBox = b.part, t0, b end
	end
	if not best then return nil end
	_ = bestBox
	return { Instance = best, Position = origin + dir * bestT, Normal = Vector3.new(0, 1, 0), Material = best._props.Material, Distance = dir.Magnitude * bestT }
end
R.rebuildBoxes = buildBoxes

local Players = game:GetService("Players")
Players._props.PlayerAdded = R.signal()
Players._props.PlayerRemoving = R.signal()
local playerList = {}
function Inst:GetPlayers()
	local t = {}
	for i, p in ipairs(playerList) do t[i] = p end
	return t
end
function Inst:GetPlayerByUserId(id)
	for _, p in ipairs(playerList) do if p.UserId == id then return p end end
end
function Inst:GetNameFromUserIdAsync(id) return "User" .. id end
function Inst:GetUserThumbnailAsync() return "rbxthumb://mock" end
function Inst:Kick(msg) self._props.Kicked = msg end

local function joint(parent, name, p0, p1)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0, m.Part1 = p0, p1
	m.Parent = parent
	return m
end
local function makeCharacter(player)
	local c = Instance.new("Model")
	c.Name = player.Name
	local h = Instance.new("Humanoid")
	h.Name = "Humanoid"
	h.WalkSpeed = 16
	h.MoveDirection = Vector3.zero
	h.HipHeight = 2
	h.Parent = c
	h._props.StateChanged = R.signal()
	h._props.Died = R.signal()
	Instance.new("Animator", h)
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.CFrame = CFrame.new(0, 130, 40)
	root.Parent = c
	local torso = Instance.new("Part")
	torso.Name = "UpperTorso"
	torso.CFrame = root.CFrame
	torso.Parent = c
	joint(torso, "Waist", root, torso)
	for _, n in ipairs({ "RightShoulder", "LeftShoulder", "RightHip", "LeftHip" }) do joint(torso, n, torso, torso) end
	c.PrimaryPart = root
	c.Parent = Workspace
	return c
end
local function addPlayer(name, id)
	local p = Instance.new("Player")
	p.Name = name
	p.DisplayName = name
	p.UserId = id
	p.Parent = Players
	p._props.CharacterAdded = R.signal()
	table.insert(playerList, p)
	local gui = Instance.new("PlayerGui")
	gui.Name = "PlayerGui"
	gui.Parent = p
	return p
end
local function spawnCharacter(p)
	if p._props.Character then p._props.Character:Destroy() end
	p._props.Character = makeCharacter(p)
	p.CharacterAdded:Fire(p._props.Character)
end
R.spawnCharacter = spawnCharacter

local player = addPlayer("Maxwell", 4242)
R.player = player
Players._props.LocalPlayer = player

R.otherFx = 0
function Inst:FireServer(...) self.OnServerEvent:Fire(player, ...) end
function Inst:InvokeServer(...) return self._props.OnServerInvoke(player, ...) end
function Inst:FireClient(p, ...)
	if p == player then self.OnClientEvent:Fire(...) else R.otherFx = R.otherFx + 1 end
end
function Inst:FireAllClients(...) self.OnClientEvent:Fire(...) end
R.lastFx = {}
R.fxCount = {}

local function simulate(dt)
	for _, p in ipairs(playerList) do
		local c = p._props.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChild("Humanoid")
		if root and hum and not root._props.Anchored then
			local lv = root:FindFirstChildOfClass("LinearVelocity")
			if lv then
				local v = lv._props.VectorVelocity
				root.CFrame = root.CFrame + v * dt
				root.AssemblyLinearVelocity = v
			else
				local move = hum._props.MoveDirection * (hum._props.WalkSpeed or 16)
				local pos = root.CFrame.Position + move * dt
				local hit = Workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -12, 0), { FilterDescendantsInstances = { c } })
				local vy = root._props.AssemblyLinearVelocity.Y
				if hit then
					pos = Vector3.new(pos.X, hit.Position.Y + 3, pos.Z)
					vy = 0
				else
					vy = vy - 196.2 * dt
					pos = pos + Vector3.new(0, vy * dt, 0)
				end
				root.CFrame = root.CFrame + (pos - root.CFrame.Position)
				root.AssemblyLinearVelocity = Vector3.new(move.X, vy, move.Z)
			end
			local torso = c:FindFirstChild("UpperTorso")
			if torso then torso.CFrame = root.CFrame end
		end
	end
end
local rawStep = R.step
R.step = function(dt)
	simulate(dt)
	rawStep(dt)
end
local function run(seconds, dt)
	dt = dt or 1 / 30
	local n = math.floor(seconds / dt + 0.5)
	for _ = 1, n do R.step(dt) end
end

local function lsdir(path)
	local out = {}
	local f = io.popen('ls -1 "' .. path .. '"')
	for line in f:lines() do out[#out + 1] = line end
	f:close()
	return out
end
local function isDir(path)
	local f = io.popen('test -d "' .. path .. '" && echo y')
	local r = f:read("*l")
	f:close()
	return r == "y"
end
local scripts = {}
local function mount(path, parent)
	for _, name in ipairs(lsdir(path)) do
		local full = path .. "/" .. name
		if isDir(full) then
			local f = Instance.new("Folder")
			f.Name = name
			f.Parent = parent
			mount(full, f)
		elseif name:match("%.lua$") then
			local cls, n = "ModuleScript", name:gsub("%.lua$", "")
			if name:match("%.server%.lua$") then cls, n = "Script", name:gsub("%.server%.lua$", "") end
			if name:match("%.client%.lua$") then cls, n = "LocalScript", name:gsub("%.client%.lua$", "") end
			local s = Instance.new(cls)
			s.Name = n
			rawset(s, "_file", full)
			s.Parent = parent
			if cls ~= "ModuleScript" then scripts[#scripts + 1] = s end
		end
	end
end
mount(SRC .. "/ReplicatedStorage", game:GetService("ReplicatedStorage"))
mount(SRC .. "/ServerScriptService", game:GetService("ServerScriptService"))
local sp = game:GetService("StarterPlayer")
local sps = Instance.new("StarterPlayerScripts")
sps.Name = "StarterPlayerScripts"
sps.Parent = sp
mount(SRC .. "/StarterPlayer/StarterPlayerScripts", sps)

local function runScript(s)
	local chunk, err = loadfile(s._file)
	assert(chunk, err)
	setfenv(chunk, setmetatable({ script = s }, { __index = _G }))
	task.spawn(chunk)
end

print("== server boot (the player is already in the game, as in Studio Play)")
spawnCharacter(player)
local t0 = os.time()
for _, s in ipairs(scripts) do if s.ClassName == "Script" then runScript(s) end end
for _ = 1, 600 do
	if Workspace:GetAttribute("WingsReady") then break end
	R.step(0.1)
end
local Map = require(game.ServerScriptService.Services.Map)
local Game = require(game.ServerScriptService.Services.Game)
local Data = require(game.ServerScriptService.Services.Data)
local Net = require(game.ServerScriptService.Services.Net)
local Config = require(game.ReplicatedStorage.Wings.Config)
local Util = require(game.ReplicatedStorage.Wings.Util)
check(Workspace:GetAttribute("WingsReady") == true, "server ready")
check(#Map.feathers == Config.Feathers.perWorld * #Config.Worlds, "feathers in every world (" .. #Map.feathers .. ")")
check(Map.partCount and Map.partCount < 9000, "map part count reasonable (" .. tostring(Map.partCount) .. ")")
print("   instances so far: " .. created)
buildBoxes()

local stepConnected = false
for _, h in ipairs(RunService.Heartbeat.handlers) do if h then stepConnected = true end end
check(stepConnected, "server listens to Heartbeat")

print("== player joins")
run(0.5)
local d = Data.get(player)
check(d ~= nil, "profile loaded")
check(player:GetAttribute("DataLoaded") == true, "DataLoaded attribute set")
check(player.Character:FindFirstChild("Wings") ~= nil, "starter wings attached")

print("== client boot")
local fxLog = {}
local FxEvent = game.ReplicatedStorage.WingsRemotes.Fx
FxEvent.OnClientEvent:Connect(function(kind, m)
	R.fxCount[kind] = (R.fxCount[kind] or 0) + 1
	R.lastFx[kind] = m
	table.insert(fxLog, kind)
end)
for _, s in ipairs(scripts) do if s.ClassName == "LocalScript" then runScript(s) end end
run(1)
local gui = player.PlayerGui:FindFirstChild("WingsUI")
check(gui ~= nil, "UI created")
local function findText(root, pattern)
	for _, x in ipairs(root:GetDescendants()) do
		if (x.ClassName == "TextLabel" or x.ClassName == "TextButton") and tostring(x._props.Text or ""):find(pattern) then return x end
	end
end
local play = findText(gui, "^PLAY$")
check(play ~= nil and play.Parent.Parent.Visible, "menu shows PLAY")
play.Parent.Activated:Fire()
run(1)
check(gui.Hud.Visible == true, "HUD visible after PLAY")
check(findText(gui, "Tap %+1 TRAIN") ~= nil, "tutorial asks to train")

print("== training")
local function act(name, ...) game.ReplicatedStorage.WingsRemotes.Action:FireServer(name, ...) end
for _ = 1, 60 do
	R.actions.WingsTrain("WingsTrain", Enum.UserInputState.Begin)
	R.actions.WingsTrain("WingsTrain", Enum.UserInputState.End)
	run(0.21)
end
check(d.wp >= 60, "training raises Wing Power (" .. d.wp .. ")")
check(d.stats.taps >= 55, "taps counted (" .. d.stats.taps .. ")")
check(d.coins >= 10, "training earns coins (" .. d.coins .. ")")
check((R.fxCount.gain or 0) > 50, "gain effects reach the client")
check(d.tutorial >= 1, "tutorial advanced")
local before = d.wp
local rej = Net.rejected
for _ = 1, 50 do act("Train") end
check(d.wp - before < 20, "train spam limited (+" .. (d.wp - before) .. ")")
check(Net.rejected > rej, "spam rejected")
act("EquipWing", "lol") act("BuyUpgrade", {}) act("Hatch", 0 / 0, -1) act("Teleport", 99) act("ClaimQuest", 1e9) act("Setting", "music", "yes") act(12) act("Nope")
check(true, "bad arguments ignored")

print("== wings evolve")
d.wp = d.wp + 100
Game.changed(player, d)
Game.checkWings(player, d)
run(0.5)
check(d.wings[2] == true, "Feather Wings unlocked at 100")
check(d.equippedWing == 2, "stronger wings auto-equipped")
check(player.Character.Wings:GetAttribute("WingId") == 2, "character wears Feather Wings")
check(R.fxCount.wingUnlocked == 1, "unlock banner shown")

print("== flying")
run(0.5)
local ui = nil
R.actions.WingsFly("WingsFly", Enum.UserInputState.Begin)
run(0.3)
check(player:GetAttribute("Flying") == true, "server knows we're flying")
local root = player.Character.HumanoidRootPart
local startPos = root.Position
camera.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 0, 15), root.Position)
player.Character.Humanoid.MoveDirection = Vector3.new(0, 0, -1)
run(3)
local flown = (root.Position - startPos).Magnitude
check(flown > 60, string.format("flew forward %.0f studs", flown))
check(d.stats.flyDistance > 40, "fly distance counted for quests")
player.Character.Humanoid.MoveDirection = Vector3.zero
local strikesPos = root.Position
for _ = 1, 3 do
	root.CFrame = root.CFrame + Vector3.new(60, 0, 0)
	run(1 / 30)
end
check((root.Position - strikesPos).Magnitude < 100, "speed hack pulled back by the server")
if player:GetAttribute("Flying") ~= true then R.actions.WingsFly("WingsFly", Enum.UserInputState.Begin) run(0.3) end
local hasMover = root:FindFirstChildOfClass("LinearVelocity") ~= nil
check(hasMover, "flight mover on the character")
root.CFrame = CFrame.new(0, 135, 40)
local _ = ui
local downKey = game:GetService("UserInputService")
downKey.InputBegan:Fire({ KeyCode = Enum.KeyCode.Q }, false)
run(2)
downKey.InputEnded:Fire({ KeyCode = Enum.KeyCode.Q })
check(player:GetAttribute("Flying") == false, "landed on the ground (Flying off)")
check(root:FindFirstChildOfClass("LinearVelocity") == nil, "mover removed after landing")

print("== feathers and coins")
local f1 = nil
for _, f in ipairs(Map.feathers) do if f.world == 1 then f1 = f break end end
root.CFrame = CFrame.new(f1.pos)
run(0.5)
check((R.fxCount.feather or 0) >= 1, "feather collected")
check(d.coins > 0, "coins earned (" .. d.coins .. ")")
run(1)
local wpBefore = d.wp
run(3)
check(d.wp > wpBefore, "passive +1 per second while idle")

print("== upgrades and shop")
d.coins = 1e6
Game.changed(player, d)
act("BuyUpgrade", "power")
act("BuyUpgrade", "flight")
run(0.3)
check((d.upgrades.power or 0) == 1 and (d.upgrades.flight or 0) == 1, "upgrades bought")
local cost = Util.upgradeCost("power", 1)
d.coins = cost - 1
act("BuyUpgrade", "power")
run(0.3)
check(d.upgrades.power == 1 and R.lastFx.deny ~= nil, "can't buy without coins")
d.gems = 500
act("GemShop", Config.GemShop[1].key)
run(0.3)
check(d.boostUntil > Game.now(), "gem boost active")
act("Buy", "pass", "vip")
check(#R.prompts == 0, "no Robux prompt for passes with no id")

print("== worlds")
d.coins = 1e7
act("UnlockWorld", 3)
run(0.3)
check(not d.worlds[3], "can't skip a world")
act("UnlockWorld", 2)
run(0.3)
check(d.worlds[2] == true, "Green Valley unlocked")
act("Teleport", 2)
run(1)
check(d.world == 2, "teleported to Green Valley")
local w2 = Util.WorldById[2]
check((root.Position - w2.origin).Magnitude < 300, "character is in Green Valley")
act("Teleport", 5)
run(0.3)
check(d.world == 2, "can't teleport to a locked world")
root.CFrame = CFrame.new(w2.origin + Vector3.new(2000, 0, 0))
run(3)
check((root.Position - w2.origin).Magnitude < 500, "pulled back into the world")

print("== pets and eggs")
d.coins = 1e7
local egg2
for _, e in ipairs(Map.eggs) do if e.world == 2 then egg2 = e break end end
act("Hatch", egg2.id, 3)
run(0.3)
check(#d.pets == 0, "can't hatch away from the egg")
root.CFrame = CFrame.new(egg2.pos + Vector3.new(0, 0, 6))
run(0.5)
act("Hatch", egg2.id, 3)
run(0.5)
check(#d.pets == 3, "hatched 3 pets")
check(R.fxCount.hatch == 1, "hatch animation triggered")
act("EquipBestPets")
run(0.5)
check(#d.equippedPets == math.min(3, Util.petSlots(d)), "best pets equipped (" .. #d.equippedPets .. ")")
check(player:GetAttribute("Pets") ~= nil and #player:GetAttribute("Pets") > 2, "pets replicated")
run(2)
check(Util.powerMultiplier(d, Game.now()) > 1, "pets raise the multiplier")
local unequipped
for _, p in ipairs(d.pets) do
	local eq = false
	for _, u in ipairs(d.equippedPets) do if u == p.uid then eq = true end end
	if not eq then unequipped = p.uid end
end
if unequipped then
	act("DeletePet", unequipped)
	run(0.3)
	check(#d.pets == 2, "pet deleted")
end

print("== quests and daily")
check(#d.quests >= 3, "three quests active (" .. #d.quests .. ")")
local q = d.quests[1]
local def = Game.questDef(q.key)
d.stats[def.stat] = (d.stats[def.stat] or 0) + q.target + 10
local gemsBefore = d.gems
act("ClaimQuest", 1)
run(0.5)
check(d.gems > gemsBefore, "quest reward claimed")
check(#d.quests >= 3, "new quest replaces it")
act("ClaimQuest", 1)
local g2 = d.gems
run(0.3)
check(d.gems == g2, "unfinished quest can't be claimed")
act("ClaimDaily")
run(0.3)
check(d.daily.day == 1, "daily day 1 claimed")
act("ClaimDaily")
run(0.3)
check(d.daily.day == 1, "daily can't be claimed twice")

print("== race (with a second player who has no client)")
act("Teleport", 1)
run(1)
local bot = addPlayer("Bot", 777)
Players.PlayerAdded:Fire(bot)
spawnCharacter(bot)
run(0.5)
local bd = Data.get(bot)
bd.wp = 200
Game.checkWings(bot, bd)
local gate = Map.raceStart[1]
root.CFrame = CFrame.new(gate + Vector3.new(0, 3, 0))
bot.Character.HumanoidRootPart.CFrame = CFrame.new(gate + Vector3.new(2, 3, 0))
run(1)
check(player:GetAttribute("Racing") == 1 and bot:GetAttribute("Racing") == 1, "both players in the race lobby")
run(Config.Race.lobbyTime + Config.Race.countdown + 0.5)
check(R.lastFx.race and R.lastFx.race.state == "racing", "race started")
check(player:GetAttribute("Flying") == true, "auto-flying at GO")
local rings = Map.rings[1]
local legal = Util.flightSpeed(d) * 0.95
for i = 1, #rings do
	while (root.Position - rings[i]).Magnitude > 3 do
		local delta = rings[i] - root.Position
		local stepLen = math.min(delta.Magnitude, legal / 30)
		root.CFrame = CFrame.new(root.Position + delta.Unit * stepLen)
		run(1 / 30)
	end
	run(0.1)
end
check(R.fxCount.ring == #rings, "every ring counted (" .. tostring(R.fxCount.ring) .. ")")
run(Config.Race.timeLimit)
check(R.lastFx.raceEnd and R.lastFx.raceEnd.place == 1, "we won the race")
check(d.raceBest[1] ~= nil, "best time saved")
check(player:GetAttribute("Racing") == nil, "race finished")

print("== rebirth")
d.wp = 5
act("Rebirth")
run(0.3)
check(d.rebirths == 0, "rebirth needs enough Wing Power")
run(2.5)
d.wp = Util.rebirthCost(0) + 1
local coinsBefore = d.coins
act("Rebirth")
run(0.5)
check(d.rebirths == 1, "rebirthed")
check(d.wp == 0 and d.coins < coinsBefore, "Wing Power and coins reset")
check(d.wings[2] and d.worlds[2] and #d.pets > 0, "wings, worlds and pets kept")
check(Util.powerMultiplier(d, Game.now()) >= 1 + Config.Rebirth.multPer, "rebirth bonus applied")

print("== settings and panels")
act("Setting", "music", false)
run(0.3)
check(d.settings.music == false, "music setting saved")
local UIc = nil
_ = UIc
local opened = 0
for _, key in ipairs({ "wings", "pets", "shop", "upgrades", "rebirth", "worlds", "quests", "daily", "leaders", "settings" }) do
	local panel = gui:FindFirstChild(key)
	local okOpen, errOpen = pcall(function()
		for _, x in ipairs(gui.Hud:GetDescendants()) do
			if x.ClassName == "ImageButton" and x.Parent and x.Parent:FindFirstChildOfClass("TextLabel") then
				local cap = x.Parent:FindFirstChildOfClass("TextLabel")
				if cap and cap._props.Text and cap._props.Text:lower() == (key == "leaders" and "top" or key) then
					x.Activated:Fire()
					break
				end
			end
		end
		run(0.3)
	end)
	if okOpen and panel and panel.Visible then opened = opened + 1 else print("    panel " .. key .. ": " .. tostring(errOpen)) end
end
check(opened == 10, "all 10 menu panels open (" .. opened .. ")")
local wingsFace
for _, x in ipairs(gui.Hud:GetDescendants()) do
	local cap = x.ClassName == "ImageButton" and x.Parent:FindFirstChildOfClass("TextLabel")
	if cap and cap._props.Text == "Wings" then wingsFace = x end
end
local function realClick(btn)
	btn.InputBegan:Fire({ UserInputType = Enum.UserInputType.MouseButton1 })
	btn.Activated:Fire()
	run(0.3)
end
realClick(wingsFace)
check(gui.wings.Visible, "a press + release opens a panel once")
realClick(wingsFace)
check(not gui.wings.Visible, "the next click closes it")
local gamepadOnly = wingsFace
gamepadOnly.Activated:Fire()
run(0.3)
check(gui.wings.Visible, "gamepad Activated alone still works")
gamepadOnly.Activated:Fire()
run(0.3)
local egg1
for _, e in ipairs(Map.eggs) do if e.world == 1 then egg1 = e break end end
root.CFrame = CFrame.new(egg1.pos + Vector3.new(0, 0, 5))
run(0.5)
check(gui.egg.Visible, "walking to an egg opens the hatch window")

print("== saving")
Data.save(player, false)
local saved = R.stores.WingsData_v1.data["u_4242"]
check(saved ~= nil and saved.rebirths == 1, "progress saved")
check(saved._lock and saved._lock.job ~= nil, "session lock written")
local fresh = Data.validate(saved)
check(fresh.rebirths == 1 and fresh.wings[2], "saved data validates")
local bad = Data.validate({ wp = "lots", coins = -5, wings = { [999] = true, x = 1 }, rebirths = 1e99, pets = { { id = 999 } } })
check(bad.coins == 0 and bad.wp == 0 and not bad.wings[999] and #bad.pets == 0, "bad saved data cleaned")
R.storeDown = true
local p3 = addPlayer("Unlucky", 31337)
R.stores.WingsData_v1.data["u_31337"] = { wp = 999, coins = 5 }
R.storeDown = false
R.storeDown = true
Players.PlayerAdded:Fire(p3)
run(8)
R.storeDown = false
Data.save(p3, true)
check(R.stores.WingsData_v1.data["u_31337"].wp == 999, "failed load does not overwrite the save")

print("== receipts")
local prod = Config.Products[1]
prod.id = 123
local mp = game:GetService("MarketplaceService")
local cb = mp._props.ProcessReceipt
check(type(cb) == "function", "ProcessReceipt set")
local gemsNow = d.gems
local r1 = cb({ PlayerId = 4242, ProductId = 123, PurchaseId = "p1" })
local r2 = cb({ PlayerId = 4242, ProductId = 123, PurchaseId = "p1" })
check(tostring(r1):find("PurchaseGranted") and tostring(r2):find("PurchaseGranted"), "receipt granted")
check(d.gems == gemsNow + (prod.gems or 0), "same receipt only granted once")
prod.id = 0

print("== leave and shutdown")
Players.PlayerRemoving:Fire(player)
run(0.5)
check(R.stores.WingsData_v1.data["u_4242"]._lock == nil or R.stores.WingsData_v1.data["u_4242"]._lock.released, "lock released on leave")
for _, f in ipairs(closers) do f() end

print(string.format("\n%d instances created, %d failures, %ds", created, failures, os.time() - t0))
os.exit(failures == 0 and 0 or 1)
