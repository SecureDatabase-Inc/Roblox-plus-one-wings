local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local StarterGui = game:GetService("StarterGui")
local ContextActionService = game:GetService("ContextActionService")

local player = Players.LocalPlayer
local W = ReplicatedStorage:WaitForChild("Wings")
local Config = require(W.Config)
local Util = require(W.Util)
local Controllers = script.Parent:WaitForChild("Controllers")
local Kit = require(Controllers.Kit)
local UIClass = require(Controllers.UI)
local Flight = require(Controllers.Flight)
local Visuals = require(Controllers.Visuals)

local remotes = ReplicatedStorage:WaitForChild("WingsRemotes")
local Action, StateEvent, FxEvent, Query = remotes.Action, remotes.State, remotes.Fx, remotes.Query

pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
task.spawn(function()
	local TextChatService = game:GetService("TextChatService")
	local window = TextChatService:WaitForChild("ChatWindowConfiguration", 10)
	if window then
		pcall(function()
			window.HorizontalAlignment = Enum.HorizontalAlignment.Right
			window.VerticalAlignment = Enum.VerticalAlignment.Bottom
		end)
	end
end)

local S
local function send(name, ...) Action:FireServer(name, ...) end
Flight.send = send

local lastTrain = 0
local function train()
	local now = os.clock()
	if now - lastTrain < Config.Train.cooldown - 0.01 then return end
	lastTrain = now
	send("Train")
	Visuals.trainFx()
	if S and S.tutorial == 0 then send("Tutorial", 1) end
end

local ui
ui = UIClass.new({
	state = function() return S end,
	send = send,
	train = train,
	query = function(name, ...)
		local ok, res = pcall(function(...) return Query:InvokeServer(name, ...) end, ...)
		return ok and res or nil
	end,
	toggleFly = function()
		if not S then return end
		if not S.canFly and not Flight.flying then
			ui:toast("Reach 100 Wing Power to unlock Feather Wings", Config.Palette.Red)
			Visuals.play("deny")
			return
		end
		Visuals.play("whoosh")
		Flight.toggle(S.canFly)
	end,
	flying = function() return Flight.flying end,
	teleport = function(id) send("Teleport", id) end,
	onPanel = function() Visuals.play("ui_click") end,
})
Kit.onClick = function() Visuals.play("ui_click") end

Flight.onChange(function(on)
	if S then ui:render(S) end
	if on and S and S.tutorial < 3 then send("Tutorial", 3) end
end)
Flight.onLand = function() Visuals.play("land") end

ui.upBtn.face.MouseButton1Down:Connect(function() Flight.touchVertical = 1 end)
ui.upBtn.face.MouseButton1Up:Connect(function() Flight.touchVertical = 0 end)
ui.downBtn.face.MouseButton1Down:Connect(function() Flight.touchVertical = -1 end)
ui.downBtn.face.MouseButton1Up:Connect(function() Flight.touchVertical = 0 end)

local trainHeld = false
ContextActionService:BindAction("WingsTrain", function(_, state)
	trainHeld = state == Enum.UserInputState.Begin
	if trainHeld then train() end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
ContextActionService:BindAction("WingsFly", function(_, state)
	if state == Enum.UserInputState.Begin then ui.ctx.toggleFly() end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.ButtonSelect then ui:close() end
end)
local buttonHeld = false
ui.trainBtn.face.MouseButton1Down:Connect(function() buttonHeld = true end)
ui.trainBtn.face.MouseButton1Up:Connect(function() buttonHeld = false end)
ui.trainBtn.face.MouseLeave:Connect(function() buttonHeld = false end)

local lastWorld, lastSettings
local function onState(snapshot)
	if type(snapshot) ~= "table" then return end
	local first = S == nil
	S = snapshot
	if first then
		ui.shown.wp, ui.shown.coins, ui.shown.gems = S.wp, S.coins, S.gems
	end
	local sig = tostring(S.settings.music) .. tostring(S.settings.sfx) .. tostring(S.settings.lowFx)
	if sig ~= lastSettings then
		lastSettings = sig
		Visuals.applySettings(S.settings)
	end
	if S.world ~= lastWorld then
		lastWorld = S.world
		Visuals.world(S.world)
	end
	ui:render(S)
	ui:tutorial(S.tutorial, S)
	if S.tutorial == 1 and S.canFly then send("Tutorial", 2) end
	if not S.canFly and Flight.flying then Flight.stop(true) end
end
StateEvent.OnClientEvent:Connect(onState)

local P = Config.Palette
local fx = {}
function fx.gain(m)
	ui:floatGain(m.amount, m.tap)
	if m.tap then
		Visuals.play("power_gain", 1 + math.random() * 0.15)
		Visuals.gainFx()
	end
end
function fx.feather(m)
	Visuals.featherCollected(m.id, m.respawn)
	ui:floatGain(m.wp, true)
end
function fx.wingUnlocked(m)
	local wing = Util.WingById[m.id]
	if not wing then return end
	local WingBuilder = require(W.WingBuilder)
	ui:banner(wing.name:upper(), "NEW WINGS!  x" .. tostring(wing.mult) .. " Wing Power", Util.rarityColor(wing.rarity), WingBuilder.build(wing.id, CFrame.new()), 9 * wing.size)
	Visuals.unlockFx(wing)
	Visuals.celebrate()
end
function fx.worldUnlocked(m)
	local w = Util.WorldById[m.id]
	ui:banner(w.name:upper(), "World unlocked! Teleport from the Worlds menu", Color3.fromHex(w.accent))
	Visuals.play("unlock")
end
function fx.world(m)
	local w = Util.WorldById[m.id]
	ui:toast("Welcome to " .. w.name, Color3.fromHex(w.accent))
	Visuals.play("whoosh")
end
function fx.pad(m) ui:toast("Training pad: x" .. m.mult .. " power!", P.Mint) end
function fx.deny(m)
	ui:toast(m.text, P.Red)
	Visuals.play("deny")
end
function fx.bought(m)
	ui:toast("Bought " .. m.text, P.Mint)
	Visuals.play("purchase")
end
function fx.rebirth(m)
	ui:banner("REBIRTH " .. m.rebirths, "+" .. m.gems .. " gems  ·  permanent Wing Power bonus", Color3.fromHex("C9A0FF"))
	Visuals.rebirthFx()
	if Flight.flying then Flight.stop(true) end
end
function fx.hatch(m)
	Visuals.play("egg_hatch")
	ui:hatch(m.egg, m.pets, function()
		Visuals.play("unlock")
	end)
end
function fx.reward(m)
	ui:reward(m.title, m.coins, m.gems, m.text)
	Visuals.play("daily_claim")
end
function fx.toast(m)
	ui:toast(m.text, m.color and Color3.fromHex(m.color) or P.Navy)
	Visuals.play("notify")
end
function fx.flight(m)
	if m.on == false and Flight.flying then Flight.stop(true) end
end
local raceMarker
function fx.race(m)
	ui:raceHud(m)
	if m.count then Visuals.play("countdown") end
	if m.go then
		Visuals.play("race_go")
		Visuals.music("race")
		if S and S.canFly and not Flight.flying then Flight.start() end
	end
	if m.state == "lobby" and not ui.raceLobbyTick then
		local endsAt = os.clock() + (m.timeLeft or 0)
		ui.raceLobbyTick = RunService.Heartbeat:Connect(function()
			local left = endsAt - os.clock()
			if left <= 0 or not ui.race.Visible then
				ui.raceLobbyTick:Disconnect()
				ui.raceLobbyTick = nil
			else
				ui.raceMain.Text = "Race starting in " .. math.ceil(left)
			end
		end)
	end
	if (m.nextPos and m.state == "racing") or m.count then
		if not raceMarker then raceMarker = Visuals.ringMarker() end
		if m.nextPos then raceMarker.move(m.nextPos) end
	end
end
function fx.ring(m)
	Visuals.play("ring", 1 + m.ring / m.rings * 0.4)
	ui:toast("Ring " .. m.ring .. "/" .. m.rings, P.Gold)
end
function fx.raceEnd(m)
	if raceMarker then raceMarker.destroy() raceMarker = nil end
	ui:raceEnd(m)
	if not m.left and not m.dnf then Visuals.play(m.place == 1 and "victory" or "level_up") end
	if S then Visuals.music(Util.WorldById[S.world].music) end
end
FxEvent.OnClientEvent:Connect(function(kind, m)
	local f = fx[kind]
	if f and type(m) == "table" then
		local ok, err = pcall(f, m)
		if not ok then warn("[Wings] fx " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)

local spots = {}
local function indexSpots()
	spots = {}
	local map = Workspace:FindFirstChild("Map")
	if not map then return end
	for _, d in ipairs(map:GetDescendants()) do
		if d:IsA("BasePart") then
			local station, egg, portal = d:GetAttribute("Station"), d:GetAttribute("Egg"), d:GetAttribute("Portal")
			if station then table.insert(spots, { pos = d.Position, radius = 11, kind = "station", value = station }) end
			if egg then table.insert(spots, { pos = d.Position, radius = 10, kind = "egg", value = egg }) end
			if portal then table.insert(spots, { pos = d.Position, radius = 8, kind = "portal", value = portal }) end
		end
	end
end
local inside = {}
local function checkSpots()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not S then return end
	for i, s in ipairs(spots) do
		local near = (root.Position - s.pos).Magnitude < s.radius
		if near and not inside[i] then
			inside[i] = true
			if s.kind == "station" then
				ui:openPanel(s.value)
			elseif s.kind == "egg" then
				ui:openPanel("egg", s.value)
			elseif s.kind == "portal" then
				local target = s.value
				if S.worlds[target] or S.worlds[tostring(target)] then
					send("Teleport", target)
				else
					ui:openPanel("worlds")
				end
			end
		elseif not near and inside[i] then
			inside[i] = nil
			if (s.kind == "station" or s.kind == "egg") and ui.open == (s.kind == "egg" and "egg" or s.value) then ui:close() end
		end
	end
end

task.spawn(function()
	ui:setLoading("Building the sky islands...")
	while not Workspace:GetAttribute("WingsReady") do task.wait(0.2) end
	ui:setLoading("Loading your wings...")
	local waited = 0
	while not player:GetAttribute("DataLoaded") and waited < 30 do
		task.wait(0.2)
		waited = waited + 0.2
	end
	if not S then
		local snap = ui.ctx.query("State")
		if snap then onState(snap) end
	end
	while not S do task.wait(0.2) end
	indexSpots()
	Visuals.start()
	Flight.start_loop(function() return S end)
	ui:showMenu(function()
		Visuals.play("level_up")
		ui:tutorial(S.tutorial, S)
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc = acc + dt
		if (trainHeld or buttonHeld) and os.clock() - lastTrain >= Config.Train.cooldown - 0.01 then train() end
		if acc >= 0.15 then
			acc = 0
			checkSpots()
		end
	end)
end)
