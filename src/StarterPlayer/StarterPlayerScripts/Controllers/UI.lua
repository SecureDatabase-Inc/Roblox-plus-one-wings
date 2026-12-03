local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local W = ReplicatedStorage:WaitForChild("Wings")
local Config = require(W.Config)
local Util = require(W.Util)
local WingBuilder = require(W.WingBuilder)
local PetBuilder = require(W.PetBuilder)
local K = require(script.Parent.Kit)
local P = Config.Palette
local new = K.new

local UI = {}
UI.__index = UI

local WHITE = Color3.new(1, 1, 1)

function UI.new(ctx)
	local self = setmetatable({ ctx = ctx, panels = {}, open = nil, shown = { wp = 0, coins = 0, gems = 0 } }, UI)
	local player = Players.LocalPlayer
	local gui = new("ScreenGui", { Name = "WingsUI", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	self.gui = gui
	self.scale = new("UIScale", {}, gui)
	local function rescale()
		local cam = Workspace.CurrentCamera
		local v = cam and cam.ViewportSize or Vector2.new(1280, 760)
		self.scale.Scale = math.clamp(math.min(v.X / 1280, v.Y / 760), 0.4, 1.25)
		self.mobile = v.X < 900
	end
	rescale()
	if Workspace.CurrentCamera then Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) end
	self:buildHud()
	self:buildPanels()
	self:buildOverlays()
	RunService.RenderStepped:Connect(function(dt) self:animate(dt) end)
	return self
end

function UI:buildHud()
	local hud = new("Frame", { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, self.gui)
	self.hud = hud
	local card = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(330, 78), BackgroundColor3 = WHITE }, hud)
	K.corner(card, 24)
	K.stroke(card, P.Navy, 3.5)
	K.gradient(card, WHITE, Color3.fromHex("E3F2FF"), 90)
	local icon = new("ImageLabel", { BackgroundTransparency = 1, Image = Config.Images.wings, Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(4, 4) }, card)
	self.powerIcon = icon
	self.powerText = K.text(card, { Text = "0", Font = K.font, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -92, 0, 44), Position = UDim2.fromOffset(80, 6) })
	K.text(card, { Text = "WING POWER", Font = K.font, TextColor3 = P.Muted, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -92, 0, 20), Position = UDim2.fromOffset(82, 50) })
	self.powerCard = card
	self.powerScale = new("UIScale", {}, card)
	local chips = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.fromOffset(420, 30), BackgroundTransparency = 1 }, hud)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8) }, chips)
	local function chip(color)
		local c = new("Frame", { Size = UDim2.fromOffset(120, 28), BackgroundColor3 = color, AutomaticSize = Enum.AutomaticSize.X }, chips)
		K.corner(c, 14)
		K.stroke(c, P.Navy, 2)
		K.pad(c, 8)
		local t = K.text(c, { Font = K.font, TextColor3 = WHITE, TextScaled = false, TextSize = 16, Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
		return c, t
	end
	self.multChip, self.multText = chip(P.SkyDeep)
	self.padChip, self.padText = chip(P.Mint)
	self.boostChip, self.boostText = chip(P.Magenta)
	local pc = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.fromOffset(280, 92), BackgroundColor3 = P.Navy, BackgroundTransparency = 0.15 }, hud)
	K.corner(pc, 18)
	K.stroke(pc, WHITE, 2)
	local thumb = new("ImageLabel", { BackgroundColor3 = P.Sky, Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(12, 14) }, pc)
	K.corner(thumb, 32)
	task.spawn(function()
		local ok, img = pcall(function() return Players:GetUserThumbnailAsync(Players.LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
		if ok then thumb.Image = img end
	end)
	self.nameText = K.text(pc, { Text = Players.LocalPlayer.DisplayName, Font = K.font, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -96, 0, 24), Position = UDim2.fromOffset(86, 8) })
	self.wingText = K.text(pc, { Text = "", Font = K.body, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -96, 0, 18), Position = UDim2.fromOffset(86, 36) })
	self.infoText = K.text(pc, { Text = "", Font = K.body, TextColor3 = Color3.fromHex("BFD4F2"), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -96, 0, 16), Position = UDim2.fromOffset(86, 60) })
	local cur = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.fromOffset(190, 160), BackgroundTransparency = 1 }, hud)
	new("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Right }, cur)
	local _, coins = K.pill(cur, "$", P.Gold)
	local _, gems = K.pill(cur, "◆", P.Magenta)
	local _, reb = K.pill(cur, "★", Color3.fromHex("A855F7"))
	self.coinText, self.gemText, self.rebirthText = coins, gems, reb
	local menu = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 70), Size = UDim2.fromOffset(240, 372), BackgroundTransparency = 1 }, hud)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(74, 86), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder }, menu)
	self.badges = {}
	local items = {
		{ "wings", Config.Images.wings, "", "Wings", P.Sky }, { "pets", Config.Images.pets, "", "Pets", P.Mint },
		{ "shop", Config.Images.shop, "", "Shop", P.Magenta }, { "upgrades", Config.Images.upgrades, "", "Upgrades", Color3.fromHex("2BB673") },
		{ "rebirth", "", "★", "Rebirth", Color3.fromHex("A855F7") }, { "worlds", "", "◎", "Worlds", P.SkyDeep },
		{ "quests", Config.Images.quests, "", "Quests", P.Gold }, { "daily", "", "✿", "Daily", Color3.fromHex("FF7A59") },
		{ "leaders", "", "♛", "Top", Color3.fromHex("F2B51D") }, { "settings", "", "⚙", "Settings", Color3.fromHex("6B7FA8") },
	}
	for i, it in ipairs(items) do
		local holder, face, badge = K.iconButton(menu, it[2], it[3], it[4], it[5])
		holder.LayoutOrder = i
		self.badges[it[1]] = badge
		K.press(face, function()
			if K.onClick then K.onClick() end
			self:toggle(it[1])
		end)
	end
	local bottom = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(460, 96), BackgroundTransparency = 1 }, hud)
	self.trainBtn = K.button(bottom, "+1  TRAIN", P.SkyDeep, { Size = UDim2.fromOffset(230, 84), Position = UDim2.fromOffset(0, 0) })
	self.trainBtn.onClick(function() self.ctx.train() end)
	self.flyBtn = K.button(bottom, "FLY  (F)", P.Magenta, { Size = UDim2.fromOffset(200, 84), Position = UDim2.fromOffset(248, 0) })
	self.flyBtn.onClick(function() self.ctx.toggleFly() end)
	local updown = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -130), Size = UDim2.fromOffset(84, 180), BackgroundTransparency = 1, Visible = false }, hud)
	self.upBtn = K.button(updown, "▲", P.Sky, { Size = UDim2.fromOffset(80, 80) })
	self.downBtn = K.button(updown, "▼", P.Sky, { Size = UDim2.fromOffset(80, 80), Position = UDim2.fromOffset(0, 94) })
	self.upDown = updown
	local qt = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 190), Size = UDim2.fromOffset(250, 76), BackgroundColor3 = P.Navy, BackgroundTransparency = 0.15 }, hud)
	K.corner(qt, 16)
	K.stroke(qt, WHITE, 2)
	K.pad(qt, 10)
	self.questTitle = K.text(qt, { Text = "", Font = K.body, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 20) })
	local _, qfill = K.bar(qt, { Position = UDim2.fromOffset(0, 30) })
	self.questFill = qfill
	self.questTracker = qt
	local toasts = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 280), Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1 }, hud)
	new("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, toasts)
	self.toasts = toasts
	local tip = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -124), Size = UDim2.fromOffset(460, 54), BackgroundColor3 = P.Gold, Visible = false }, hud)
	K.corner(tip, 18)
	K.stroke(tip, P.Navy, 3)
	self.tipText = K.text(tip, { Font = K.font, TextColor3 = P.Navy, Size = UDim2.new(1, -24, 1, -12), Position = UDim2.fromOffset(12, 6) })
	self.tip = tip
	self.tipScale = new("UIScale", {}, tip)
end

function UI:panel(key, title, color)
	local dim = new("Frame", { Name = key, Active = true, BackgroundColor3 = P.Ink, BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 5 }, self.gui)
	local backdrop = new("TextButton", { Name = "Backdrop", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, dim)
	local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(760, 520), BackgroundColor3 = P.Panel, ZIndex = 6 }, dim)
	K.corner(box, 26)
	K.stroke(box, P.Navy, 4)
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = color, ZIndex = 5 }, box)
	K.corner(head, 26)
	K.gradient(head, color:Lerp(WHITE, 0.25), color, 90)
	new("Frame", { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -26), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 5 }, head)
	K.text(head, { Text = title, Font = K.font, TextColor3 = WHITE, TextStrokeTransparency = 0.5, Size = UDim2.new(1, -140, 0, 44), Position = UDim2.fromOffset(24, 10), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 })
	local close = K.button(head, "X", P.Red, { Size = UDim2.fromOffset(48, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), ZIndex = 6 })
	close.face.ZIndex = 6
	close.label.ZIndex = 7
	close.onClick(function() self:close() end)
	local body = new("Frame", { Name = "Body", Position = UDim2.fromOffset(18, 78), Size = UDim2.new(1, -36, 1, -94), BackgroundTransparency = 1, ZIndex = 5 }, box)
	local scale = new("UIScale", {}, box)
	K.press(backdrop, function()
		if self.open == key then self:close() end
	end)
	box.Active = true
	local p = { dim = dim, box = box, body = body, scale = scale }
	self.panels[key] = p
	return p
end

local function clear(f)
	for _, c in ipairs(f:GetChildren()) do
		if not c:IsA("UIGridLayout") and not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
	end
end

local function scroller(parent, props, grid)
	local s = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = P.Navy,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Size = UDim2.fromScale(1, 1), ZIndex = 5 }, parent)
	for k, v in pairs(props or {}) do s[k] = v end
	if grid then
		new("UIGridLayout", { CellSize = grid, CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	else
		new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	end
	K.pad(s, 6)
	return s
end

local function card(parent, color, order)
	local c = new("Frame", { BackgroundColor3 = WHITE, LayoutOrder = order or 0, ZIndex = 5 }, parent)
	K.corner(c, 16)
	K.stroke(c, color or P.Navy, 3)
	return c
end

local function zt(parent, props)
	local t = K.text(parent, props)
	t.ZIndex = 6
	return t
end

local spinners = {}
local function viewport(parent, model, dist, spin, props)
	local vf = new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Ambient = Color3.fromHex("C8D8F0"), LightColor = WHITE, LightDirection = Vector3.new(-1, -1, -1) }, parent)
	for k, v in pairs(props or {}) do vf[k] = v end
	local cam = new("Camera", { FieldOfView = 30 }, vf)
	vf.CurrentCamera = cam
	model.Parent = vf
	local pivot = model:GetPivot()
	cam.CFrame = CFrame.lookAt(pivot.Position + Vector3.new(0, 0.4, dist), pivot.Position)
	if spin then table.insert(spinners, { model = model, base = pivot, vf = vf }) end
	return vf
end

function UI:buildPanels()
	self:panel("wings", "Wings Collection", P.Sky)
	self:panel("pets", "Pets", P.Mint)
	self:panel("egg", "Hatch an Egg", Color3.fromHex("FF7A59"))
	self:panel("shop", "Shop", P.Magenta)
	self:panel("upgrades", "Upgrades", Color3.fromHex("2BB673"))
	self:panel("rebirth", "Rebirth", Color3.fromHex("A855F7"))
	self:panel("worlds", "Worlds", P.SkyDeep)
	self:panel("quests", "Quests", P.Gold)
	self:panel("daily", "Daily Rewards", Color3.fromHex("FF7A59"))
	self:panel("leaders", "Leaderboards", Color3.fromHex("F2B51D"))
	self:panel("settings", "Settings", Color3.fromHex("6B7FA8"))
end

function UI:toggle(key, arg)
	if self.open == key then
		self:close()
	else
		self:openPanel(key, arg)
	end
end

function UI:openPanel(key, arg)
	if self.open then self.panels[self.open].dim.Visible = false end
	local p = self.panels[key]
	if not p then return end
	self.open = key
	self.openArg = arg
	p.dim.Visible = true
	p.scale.Scale = 0.88
	K.tween(p.scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	self:refreshPanel(true)
	if self.ctx.onPanel then self.ctx.onPanel(key) end
end

function UI:close()
	if not self.open then return end
	local p = self.panels[self.open]
	self.open = nil
	K.tween(p.scale, 0.12, { Scale = 0.9 })
	task.delay(0.12, function()
		if self.open == nil or self.panels[self.open] ~= p then p.dim.Visible = false end
	end)
	spinners = {}
end

local function sig(key, S)
	local parts = {}
	local function add(v) parts[#parts + 1] = tostring(v) end
	if key == "wings" then
		add(S.equippedWing)
		for _, w in ipairs(Config.Wings) do add(S.wings[w.id] or S.wings[tostring(w.id)] or false) end
	elseif key == "pets" then
		add(#S.pets) add(S.slots)
		for _, u in ipairs(S.equippedPets) do add(u) end
	elseif key == "upgrades" then
		for _, u in ipairs(Config.Upgrades) do
			local lv = S.upgrades[u.key] or 0
			add(lv) add(lv < u.max and S.coins >= Util.upgradeCost(u.key, lv))
		end
	elseif key == "shop" then
		for _, g in ipairs(Config.GemShop) do add(S.gems >= g.gems) end
		for k, v in pairs(S.passes) do add(k) add(v) end
	elseif key == "rebirth" then
		add(S.rebirths) add(S.wp >= S.rebirthCost) add(math.floor(math.clamp(S.wp / S.rebirthCost, 0, 1) * 50))
	elseif key == "worlds" then
		add(S.world)
		for _, w in ipairs(Config.Worlds) do add(S.worlds[w.id] or S.worlds[tostring(w.id)] or false) add(S.coins >= w.cost) end
	elseif key == "quests" then
		for _, q in ipairs(S.quests) do add(q.key) add(q.progress >= q.target) add(math.floor(q.progress / q.target * 40)) end
	elseif key == "daily" then
		add(S.daily.day) add(S.daily.ready) add(math.floor(S.daily.wait / 60))
	elseif key == "settings" then
		for k, v in pairs(S.settings) do add(k) add(v) end
	elseif key == "egg" then
		add(S.coins) add(S.gems)
	end
	return table.concat(parts, ",")
end

function UI:refreshPanel(force)
	local S = self.ctx.state()
	if not self.open or not S then return end
	local s = sig(self.open, S)
	if not force and s == self.lastSig and self.lastSigPanel == self.open then return end
	self.lastSig, self.lastSigPanel = s, self.open
	local fn = self["draw_" .. self.open]
	local body = self.panels[self.open].body
	local scrollY = {}
	for _, d in ipairs(body:GetDescendants()) do
		if d:IsA("ScrollingFrame") then table.insert(scrollY, d.CanvasPosition) end
	end
	spinners = {}
	clear(body)
	if fn then fn(self, body, S, self.openArg) end
	local i = 0
	for _, d in ipairs(body:GetDescendants()) do
		if d:IsA("ScrollingFrame") then
			i = i + 1
			if scrollY[i] then d.CanvasPosition = scrollY[i] end
		end
	end
end

function UI:draw_wings(body, S)
	local list = scroller(body, { Size = UDim2.new(0.62, 0, 1, 0) }, UDim2.fromOffset(136, 150))
	local detail = new("Frame", { Position = UDim2.fromScale(0.64, 0), Size = UDim2.new(0.36, 0, 1, 0), BackgroundColor3 = WHITE, ZIndex = 5 }, body)
	K.corner(detail, 18)
	K.stroke(detail, P.Navy, 3)
	local selected = self.selectedWing or S.equippedWing
	local function showDetail(w)
		self.selectedWing = w.id
		clear(detail)
		local owned = S.wings[w.id] or S.wings[tostring(w.id)]
		local color = Util.rarityColor(w.rarity)
		local holder = new("Frame", { Size = UDim2.new(1, 0, 0.48, 0), BackgroundTransparency = 1, ZIndex = 6 }, detail)
		local model = WingBuilder.build(w.id, CFrame.new())
		viewport(holder, model, 9 * w.size, true, { ImageTransparency = owned and 0 or 0.55 })
		zt(detail, { Text = w.name, Font = K.font, Size = UDim2.new(1, -20, 0, 30), Position = UDim2.new(0, 10, 0.48, 0) })
		zt(detail, { Text = w.rarity:upper(), Font = K.font, TextColor3 = w.rarity == "Divine" and P.Gold or color, Size = UDim2.new(1, -20, 0, 20), Position = UDim2.new(0, 10, 0.48, 32) })
		zt(detail, { Text = w.desc, Font = K.body, TextColor3 = P.Muted, TextWrapped = true, Size = UDim2.new(1, -20, 0, 38), Position = UDim2.new(0, 10, 0.48, 56) })
		zt(detail, { Text = string.format("x%s Wing Power   +%d speed", tostring(w.mult), w.speed), Font = K.body, Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 10, 0.48, 98) })
		local btn = K.button(detail, "", P.SkyDeep, { Size = UDim2.new(1, -24, 0, 50), Position = UDim2.new(0, 12, 1, -62), ZIndex = 6 })
		btn.face.ZIndex = 6
		btn.label.ZIndex = 7
		if S.equippedWing == w.id then
			btn.set("EQUIPPED", P.Mint, true)
		elseif owned then
			btn.set("EQUIP", P.SkyDeep, false)
			btn.onClick(function() self.ctx.send("EquipWing", w.id) end)
		else
			btn.set(Util.requirementText(w), nil, true)
		end
	end
	for i, w in ipairs(Config.Wings) do
		local owned = S.wings[w.id] or S.wings[tostring(w.id)]
		local color = Util.rarityColor(w.rarity)
		local c = card(list, color, i)
		local b = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 7 }, c)
		local vp = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 96), ZIndex = 6 }, c)
		viewport(vp, WingBuilder.build(w.id, CFrame.new()), 9 * w.size, false, { ImageTransparency = owned and 0 or 0.7, ImageColor3 = owned and WHITE or Color3.fromHex("3A4A6A") })
		zt(c, { Text = owned and w.name or "???", Font = K.font, Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(5, 96) })
		zt(c, { Text = w.rarity, Font = K.body, TextColor3 = w.rarity == "Divine" and P.Gold or color, Size = UDim2.new(1, -10, 0, 16), Position = UDim2.fromOffset(5, 120) })
		if S.equippedWing == w.id then
			local tag = new("Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = P.Mint, ZIndex = 6 }, c)
			K.corner(tag, 14)
			zt(tag, { Text = "✓", TextColor3 = WHITE, Font = K.font })
		elseif not owned then
			zt(c, { Text = "🔒", Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(6, 6) })
		end
		K.press(b, function()
			if K.onClick then K.onClick() end
			showDetail(w)
		end)
		if w.id == selected then showDetail(w) end
	end
end

function UI:draw_pets(body, S)
	local top = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, ZIndex = 5 }, body)
	zt(top, { Text = string.format("Equipped %d/%d   ·   Inventory %d/%d", #S.equippedPets, S.slots, #S.pets, Config.PetInventoryMax), Font = K.font, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.6, 0, 0, 30), Position = UDim2.fromOffset(0, 10) })
	local best = K.button(top, "EQUIP BEST", P.Mint, { Size = UDim2.fromOffset(170, 46), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), ZIndex = 6 })
	best.face.ZIndex = 6
	best.label.ZIndex = 7
	best.onClick(function() self.ctx.send("EquipBestPets") end)
	local list = scroller(body, { Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 1, -60) }, UDim2.fromOffset(160, 176))
	if #S.pets == 0 then
		zt(list, { Text = "No pets yet. Hatch eggs at the egg stands in every world!", Font = K.body, TextColor3 = P.Muted, Size = UDim2.fromOffset(640, 40) })
		return
	end
	local equipped = {}
	for _, uid in ipairs(S.equippedPets) do equipped[uid] = true end
	local sorted = {}
	for _, p in ipairs(S.pets) do table.insert(sorted, p) end
	table.sort(sorted, function(a, b)
		if (equipped[a.uid] and 1 or 0) ~= (equipped[b.uid] and 1 or 0) then return equipped[a.uid] == true end
		return Util.PetById[a.id].bonus * (a.shiny and 1.5 or 1) > Util.PetById[b.id].bonus * (b.shiny and 1.5 or 1)
	end)
	for i, p in ipairs(sorted) do
		local def = Util.PetById[p.id]
		local color = Util.rarityColor(def.rarity)
		local c = card(list, equipped[p.uid] and P.Mint or color, i)
		local vp = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 84), ZIndex = 6 }, c)
		viewport(vp, PetBuilder.build(p.id, p.shiny), 6, false)
		zt(c, { Text = (p.shiny and "✦ " or "") .. def.name, Font = K.font, Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 84) })
		zt(c, { Text = string.format("+%s%% %s", Util.short(def.bonus * (p.shiny and 1.5 or 1) * 100), def.kind == "power" and "power" or def.kind), Font = K.body, TextColor3 = color == WHITE and P.Gold or color, Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 106) })
		local eq = K.button(c, equipped[p.uid] and "UNEQUIP" or "EQUIP", equipped[p.uid] and P.Red or P.SkyDeep, { Size = UDim2.new(0.66, -6, 0, 38), Position = UDim2.new(0, 6, 1, -46), ZIndex = 6 })
		eq.face.ZIndex = 6
		eq.label.ZIndex = 7
		eq.onClick(function() self.ctx.send("EquipPet", p.uid, not equipped[p.uid]) end)
		local del = K.button(c, "🗑", Color3.fromHex("8C98B8"), { Size = UDim2.new(0.34, -10, 0, 38), Position = UDim2.new(0.66, 4, 1, -46), ZIndex = 6 })
		del.face.ZIndex = 6
		del.label.ZIndex = 7
		del.onClick(function()
			if equipped[p.uid] then return end
			self:confirm("Delete " .. def.name .. "?", "This can't be undone.", function() self.ctx.send("DeletePet", p.uid) end)
		end)
	end
end

function UI:draw_egg(body, S, eggId)
	local egg = Util.EggById[eggId or 1]
	if not egg then return end
	zt(body, { Text = egg.name, Font = K.font, Size = UDim2.new(1, 0, 0, 34) })
	zt(body, { Text = "Cost: " .. Util.short(egg.cost) .. " " .. egg.currency .. " each   ·   shiny chance 1 in " .. math.floor(1 / Config.ShinyChance), Font = K.body, TextColor3 = P.Muted, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 36) })
	local row = new("Frame", { Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 0, 230), BackgroundTransparency = 1, ZIndex = 5 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 14) }, row)
	for _, e in ipairs(egg.pets) do
		local def = Util.PetById[e[1]]
		local color = Util.rarityColor(def.rarity)
		local c = card(row, color)
		c.Size = UDim2.fromOffset(160, 220)
		local vp = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 120), ZIndex = 6 }, c)
		viewport(vp, PetBuilder.build(def.id, false), 6, true)
		zt(c, { Text = def.name, Font = K.font, Size = UDim2.new(1, -8, 0, 24), Position = UDim2.fromOffset(4, 122) })
		zt(c, { Text = def.rarity .. "  ·  " .. e[2] .. "%", Font = K.body, TextColor3 = color == WHITE and P.Gold or color, Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 150) })
		zt(c, { Text = "+" .. Util.short(def.bonus * 100) .. "% " .. def.kind, Font = K.body, TextColor3 = P.Muted, Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 172) })
	end
	local can1 = (egg.currency == "gems" and S.gems or S.coins) >= egg.cost
	local can3 = (egg.currency == "gems" and S.gems or S.coins) >= egg.cost * 3
	local b1 = K.button(body, "HATCH 1", Color3.fromHex("FF7A59"), { Size = UDim2.fromOffset(220, 60), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, -10, 1, -10), ZIndex = 6 })
	local b3 = K.button(body, "HATCH 3", P.Magenta, { Size = UDim2.fromOffset(220, 60), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 10, 1, -10), ZIndex = 6 })
	for _, b in ipairs({ b1, b3 }) do
		b.face.ZIndex = 6
		b.label.ZIndex = 7
	end
	b1.set(nil, nil, not can1)
	b3.set(nil, nil, not can3)
	b1.onClick(function() self.ctx.send("Hatch", egg.id, 1) self:close() end)
	b3.onClick(function() self.ctx.send("Hatch", egg.id, 3) self:close() end)
end

function UI:draw_shop(body, S)
	local list = scroller(body, nil, UDim2.fromOffset(226, 150))
	local function item(order, title, desc, price, color, owned, fn, disabled)
		local c = card(list, color, order)
		zt(c, { Text = title, Font = K.font, Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 8) })
		zt(c, { Text = desc, Font = K.body, TextColor3 = P.Muted, TextWrapped = true, Size = UDim2.new(1, -16, 0, 44), Position = UDim2.fromOffset(8, 36) })
		local b = K.button(c, price, color, { Size = UDim2.new(1, -16, 0, 42), Position = UDim2.new(0, 8, 1, -52), ZIndex = 6 })
		b.face.ZIndex = 6
		b.label.ZIndex = 7
		if owned then b.set("OWNED", P.Mint, true) elseif disabled then b.set(price, nil, true) else b.onClick(fn) end
	end
	local order = 0
	for _, g in ipairs(Config.GemShop) do
		order = order + 1
		item(order, g.name, "Doubles every +1 for a while. Stacks with everything.", "◆ " .. g.gems, P.Magenta, false, function() self.ctx.send("GemShop", g.key) end, S.gems < g.gems)
	end
	for _, g in ipairs(Config.GamePasses) do
		order = order + 1
		local soon = g.id == 0
		item(order, g.name, g.desc, soon and "Not on sale yet" or "Buy with Robux", P.Gold, S.passes[g.key], function() self.ctx.send("Buy", "pass", g.key) end, soon)
	end
	for _, g in ipairs(Config.Products) do
		order = order + 1
		local soon = g.id == 0
		item(order, g.name, g.gems and "Gems for eggs and boosts." or "A timed boost.", soon and "Not on sale yet" or "Buy with Robux", P.SkyDeep, false, function() self.ctx.send("Buy", "product", g.key) end, soon)
	end
end

function UI:draw_upgrades(body, S)
	local list = scroller(body)
	for i, u in ipairs(Config.Upgrades) do
		local level = S.upgrades[u.key] or 0
		local c = card(list, P.Navy, i)
		c.Size = UDim2.new(1, -12, 0, 76)
		zt(c, { Text = u.name .. "  ·  Lv " .. level .. "/" .. u.max, Font = K.font, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.62, 0, 0, 26), Position = UDim2.fromOffset(14, 8) })
		zt(c, { Text = u.desc, Font = K.body, TextColor3 = P.Muted, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.62, 0, 0, 18), Position = UDim2.fromOffset(14, 36) })
		local _, fill = K.bar(c, { Size = UDim2.new(0.6, 0, 0, 8), Position = UDim2.fromOffset(14, 60) })
		fill.Size = UDim2.fromScale(level / u.max, 1)
		local maxed = level >= u.max
		local cost = maxed and 0 or Util.upgradeCost(u.key, level)
		local b = K.button(c, maxed and "MAX" or ("$ " .. Util.short(cost)), Color3.fromHex("2BB673"), { Size = UDim2.fromOffset(190, 52), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), ZIndex = 6 })
		b.face.ZIndex = 6
		b.label.ZIndex = 7
		if maxed then b.set("MAX", P.Mint, true) elseif S.coins < cost then b.set(nil, nil, true) else b.onClick(function() self.ctx.send("BuyUpgrade", u.key) end) end
	end
end

function UI:draw_rebirth(body, S)
	local cost = S.rebirthCost
	local ready = S.wp >= cost
	zt(body, { Text = "Rebirth " .. (S.rebirths + 1), Font = K.font, Size = UDim2.new(1, 0, 0, 36) })
	local _, fill = K.bar(body, { Size = UDim2.new(0.8, 0, 0, 22), Position = UDim2.new(0.1, 0, 0, 46) })
	fill.Size = UDim2.fromScale(math.clamp(S.wp / cost, 0, 1), 1)
	zt(body, { Text = Util.short(S.wp) .. " / " .. Util.short(cost) .. " Wing Power", Font = K.body, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 74) })
	local function col(x, title, lines, color)
		local c = card(body, color)
		c.Position = UDim2.new(x, 0, 0, 110)
		c.Size = UDim2.new(0.47, 0, 0, 190)
		zt(c, { Text = title, Font = K.font, TextColor3 = color, Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 10) })
		for i, l in ipairs(lines) do
			zt(c, { Text = "•  " .. l, Font = K.body, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(14, 16 + i * 30) })
		end
	end
	col(0.02, "YOU LOSE", { "Your Wing Power (back to 0)", "Your coins" }, P.Red)
	col(0.51, "YOU GAIN", { "+" .. math.floor(Config.Rebirth.multPer * 100) .. "% Wing Power, forever (now x" .. (1 + S.rebirths * Config.Rebirth.multPer) .. ")",
		"+" .. Config.Rebirth.gemsPer * (S.rebirths + 1) .. " gems", "Phoenix Wings at 3, Void Wings at 10", "You keep wings, pets, worlds, upgrades" }, P.Mint)
	local b = K.button(body, ready and "REBIRTH" or "NOT YET", Color3.fromHex("A855F7"), { Size = UDim2.fromOffset(260, 62), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), ZIndex = 6 })
	b.face.ZIndex = 6
	b.label.ZIndex = 7
	b.set(nil, nil, not ready)
	b.onClick(function()
		self:confirm("Rebirth now?", "Your Wing Power and coins go back to 0. You gain a permanent bonus.", function() self.ctx.send("Rebirth") self:close() end)
	end)
end

function UI:draw_worlds(body, S)
	local list = scroller(body, nil, UDim2.fromOffset(226, 150))
	for i, w in ipairs(Config.Worlds) do
		local owned = S.worlds[w.id] or S.worlds[tostring(w.id)]
		local prevOwned = w.id == 1 or S.worlds[w.id - 1] or S.worlds[tostring(w.id - 1)]
		local color = Color3.fromHex(w.accent)
		local c = card(list, color, i)
		c.BackgroundColor3 = Color3.fromHex(w.sky):Lerp(WHITE, 0.5)
		zt(c, { Text = w.name, Font = K.font, Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 10) })
		zt(c, { Text = "Training pad x" .. w.pad .. (S.world == w.id and "   ·   You are here" or ""), Font = K.body, TextColor3 = P.Muted, Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 42) })
		local b = K.button(c, "", color, { Size = UDim2.new(1, -16, 0, 48), Position = UDim2.new(0, 8, 1, -58), ZIndex = 6 })
		b.face.ZIndex = 6
		b.label.ZIndex = 7
		if owned then
			b.set(S.world == w.id and "HERE" or "TELEPORT", color, S.world == w.id)
			b.onClick(function() self.ctx.teleport(w.id) self:close() end)
		elseif not prevOwned then
			b.set("🔒 Unlock the world before", nil, true)
		else
			b.set("UNLOCK  $ " .. Util.short(w.cost), color, S.coins < w.cost)
			b.onClick(function() self.ctx.send("UnlockWorld", w.id) end)
		end
	end
end

function UI:draw_quests(body, S)
	local list = scroller(body)
	for i, q in ipairs(S.quests) do
		local c = card(list, P.Gold, i)
		c.Size = UDim2.new(1, -12, 0, 100)
		zt(c, { Text = q.text, Font = K.font, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.62, 0, 0, 28), Position = UDim2.fromOffset(14, 10) })
		local _, fill = K.bar(c, { Size = UDim2.new(0.6, 0, 0, 16), Position = UDim2.fromOffset(14, 48) })
		fill.Size = UDim2.fromScale(math.clamp(q.progress / q.target, 0, 1), 1)
		zt(c, { Text = Util.short(q.progress) .. " / " .. Util.short(q.target) .. "   ·   Reward: $ " .. Util.short(q.coins) .. " + ◆ " .. q.gems, Font = K.body, TextColor3 = P.Muted, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.62, 0, 0, 18), Position = UDim2.fromOffset(14, 72) })
		local done = q.progress >= q.target
		local b = K.button(c, done and "CLAIM" or "IN PROGRESS", P.Gold, { Size = UDim2.fromOffset(190, 56), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), ZIndex = 6 })
		b.face.ZIndex = 6
		b.label.ZIndex = 7
		b.set(nil, nil, not done)
		b.onClick(function() self.ctx.send("ClaimQuest", i) end)
	end
end

function UI:draw_daily(body, S)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 210), BackgroundTransparency = 1, ZIndex = 5 }, body)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(96, 200), CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center }, row)
	local today = (S.daily.streakLost and 0 or S.daily.day) % 7 + 1
	for i, r in ipairs(Config.Daily.rewards) do
		local claimed = not S.daily.streakLost and i <= S.daily.day and not (S.daily.day == 7 and S.daily.ready)
		local isToday = i == today
		local c = card(row, isToday and P.Gold or (claimed and P.Mint or P.Navy), i)
		if isToday then K.gradient(c, Color3.fromHex("FFF6D8"), WHITE, 90) end
		zt(c, { Text = "Day " .. i, Font = K.font, Size = UDim2.new(1, -8, 0, 26), Position = UDim2.fromOffset(4, 8) })
		zt(c, { Text = r.gems and "◆" or (r.boost and "x2" or "$"), Font = K.font, TextColor3 = r.gems and P.Magenta or (r.boost and P.SkyDeep or P.Gold), Size = UDim2.new(1, -8, 0, 60), Position = UDim2.fromOffset(4, 40) })
		zt(c, { Text = r.label, Font = K.body, TextWrapped = true, TextColor3 = P.Muted, Size = UDim2.new(1, -10, 0, 60), Position = UDim2.fromOffset(5, 104) })
		if claimed then zt(c, { Text = "✓", Font = K.font, TextColor3 = P.Mint, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -34) }) end
	end
	local b = K.button(body, S.daily.ready and "CLAIM" or ("NEXT IN " .. Util.time(S.daily.wait)), Color3.fromHex("FF7A59"), { Size = UDim2.fromOffset(280, 64), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), ZIndex = 6 })
	b.face.ZIndex = 6
	b.label.ZIndex = 7
	b.set(nil, nil, not S.daily.ready)
	b.onClick(function() self.ctx.send("ClaimDaily") end)
	if S.daily.streakLost then zt(body, { Text = "Your streak was reset: claim within 48 hours to keep it going.", Font = K.body, TextColor3 = P.Red, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 220) }) end
end

function UI:draw_leaders(body)
	local tabs = { { "power", "Wing Power" }, { "rebirths", "Rebirths" }, { "race", "Sky Race" } }
	local which = self.leaderTab or "power"
	local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, ZIndex = 5 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10) }, bar)
	for _, t in ipairs(tabs) do
		local b = K.button(bar, t[2], which == t[1] and P.Gold or Color3.fromHex("8C98B8"), { Size = UDim2.fromOffset(180, 44), ZIndex = 6 })
		b.face.ZIndex = 6
		b.label.ZIndex = 7
		b.onClick(function() self.leaderTab = t[1] self:refreshPanel(true) end)
	end
	local list = scroller(body, { Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 1, -60) })
	local rows = self.boards and self.boards[which]
	if not rows then
		zt(list, { Text = "Loading...", Font = K.body, Size = UDim2.new(1, 0, 0, 30) })
		task.spawn(function()
			self.boards = self.ctx.query("Leaderboards") or {}
			if self.open == "leaders" then self:refreshPanel(true) end
		end)
		return
	end
	if #rows == 0 then zt(list, { Text = "No scores yet. (Leaderboards need the game to be published.)", Font = K.body, TextColor3 = P.Muted, Size = UDim2.new(1, 0, 0, 30) }) end
	for i, r in ipairs(rows) do
		local c = card(list, i <= 3 and P.Gold or P.Navy, i)
		c.Size = UDim2.new(1, -12, 0, 44)
		zt(c, { Text = i .. ".   " .. r.name, Font = K.font, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.7, 0, 1, -12), Position = UDim2.fromOffset(14, 6) })
		zt(c, { Text = r.value, Font = K.font, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0.3, -14, 1, -12), Position = UDim2.new(0.7, 0, 0, 6) })
	end
end

function UI:draw_settings(body, S)
	local list = scroller(body)
	local opts = { { "music", "Music" }, { "sfx", "Sound effects" }, { "lowFx", "Low effects (faster on phones)" } }
	for i, o in ipairs(opts) do
		local c = card(list, P.Navy, i)
		c.Size = UDim2.new(1, -12, 0, 64)
		zt(c, { Text = o[2], Font = K.font, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.6, 0, 1, -20), Position = UDim2.fromOffset(16, 10) })
		local on = S.settings[o[1]]
		local b = K.button(c, on and "ON" or "OFF", on and P.Mint or Color3.fromHex("8C98B8"), { Size = UDim2.fromOffset(120, 46), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), ZIndex = 6 })
		b.face.ZIndex = 6
		b.label.ZIndex = 7
		b.onClick(function() self.ctx.send("Setting", o[1], not on) end)
	end
	local c = card(list, P.Navy, 10)
	c.Size = UDim2.new(1, -12, 0, 90)
	zt(c, { Text = "Controls: TRAIN button or E / X (gamepad) for +1, hold to keep training. F / Y to fly, Space / A up, Q or Ctrl / B down, look where you want to go. Walk into portals, eggs and stations.", Font = K.body, TextWrapped = true, TextColor3 = P.Muted, Size = UDim2.new(1, -24, 1, -16), Position = UDim2.fromOffset(12, 8) })
	if not S.online then
		local n = card(list, P.Red, 11)
		n.Size = UDim2.new(1, -12, 0, 56)
		zt(n, { Text = "Saving is off: publish the game and enable Studio API access to save progress.", Font = K.body, TextWrapped = true, TextColor3 = P.Red, Size = UDim2.new(1, -24, 1, -16), Position = UDim2.fromOffset(12, 8) })
	end
end

function UI:confirm(title, text, yes)
	local dim = new("Frame", { Active = true, BackgroundColor3 = P.Ink, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, self.gui)
	local box = new("Frame", { Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(440, 230), BackgroundColor3 = P.Panel, ZIndex = 20 }, dim)
	K.corner(box, 22)
	K.stroke(box, P.Navy, 4)
	local t = K.text(box, { Text = title, Font = K.font, Size = UDim2.new(1, -30, 0, 40), Position = UDim2.fromOffset(15, 16) })
	t.ZIndex = 21
	local d = K.text(box, { Text = text, Font = K.body, TextWrapped = true, TextColor3 = P.Muted, Size = UDim2.new(1, -40, 0, 56), Position = UDim2.fromOffset(20, 64) })
	d.ZIndex = 21
	local y = K.button(box, "YES", P.Mint, { Size = UDim2.fromOffset(180, 54), Position = UDim2.new(0.5, 10, 1, -70), ZIndex = 21 })
	local n = K.button(box, "CANCEL", Color3.fromHex("8C98B8"), { Size = UDim2.fromOffset(180, 54), Position = UDim2.new(0.5, -190, 1, -70), ZIndex = 21 })
	for _, b in ipairs({ y, n }) do
		b.face.ZIndex = 21
		b.label.ZIndex = 22
	end
	local function done()
		dim.Visible = false
		task.delay(0.2, function() dim:Destroy() end)
	end
	y.onClick(function() done() yes() end)
	n.onClick(done)
end

function UI:buildOverlays()
	self.fx = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30 }, self.gui)
	self.flash = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40 }, self.gui)
	local race = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 140), Size = UDim2.fromOffset(420, 70), BackgroundColor3 = P.Navy, BackgroundTransparency = 0.1, Visible = false }, self.gui)
	K.corner(race, 18)
	K.stroke(race, P.Gold, 3)
	self.raceMain = K.text(race, { Font = K.font, TextColor3 = WHITE, Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 4) })
	self.raceSub = K.text(race, { Font = K.body, TextColor3 = Color3.fromHex("BFD4F2"), Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 42) })
	self.race = race
	self.big = K.text(self.gui, { Font = K.font, TextColor3 = P.Gold, TextStrokeTransparency = 0, TextStrokeColor3 = P.Navy, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(500, 160), Visible = false, ZIndex = 35 })
	local load = new("Frame", { BackgroundColor3 = P.Sky, Position = UDim2.fromOffset(0, -160), Size = UDim2.new(1, 0, 1, 160), ZIndex = 50 }, self.gui)
	K.gradient(load, Color3.fromHex("8FD3FF"), P.SkyDeep, 90)
	local logo = K.text(load, { Text = "+1 WINGS", Font = K.font, TextColor3 = WHITE, TextStrokeTransparency = 0, TextStrokeColor3 = P.Navy, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromOffset(640, 150), ZIndex = 51 })
	self.logoScale = new("UIScale", {}, logo)
	self.loadText = K.text(load, { Text = "Loading the sky...", Font = K.font, TextColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(500, 36), ZIndex = 51 })
	self.playBtn = K.button(load, "PLAY", P.Gold, { Size = UDim2.fromOffset(260, 76), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66), Visible = false, ZIndex = 51 })
	self.playBtn.face.ZIndex = 51
	self.playBtn.label.ZIndex = 52
	self.loading = load
end

function UI:setLoading(text) self.loadText.Text = text end

function UI:showMenu(onPlay)
	self.loadText.Text = "Every +1 makes your wings stronger."
	self.playBtn.holder.Visible = true
	self.playBtn.onClick(function()
		K.tween(self.loading, 0.4, { BackgroundTransparency = 1 })
		for _, d in ipairs(self.loading:GetDescendants()) do
			if d:IsA("GuiObject") then d.Visible = false end
		end
		task.delay(0.4, function() self.loading.Visible = false end)
		self.hud.Visible = true
		onPlay()
	end)
end

function UI:toast(text, color)
	local t = new("Frame", { Size = UDim2.fromOffset(290, 48), BackgroundColor3 = color or P.Navy, LayoutOrder = -math.floor(os.clock() * 100) }, self.toasts)
	K.corner(t, 16)
	K.stroke(t, WHITE, 2)
	K.text(t, { Text = text, Font = K.font, TextColor3 = WHITE, Size = UDim2.new(1, -20, 1, -14), Position = UDim2.fromOffset(10, 7) })
	local s = new("UIScale", { Scale = 0.6 }, t)
	K.tween(s, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3, function()
		K.tween(s, 0.2, { Scale = 0 })
		task.delay(0.21, function() t:Destroy() end)
	end)
	local kids = {}
	for _, c in ipairs(self.toasts:GetChildren()) do if c:IsA("Frame") then table.insert(kids, c) end end
	if #kids > 5 then kids[1]:Destroy() end
end

function UI:floatGain(amount, tap)
	self.pool = self.pool or {}
	local lbl
	for _, l in ipairs(self.pool) do
		if not l.Visible then lbl = l break end
	end
	if not lbl then
		if #self.pool >= 14 then return end
		lbl = K.text(self.fx, { Font = K.font, TextColor3 = P.Gold, TextStrokeTransparency = 0, TextStrokeColor3 = P.Navy, Size = UDim2.fromOffset(160, 40), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 31 })
		table.insert(self.pool, lbl)
	end
	lbl.Text = "+" .. Util.short(amount)
	lbl.TextColor3 = tap and P.Gold or WHITE
	lbl.Visible = true
	lbl.TextTransparency = 0
	lbl.TextStrokeTransparency = 0
	local x = 0.5 + (math.random() - 0.5) * 0.12
	lbl.Position = UDim2.new(x, 0, 0, 110)
	K.tween(lbl, 0.8, { Position = UDim2.new(x, 0, 0, 30), TextTransparency = 1, TextStrokeTransparency = 1 })
	task.delay(0.82, function() lbl.Visible = false end)
	self.powerScale.Scale = tap and 1.12 or 1.05
	K.tween(self.powerScale, 0.2, { Scale = 1 })
end

function UI:banner(title, sub, color, model, dist)
	local dim = new("Frame", { BackgroundColor3 = P.Ink, BackgroundTransparency = 0.3, Size = UDim2.fromScale(1, 1), ZIndex = 32 }, self.gui)
	local rays = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(520, 520), BackgroundColor3 = color, BackgroundTransparency = 0.7, ZIndex = 32 }, dim)
	K.corner(rays, 260)
	K.gradient(rays, color, P.Ink, 0).Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(360, 300), BackgroundTransparency = 1, ZIndex = 33 }, dim)
	if model then
		local vf = viewport(holder, model, dist or 10, true)
		vf.ZIndex = 33
	end
	local t = K.text(dim, { Text = title, Font = K.font, TextColor3 = color, TextStrokeTransparency = 0, TextStrokeColor3 = P.Navy, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.fromOffset(700, 70), ZIndex = 34 })
	K.text(dim, { Text = sub, Font = K.font, TextColor3 = WHITE, TextStrokeTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromOffset(700, 34), ZIndex = 34 })
	local s = new("UIScale", { Scale = 0.3 }, holder)
	K.tween(s, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	local ts = new("UIScale", { Scale = 2 }, t)
	K.tween(ts, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	self.flash.BackgroundTransparency = 0.2
	K.tween(self.flash, 0.6, { BackgroundTransparency = 1 })
	local spin = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		spin = spin + dt * 30
		rays.Rotation = spin
	end)
	task.delay(3.2, function()
		conn:Disconnect()
		K.tween(dim, 0.3, { BackgroundTransparency = 1 })
		task.delay(0.3, function() dim:Destroy() end)
	end)
end

function UI:hatch(eggId, pets, onReveal)
	local egg = Util.EggById[eggId]
	local dim = new("Frame", { BackgroundColor3 = P.Ink, BackgroundTransparency = 0.25, Size = UDim2.fromScale(1, 1), ZIndex = 32 }, self.gui)
	local row = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(#pets * 230, 300), BackgroundTransparency = 1, ZIndex = 33 }, dim)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 20) }, row)
	local eggs = {}
	for i = 1, #pets do
		local slot = new("Frame", { Size = UDim2.fromOffset(210, 290), BackgroundTransparency = 1, ZIndex = 33, LayoutOrder = i }, row)
		local e = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(130, 166), BackgroundColor3 = egg.currency == "gems" and P.Magenta or WHITE, ZIndex = 33 }, slot)
		K.corner(e, 80)
		K.stroke(e, P.Navy, 4)
		K.gradient(e, WHITE, e.BackgroundColor3:Lerp(P.Sky, 0.3), 90)
		eggs[i] = { slot = slot, egg = e }
	end
	task.spawn(function()
		for k = 1, 10 do
			for _, e in ipairs(eggs) do e.egg.Rotation = (k % 2 == 0 and 1 or -1) * (6 + k) end
			task.wait(0.11)
		end
		self.flash.BackgroundTransparency = 0
		K.tween(self.flash, 0.5, { BackgroundTransparency = 1 })
		if onReveal then onReveal() end
		for i, e in ipairs(eggs) do
			e.egg:Destroy()
			local p = pets[i]
			local def = Util.PetById[p.id]
			local color = Util.rarityColor(def.rarity)
			local holder = new("Frame", { Size = UDim2.fromOffset(210, 200), BackgroundTransparency = 1, ZIndex = 33 }, e.slot)
			local vf = viewport(holder, PetBuilder.build(p.id, p.shiny), 6, true)
			vf.ZIndex = 33
			local s = new("UIScale", { Scale = 0.2 }, holder)
			K.tween(s, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			K.text(e.slot, { Text = (p.shiny and "SHINY " or "") .. def.name, Font = K.font, TextColor3 = WHITE, TextStrokeTransparency = 0, TextStrokeColor3 = P.Navy, Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, 204), ZIndex = 34 })
			K.text(e.slot, { Text = def.rarity:upper(), Font = K.font, TextColor3 = color, TextStrokeTransparency = 0, TextStrokeColor3 = P.Navy, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 238), ZIndex = 34 })
			task.wait(0.15)
		end
		task.wait(2.4)
		K.tween(dim, 0.3, { BackgroundTransparency = 1 })
		task.delay(0.3, function() dim:Destroy() end)
	end)
end

function UI:reward(title, coins, gems, text)
	local parts = {}
	if coins and coins > 0 then table.insert(parts, "$ " .. Util.short(coins)) end
	if gems and gems > 0 then table.insert(parts, "◆ " .. gems) end
	if text then table.insert(parts, text) end
	self:toast(title .. "  " .. table.concat(parts, "  "), P.Mint)
end

function UI:raceHud(m)
	if not m then
		self.race.Visible = false
		return
	end
	self.race.Visible = true
	if m.state == "lobby" then
		self.raceMain.Text = "Race starting in " .. math.ceil(m.timeLeft or 0)
		self.raceSub.Text = m.racers .. " racer" .. (m.racers == 1 and "" or "s") .. " ready. Fly through every ring in order!"
	elseif m.count then
		self.big.Visible = true
		self.big.Text = tostring(m.count)
		self.raceMain.Text = "Get ready..."
	elseif m.go then
		self.big.Text = "GO!"
		task.delay(0.8, function() self.big.Visible = false end)
	end
	if m.state == "racing" then
		self.raceMain.Text = string.format("Ring %d/%d   ·   %.1f s", m.ring, m.rings, m.elapsed)
		self.raceSub.Text = string.format("Position %d of %d", m.place, m.racers)
	end
end

function UI:raceEnd(m)
	self.race.Visible = false
	if m.left then return end
	if m.dnf then
		self:banner("Out of time!", "Place " .. m.place .. " of " .. m.racers, P.Red)
		return
	end
	self:banner(m.place == 1 and "VICTORY!" or ("Place " .. m.place), string.format("%.2f s%s   ·   $ %s  ◆ %d", m.time, m.newBest and "  NEW BEST" or "", Util.short(m.coins), m.gems), m.place == 1 and P.Gold or P.Sky)
end

function UI:animate(dt)
	local S = self.ctx.state()
	for _, s in ipairs(spinners) do
		if s.model.Parent then s.model:PivotTo(s.base * CFrame.Angles(0, os.clock() * 0.8, 0)) end
	end
	if not S then return end
	local k = 1 - math.exp(-dt * 10)
	for key, label in pairs({ wp = self.powerText, coins = self.coinText, gems = self.gemText }) do
		local target = S[key] or 0
		local cur = self.shown[key]
		cur = cur + (target - cur) * k
		if math.abs(target - cur) < 0.5 then cur = target end
		self.shown[key] = cur
		label.Text = key == "wp" and Util.commas(cur) or Util.short(cur)
	end
	self.rebirthText.Text = tostring(S.rebirths)
end

function UI:render(S)
	local wing = Util.WingById[S.equippedWing]
	self.wingText.Text = wing.name
	self.wingText.TextColor3 = wing.rarity == "Secret" and Color3.fromHex("8AFCFF") or Util.rarityColor(wing.rarity)
	local world = Util.WorldById[S.world]
	self.infoText.Text = world.name .. "  ·  " .. (self.ctx.flying() and "Flying" or (S.canFly and "Can fly" or "Grounded"))
	self.multText.Text = "x" .. Util.short(math.floor(S.mult * 10) / 10) .. " power"
	self.padChip.Visible = (S.padMult or 1) > 1
	self.padText.Text = "Pad x" .. (S.padMult or 1)
	self.boostChip.Visible = (S.boostLeft or 0) > 0
	self.boostText.Text = "2x boost " .. Util.time(S.boostLeft or 0)
	self.flyBtn.holder.Visible = S.canFly
	self.flyBtn.set(self.ctx.flying() and "LAND  (F)" or "FLY  (F)")
	self.upDown.Visible = self.ctx.flying() and self.mobile
	local q = S.quests[1]
	self.questTracker.Visible = q ~= nil
	if q then
		self.questTitle.Text = q.text
		self.questFill.Size = UDim2.fromScale(math.clamp(q.progress / q.target, 0, 1), 1)
	end
	local claimable = false
	for _, qq in ipairs(S.quests) do if qq.progress >= qq.target then claimable = true end end
	self.badges.quests.Visible = claimable
	self.badges.daily.Visible = S.daily.ready
	self.badges.rebirth.Visible = S.wp >= S.rebirthCost
	if self.open and self.open ~= "egg" and self.open ~= "leaders" then self:refreshPanel() end
end

function UI:tutorial(step, S)
	local text
	if step == 0 then
		text = "Tap +1 TRAIN to grow your wings!"
	elseif step == 1 then
		text = S.canFly and "Feather Wings unlocked! Press FLY (F)" or ("Reach 100 Wing Power for Feather Wings (" .. Util.short(S.wp) .. "/100)")
	elseif step == 2 then
		text = "Press FLY (F) and soar! Space to go up, Q to go down"
	elseif step == 3 then
		text = "Collect glowing feathers and buy Upgrades with coins"
	end
	self.tip.Visible = text ~= nil
	if text and self.tipText.Text ~= text then
		self.tipText.Text = text
		self.tipScale.Scale = 0.7
		K.tween(self.tipScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

return UI
