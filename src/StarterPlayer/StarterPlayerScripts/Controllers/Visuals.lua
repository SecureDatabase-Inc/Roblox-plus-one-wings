local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local W = ReplicatedStorage:WaitForChild("Wings")
local Config = require(W.Config)
local Util = require(W.Util)
local PetBuilder = require(W.PetBuilder)
local SoundIds = require(W.SoundIds)

local V = { settings = { music = true, sfx = true, lowFx = false }, trainPulse = 0 }
local local_ = Players.LocalPlayer

local sounds = {}
local soundFolder = Instance.new("Folder")
soundFolder.Name = "WingsSounds"
soundFolder.Parent = SoundService
for name, id in pairs(SoundIds) do
	if id ~= "" then
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = id
		s.Volume = (name == "ui_hover") and 0.25 or 0.55
		s.Looped = name == "wind_loop"
		s.Parent = soundFolder
		sounds[name] = s
	end
end
function V.play(name, pitch)
	local s = sounds[name]
	if not s or not V.settings.sfx then return end
	if name == "power_gain" or name == "coin" or name == "feather" then
		local c = s:Clone()
		c.PlaybackSpeed = pitch or 1
		c.Parent = soundFolder
		c:Play()
		Debris:AddItem(c, 2)
	else
		s.PlaybackSpeed = pitch or 1
		s:Play()
	end
end

local music = Instance.new("Sound")
music.Name = "Music"
music.Looped = true
music.Volume = 0.3
music.Parent = soundFolder
function V.music(key)
	local id = Config.Music[key]
	if not id or music.SoundId == id then return end
	TweenService:Create(music, TweenInfo.new(0.6), { Volume = 0 }):Play()
	task.delay(0.6, function()
		music.SoundId = id
		music:Play()
		TweenService:Create(music, TweenInfo.new(1.2), { Volume = V.settings.music and 0.3 or 0 }):Play()
	end)
end
function V.applySettings(s)
	V.settings = s
	music.Volume = s.music and 0.3 or 0
	if sounds.wind_loop and not s.sfx then sounds.wind_loop:Stop() end
end

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Parent = Lighting
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
bloom.Intensity = 0.6
bloom.Size = 30
bloom.Threshold = 0.95
bloom.Parent = Lighting
function V.world(id)
	local w = Util.WorldById[id]
	local dark = w.key == "shadow" or w.key == "galaxy"
	Lighting.ClockTime = dark and 0.3 or (w.key == "volcano" and 17.6 or 13.5)
	Lighting.Brightness = dark and 1.5 or 2.5
	Lighting.Ambient = Color3.fromHex(w.sky):Lerp(Color3.new(0, 0, 0), dark and 0.4 or 0.55)
	Lighting.OutdoorAmbient = Color3.fromHex(w.sky):Lerp(Color3.new(1, 1, 1), 0.2)
	atmosphere.Color = Color3.fromHex(w.fog)
	atmosphere.Decay = Color3.fromHex(w.sky)
	atmosphere.Density = dark and 0.45 or 0.32
	atmosphere.Haze = dark and 2 or 1.2
	atmosphere.Glare = dark and 0 or 0.3
	V.music(w.music)
	V.currentWorld = id
end

local fxFolder = Instance.new("Folder")
fxFolder.Name = "WingsFx"
fxFolder.Parent = Workspace
local function burst(pos, color, count, speed, size, texture)
	if V.settings.lowFx then count = math.ceil(count / 3) end
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.new(0.2, 0.2, 0.2)
	a.CFrame = CFrame.new(pos)
	a.Parent = fxFolder
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.LightEmission = 1
	e.Rate = 0
	e.Parent = a
	e:Emit(count)
	Debris:AddItem(a, 1.5)
end
V.burst = burst

local function root(char) return char and char:FindFirstChild("HumanoidRootPart") end

function V.gainFx()
	local r = root(local_.Character)
	if r then burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromHex("BFE3FF"), 6, 6, 0.4) end
end

function V.trainFx()
	V.trainPulse = 1
	V.play("train_hit")
	V.play("wing_flap", 0.95 + math.random() * 0.1)
end

function V.unlockFx(wing)
	local r = root(local_.Character)
	if not r then return end
	local c = Color3.fromHex(wing.colors[3])
	burst(r.Position, c, 60, 30, 1)
	local col = Instance.new("Part")
	col.Anchored = true
	col.CanCollide = false
	col.CanQuery = false
	col.Material = Enum.Material.Neon
	col.Color = c
	col.Shape = Enum.PartType.Cylinder
	col.Size = Vector3.new(1, 8, 8)
	col.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, 0, math.pi / 2)
	col.Transparency = 0.3
	col.Parent = fxFolder
	TweenService:Create(col, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { Size = Vector3.new(80, 2, 2), Transparency = 1, CFrame = col.CFrame * CFrame.new(40, 0, 0) }):Play()
	Debris:AddItem(col, 1.3)
	V.play("wing_evolve")
	V.shake = 0.6
end

function V.rebirthFx()
	local r = root(local_.Character)
	if not r then return end
	for i = 0, 2 do
		task.delay(i * 0.25, function() burst(r.Position, Color3.fromHex("C9A0FF"), 50, 40, 1.2) end)
	end
	V.play("rebirth")
	V.shake = 1
end

function V.celebrate() V.celebrateUntil = os.clock() + 1.6 end

function V.ringMarker()
	local m = Instance.new("Part")
	m.Name = "NextRing"
	m.Anchored = true
	m.CanCollide = false
	m.CanQuery = false
	m.CanTouch = false
	m.Material = Enum.Material.Neon
	m.Color = Color3.fromHex("F2B51D")
	m.Size = Vector3.new(3, 3, 3)
	m.Parent = fxFolder
	local a0 = Instance.new("Attachment")
	a0.Parent = m
	local beam = Instance.new("Beam")
	beam.Attachment1 = a0
	beam.Color = ColorSequence.new(Color3.fromHex("FFE58A"))
	beam.Width0, beam.Width1 = 0.4, 1.2
	beam.LightEmission = 1
	beam.FaceCamera = true
	beam.Transparency = NumberSequence.new(0.4)
	beam.Parent = m
	local target = m.Position
	local attached = false
	local conn = RunService.RenderStepped:Connect(function()
		m.CFrame = CFrame.new(target + Vector3.new(0, 22, 0)) * CFrame.Angles(0, os.clock() * 3, math.pi / 4)
		local r = root(local_.Character)
		if r and not attached then
			attached = true
			local a1 = r:FindFirstChild("RaceBeam") or Instance.new("Attachment")
			a1.Name = "RaceBeam"
			a1.Parent = r
			beam.Attachment0 = a1
		end
	end)
	return {
		move = function(pos) target = pos end,
		destroy = function()
			conn:Disconnect()
			m:Destroy()
			local r = root(local_.Character)
			local a1 = r and r:FindFirstChild("RaceBeam")
			if a1 then a1:Destroy() end
		end,
	}
end

local hidden = {}
function V.featherCollected(id, respawn)
	hidden[id] = os.clock() + respawn
	local map = Workspace:FindFirstChild("Map")
	if not map then return end
	for _, f in ipairs(map:GetDescendants()) do
		if f.Name == "Feather" and f:GetAttribute("FeatherId") == id then
			burst(f.Position, Color3.fromHex("FFFFFF"), 14, 12, 0.6)
			f.Transparency = 1
			break
		end
	end
	V.play("feather")
end

local feathers = {}
function V.indexMap()
	feathers = {}
	local map = Workspace:FindFirstChild("Map")
	if not map then return end
	for _, f in ipairs(map:GetDescendants()) do
		if f.Name == "Feather" and f:GetAttribute("FeatherId") then table.insert(feathers, { part = f, base = f.CFrame, id = f:GetAttribute("FeatherId"), world = f:GetAttribute("World") }) end
	end
end

local petModels = {}
local function refreshPets(player)
	local json = player:GetAttribute("Pets") or "[]"
	local entry = petModels[player]
	if entry and entry.json == json then return end
	if entry then for _, m in ipairs(entry.models) do m:Destroy() end end
	entry = { json = json, models = {} }
	petModels[player] = entry
	if V.settings.lowFx and player ~= local_ then return end
	local ok, list = pcall(function() return HttpService:JSONDecode(json) end)
	if not ok or type(list) ~= "table" then return end
	for i, p in ipairs(list) do
		if i > 8 then break end
		local m = PetBuilder.build(p[1], p[2] == 1)
		m.Parent = fxFolder
		table.insert(entry.models, m)
	end
end
Players.PlayerRemoving:Connect(function(p)
	local e = petModels[p]
	if e then for _, m in ipairs(e.models) do m:Destroy() end end
	petModels[p] = nil
end)

local wingState = {}
local rainbowT = 0
local POSE = {
	RightShoulder = CFrame.Angles(0.4, 0, 0.5), LeftShoulder = CFrame.Angles(0.4, 0, -0.5),
	RightHip = CFrame.Angles(-0.35, 0, 0.08), LeftHip = CFrame.Angles(-0.35, 0, -0.08),
	Waist = CFrame.Angles(-0.15, 0, 0),
}

local function animateCharacter(player, dt, t)
	local char = player.Character
	local r = root(char)
	if not r then return end
	local wings = char:FindFirstChild("Wings")
	local flying = player:GetAttribute("Flying") == true
	local speed = r.AssemblyLinearVelocity.Magnitude
	local isLocal = player == local_
	if wings and wings.PrimaryPart then
		local st = wingState[wings]
		if not st then
			st = { phase = math.random() * 6 }
			wingState[wings] = st
		end
		local rate, amp, spread, fold
		if flying then
			rate = 5 + math.min(speed / 25, 4)
			amp = 0.55
			spread = 0.1
			fold = 0
		else
			rate = 1.4 + math.min(speed / 16, 2)
			amp = 0.08 + math.min(speed / 200, 0.12)
			spread = -0.15
			fold = 0.55
		end
		if isLocal and V.trainPulse > 0 then
			amp = amp + 0.6 * V.trainPulse
			fold = fold * (1 - V.trainPulse)
		end
		st.phase = st.phase + dt * rate * math.pi * 2
		local flap = math.sin(st.phase) * amp + spread
		local motors = wings.PrimaryPart
		local lm, rm = motors:FindFirstChild("LeftMotor"), motors:FindFirstChild("RightMotor")
		if lm then lm.Transform = CFrame.Angles(0, -fold, -flap) end
		if rm then rm.Transform = CFrame.Angles(0, fold, flap) end
		if wings:GetAttribute("Rainbow") then
			for _, p in ipairs(wings:GetDescendants()) do
				if p:IsA("BasePart") and (p.Name == "Feather" or p.Name == "Tip") then
					p.Color = Color3.fromHSV((rainbowT * 0.15 + p.Position.Y * 0.03) % 1, 0.7, 1)
				end
			end
		end
	end
	if flying then
		for _, m in ipairs(char:GetDescendants()) do
			if m:IsA("Motor6D") and POSE[m.Name] then m.Transform = POSE[m.Name] * CFrame.Angles(math.sin(t * 2) * 0.05, 0, 0) end
		end
	elseif isLocal and V.celebrateUntil and t < V.celebrateUntil then
		local k = math.sin((V.celebrateUntil - t) / 1.6 * math.pi)
		for _, m in ipairs(char:GetDescendants()) do
			if m:IsA("Motor6D") then
				if m.Name == "RightShoulder" or m.Name == "Right Shoulder" then m.Transform = CFrame.Angles(0, 0, 2.6 * k) end
				if m.Name == "LeftShoulder" or m.Name == "Left Shoulder" then m.Transform = CFrame.Angles(0, 0, -2.6 * k) end
			end
		end
	end
	refreshPets(player)
	local entry = petModels[player]
	if entry then
		local n = #entry.models
		for i, m in ipairs(entry.models) do
			local a = (i - (n + 1) / 2) * 0.75
			local back = r.CFrame * CFrame.new(math.sin(a) * 6, 0, 4 + math.cos(a) * 2.5)
			local hover = flying and 0 or -1.2
			local target = back.Position + Vector3.new(0, hover + math.sin(t * 3 + i) * 0.5, 0)
			local cur = m:GetPivot()
			local pos = cur.Position:Lerp(target, 1 - math.exp(-dt * 8))
			local look = r.CFrame.LookVector
			m:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(look.X, 0, look.Z)))
		end
	end
end

function V.start()
	V.indexMap()
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		rainbowT = rainbowT + dt
		V.trainPulse = math.max(0, V.trainPulse - dt * 3)
		for _, p in ipairs(Players:GetPlayers()) do animateCharacter(p, dt, t) end
		local cam = Workspace.CurrentCamera
		local camPos = cam and cam.CFrame.Position or Vector3.zero
		for _, f in ipairs(feathers) do
			local h = hidden[f.id]
			if h and t > h then
				hidden[f.id] = nil
				f.part.Transparency = 0
			end
			if (f.base.Position - camPos).Magnitude < 260 and not hidden[f.id] then
				f.part.CFrame = CFrame.new(f.base.Position + Vector3.new(0, math.sin(t * 2 + f.id) * 0.6, 0)) * CFrame.Angles(0, t * 1.8 + f.id, 0.4)
			end
		end
		if V.shake and V.shake > 0 and cam then
			V.shake = math.max(0, V.shake - dt * 2)
			cam.CFrame = cam.CFrame * CFrame.Angles((math.random() - 0.5) * 0.01 * V.shake, (math.random() - 0.5) * 0.01 * V.shake, 0)
		end
	end)
end

return V
