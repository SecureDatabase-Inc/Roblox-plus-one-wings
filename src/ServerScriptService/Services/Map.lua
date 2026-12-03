local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Wings").Config)
local Util = require(ReplicatedStorage.Wings.Util)
local WingBuilder = require(ReplicatedStorage.Wings.WingBuilder)

local Map = { feathers = {}, rings = {}, pads = {}, eggs = {}, stations = {}, portals = {}, raceStart = {} }
local M = Enum.Material

local seed = 4711
local function rnd(a, b)
	seed = (seed * 1103515245 + 12345) % 2147483648
	local r = seed / 2147483648
	if a then return a + (b - a) * r end
	return r
end

local function col(h) return typeof(h) == "Color3" and h or Color3.fromHex(h) end

local function part(parent, size, cf, color, material, shape, collide)
	local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = col(color)
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "Ball" then p.Shape = Enum.PartType.Ball end
	if shape == "Cylinder" then p.Shape = Enum.PartType.Cylinder end
	if collide == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
	p.Parent = parent
	return p
end
Map.part = part

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function vcyl(parent, base, radius, height, color, material, collide)
	return part(parent, Vector3.new(height, radius * 2, radius * 2), CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), color, material, "Cylinder", collide)
end

local function label(parent, pos, text, color, size, maxDist)
	local a = part(parent, Vector3.new(1, 1, 1), pos, "FFFFFF", nil, nil, false)
	a.Transparency = 1
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(size or 14, (size or 14) * 0.22)
	g.MaxDistance = maxDist or 220
	g.LightInfluence = 0
	g.Parent = a
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = col(color or "FFFFFF")
	t.TextStrokeTransparency = 0.2
	t.TextStrokeColor3 = Config.Palette.Navy
	t.Text = text
	t.Parent = g
	return a, t
end
Map.label = label

local function island(parent, center, radius, w)
	local top = vcyl(parent, center - Vector3.new(0, 4, 0), radius, 4, w.ground, w.key == "frozen" and M.Snow or (w.key == "galaxy" and M.Glass or M.Grass))
	top:SetAttribute("Ground", true)
	vcyl(parent, center - Vector3.new(0, 4.6, 0), radius + 1.2, 0.8, col(w.ground):Lerp(Color3.new(0, 0, 0), 0.25), M.SmoothPlastic, false)
	local depth = radius * 0.9
	for i = 1, 4 do
		local r = radius * (1 - i * 0.2)
		vcyl(parent, center - Vector3.new(0, 4 + depth * i / 4, 0), r, depth / 4 + 0.5, w.rock, w.key == "volcano" and M.Basalt or M.Rock, false)
	end
	for _ = 1, 5 do
		local a = rnd(0, math.pi * 2)
		local rr = rnd(0.2, 0.55) * radius
		part(parent, Vector3.new(1, 1, 1) * rnd(4, 9), center + Vector3.new(math.cos(a) * rr, -depth - rnd(2, 10), math.sin(a) * rr), w.rock, M.Rock, "Ball", false)
	end
	return top
end

local function cloud(parent, pos, scale, color)
	for _ = 1, 5 do
		local p = part(parent, Vector3.new(1, 1, 1) * scale * rnd(0.6, 1.1), pos + Vector3.new(rnd(-1.2, 1.2) * scale, rnd(-0.2, 0.3) * scale, rnd(-0.6, 0.6) * scale), color or "FFFFFF", M.SmoothPlastic, "Ball", false)
		p.Transparency = 0.15
		p.CastShadow = false
	end
end

local function tree(parent, base, w, s)
	s = s or 1
	local k = w.key
	if k == "frozen" then
		vcyl(parent, base, 0.8 * s, 3 * s, "6B4B3A", M.Wood)
		for i = 0, 3 do vcyl(parent, base + Vector3.new(0, (2.5 + i * 2.6) * s, 0), (4.5 - i) * s, 2.4 * s, i % 2 == 0 and "D9F2FF" or "9FD3EE", M.Snow, i == 0) end
	elseif k == "golden" then
		vcyl(parent, base, 0.7 * s, 9 * s, "C98A0B", M.Metal)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			part(parent, Vector3.new(1.2, 0.3, 6) * s, CFrame.new(base + Vector3.new(0, 9 * s, 0)) * CFrame.Angles(0, a, 0) * CFrame.Angles(-0.4, 0, 0) * CFrame.new(0, 0, -3 * s), "F2C94C", M.Foil, nil, false)
		end
	elseif k == "volcano" then
		part(parent, Vector3.new(3, 5, 3) * s, CFrame.new(base + Vector3.new(0, 2.5 * s, 0)) * CFrame.Angles(0, rnd(0, 3), 0.2), "2A1F1D", M.Basalt, nil)
		part(parent, Vector3.new(0.6, 4, 0.6) * s, base + Vector3.new(0.5, 3, 0) * s, "FF6A1A", M.Neon, nil, false)
	elseif k == "shadow" then
		part(parent, Vector3.new(1.6, 10, 1.6) * s, CFrame.new(base + Vector3.new(0, 5 * s, 0)) * CFrame.Angles(0, rnd(0, 3), rnd(-0.2, 0.2)), "9B6BFF", M.Glass, nil).Transparency = 0.2
	elseif k == "celestial" then
		vcyl(parent, base, 1.2 * s, 12 * s, "FFFBEA", M.Marble)
		vcyl(parent, base + Vector3.new(0, 12 * s, 0), 1.8 * s, 1 * s, "F2B51D", M.Foil)
	elseif k == "galaxy" then
		part(parent, Vector3.new(2, 7, 2) * s, CFrame.new(base + Vector3.new(0, 3.5 * s, 0)) * CFrame.Angles(0.3, rnd(0, 3), 0.2), "FF7AE5", M.Neon, nil).Transparency = 0.15
	else
		vcyl(parent, base, 0.9 * s, 5 * s, "7A5233", M.Wood)
		local leaf = k == "valley" and "3E9E46" or "4FB84A"
		part(parent, Vector3.new(7, 6, 7) * s, base + Vector3.new(0, 7 * s, 0), leaf, M.Grass, "Ball")
		part(parent, Vector3.new(4.5, 4, 4.5) * s, base + Vector3.new(1.8, 9.2, 0.8) * s, col(leaf):Lerp(Color3.new(1, 1, 1), 0.15), M.Grass, "Ball", false)
	end
end

local function ring(parent, center, look, radius, color, thickness)
	local cf = CFrame.lookAt(center, center + look)
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		local p = part(parent, Vector3.new(thickness, radius * 2 * math.pi / 18 + 0.4, thickness), cf * CFrame.Angles(0, 0, a) * CFrame.new(radius, 0, 0), color, M.Neon, nil, false)
		p.CastShadow = false
	end
end

local function landmark(parent, w, o)
	local k = w.key
	local at = o + Vector3.new(0, 0, -70)
	if k == "spawn" then
		vcyl(parent, at, 8, 30, "F4FAFF", M.Marble)
		vcyl(parent, at + Vector3.new(0, 30, 0), 10, 2, "3FB0FF", M.SmoothPlastic)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			part(parent, Vector3.new(2.5, 16, 0.6), CFrame.new(at + Vector3.new(0, 40, 0)) * CFrame.Angles(0, a, 0) * CFrame.Angles(0.35, 0, 0) * CFrame.new(0, 6, -3), i % 2 == 0 and "FFFFFF" or "BFE3FF", M.SmoothPlastic)
		end
		part(parent, Vector3.new(4, 4, 4), at + Vector3.new(0, 50, 0), "F2B51D", M.Neon, "Ball", false)
	elseif k == "valley" then
		for i = 0, 2 do vcyl(parent, at + Vector3.new(i * 14 - 14, 0, 0), 5 - i, 14 + i * 6, "3E9E46", M.Grass) end
		part(parent, Vector3.new(14, 40, 4), at + Vector3.new(30, 20, 10), "BFE3FF", M.Glass, nil, false).Transparency = 0.4
	elseif k == "golden" then
		for _, x in ipairs({ -18, 18 }) do
			vcyl(parent, at + Vector3.new(x, 0, 0), 6, 34, "F2C94C", M.Foil)
			part(parent, Vector3.new(10, 8, 10), CFrame.new(at + Vector3.new(x, 38, 0)) * CFrame.Angles(0, math.pi / 4, 0), "D6337A", M.SmoothPlastic, "Wedge")
		end
		part(parent, Vector3.new(30, 22, 14), at + Vector3.new(0, 11, 0), "FFE08A", M.Marble)
		part(parent, Vector3.new(10, 14, 1), at + Vector3.new(0, 7, 7.2), "8A5A1E", M.Wood)
	elseif k == "frozen" then
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			local h = rnd(20, 44)
			part(parent, Vector3.new(5, h, 5), CFrame.new(at + Vector3.new(math.cos(a) * 14, h / 2, math.sin(a) * 14)) * CFrame.Angles(rnd(-0.2, 0.2), a, rnd(-0.2, 0.2)), "A9E8FF", M.Glass).Transparency = 0.2
		end
	elseif k == "volcano" then
		for i = 0, 5 do vcyl(parent, at + Vector3.new(0, i * 7, 0), 30 - i * 4.5, 7, "3A2B28", M.Basalt) end
		vcyl(parent, at + Vector3.new(0, 41, 0), 4, 1, "FF6A1A", M.Neon, false)
		part(parent, Vector3.new(3, 42, 3), CFrame.new(at + Vector3.new(14, 20, 12)) * CFrame.Angles(0.5, 0, 0.3), "FF6A1A", M.Neon, nil, false)
	elseif k == "shadow" then
		for i = 0, 3 do
			part(parent, Vector3.new(6, 36 + i * 6, 6), at + Vector3.new(i * 16 - 24, 18 + i * 3, 0), "17132A", M.Slate)
			part(parent, Vector3.new(2, 2, 2), at + Vector3.new(i * 16 - 24, 38 + i * 6, -3.2), "9B6BFF", M.Neon, "Ball", false)
		end
	elseif k == "celestial" then
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			vcyl(parent, at + Vector3.new(math.cos(a) * 22, 0, math.sin(a) * 22), 2, 26, "FFFBEA", M.Marble)
		end
		vcyl(parent, at + Vector3.new(0, 26, 0), 26, 2, "FFF3C4", M.Marble)
		part(parent, Vector3.new(8, 8, 8), at + Vector3.new(0, 34, 0), "FFD34D", M.Neon, "Ball", false)
	elseif k == "galaxy" then
		for i, c in ipairs({ "FF7AE5", "7A5CFF", "2DE2E6" }) do
			local p = at + Vector3.new(i * 28 - 56, 40 + i * 10, 0)
			part(parent, Vector3.new(16, 16, 16) * (0.6 + i * 0.2), p, c, M.SmoothPlastic, "Ball", false)
			ring(parent, p, Vector3.new(0.3, 1, 0.2), 14 + i * 3, "FFFFFF", 0.6)
		end
	end
end

local FEATHER = Color3.fromHex("FFFFFF")
local function featherSpot(parent, w, pos)
	local id = #Map.feathers + 1
	local p = part(parent, Vector3.new(0.6, 2.6, 1.2), CFrame.new(pos + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, 0.4), FEATHER, M.Neon, nil, false)
	p.Name = "Feather"
	p:SetAttribute("FeatherId", id)
	p:SetAttribute("World", w.id)
	Map.feathers[id] = { id = id, world = w.id, pos = p.Position }
end

local function station(parent, kind, pos, text, color)
	local base = vcyl(parent, pos, 6, 1.2, color, M.SmoothPlastic)
	base:SetAttribute("Ground", true)
	ring(parent, pos + Vector3.new(0, 1.4, 0), Vector3.new(0, 1, 0), 6.4, color, 0.5)
	local marker = part(parent, Vector3.new(1, 1, 1), pos + Vector3.new(0, 3, 0), "FFFFFF", nil, nil, false)
	marker.Transparency = 1
	marker.Name = "Station"
	marker:SetAttribute("Station", kind)
	label(parent, pos + Vector3.new(0, 9, 0), text, "FFFFFF", 12, 160)
	table.insert(Map.stations, { kind = kind, pos = pos, world = 1 })
	return base
end

local function buildWorld(root, w)
	local o = w.origin
	local f = folder(w.key, root)
	island(f, o, 110, w)
	local sats = {}
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + rnd(-0.2, 0.2)
		local r = rnd(150, 230)
		local c = o + Vector3.new(math.cos(a) * r, rnd(-30, 80), math.sin(a) * r)
		island(f, c, rnd(22, 40), w)
		table.insert(sats, c)
		for _ = 1, 2 do tree(f, c + Vector3.new(rnd(-12, 12), 0, rnd(-12, 12)), w, rnd(0.7, 1.1)) end
	end
	for k = 1, 2 do
		for i = 1, 7 do
			local t = i / 8
			local p = o:Lerp(sats[k], t) + Vector3.new(0, math.sin(t * math.pi) * 6, 0)
			local st = vcyl(f, p - Vector3.new(0, 1, 0), 4, 1.5, w.ground, M.Grass)
			st:SetAttribute("Ground", true)
		end
	end
	for _ = 1, 26 do
		local a, r = rnd(0, math.pi * 2), rnd(45, 102)
		tree(f, o + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), w, rnd(0.8, 1.3))
	end
	for _ = 1, 14 do
		local a, r = rnd(0, math.pi * 2), rnd(130, 360)
		cloud(f, o + Vector3.new(math.cos(a) * r, rnd(-70, 60), math.sin(a) * r), rnd(6, 14), w.key == "shadow" and "6B5BA8" or (w.key == "volcano" and "6B5A55" or (w.key == "galaxy" and "3B2E7A" or "FFFFFF")))
	end
	landmark(f, w, o)
	local pad = vcyl(f, o + Vector3.new(30, 0, 25), 12, 1, w.accent, M.Neon)
	pad.Transparency = 0.2
	pad:SetAttribute("Pad", w.pad)
	pad:SetAttribute("Ground", true)
	ring(f, o + Vector3.new(30, 1.2, 25), Vector3.new(0, 1, 0), 12.5, "FFFFFF", 0.6)
	label(f, o + Vector3.new(30, 10, 25), "Training Pad  x" .. w.pad, "FFFFFF", 14)
	table.insert(Map.pads, { world = w.id, pos = o + Vector3.new(30, 0, 25), radius = 12.5, mult = w.pad })
	for _, e in ipairs(Config.Eggs) do
		if e.world == w.id then
			local idx = #Map.eggs
			local ep = o + Vector3.new(-30 - (e.currency == "gems" and 18 or 0), 0, 25)
			vcyl(f, ep, 5, 2, "FFFFFF", M.Marble)
			local egg = part(f, Vector3.new(5, 6.5, 5), ep + Vector3.new(0, 5.5, 0), e.currency == "gems" and "D6337A" or w.accent, M.SmoothPlastic, "Ball")
			egg.Name = "Egg"
			egg:SetAttribute("Egg", e.id)
			label(f, ep + Vector3.new(0, 12, 0), e.name .. "  " .. Util.short(e.cost) .. (e.currency == "gems" and " gems" or " coins"), "FFFFFF", 14)
			table.insert(Map.eggs, { id = e.id, world = w.id, pos = ep })
			_ = idx
		end
	end
	local spots = {}
	for _ = 1, 10 do
		local a, r = rnd(0, math.pi * 2), rnd(20, 100)
		table.insert(spots, o + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
	end
	for _, c in ipairs(sats) do
		table.insert(spots, c + Vector3.new(rnd(-8, 8), 0, rnd(-8, 8)))
		table.insert(spots, c + Vector3.new(0, 30, 0))
	end
	for i = 1, Config.Feathers.perWorld - #spots do
		local a = i * 1.3
		table.insert(spots, o + Vector3.new(math.cos(a) * 60, -60 - i * 6, math.sin(a) * 60))
	end
	local ff = folder("Feathers", f)
	for i = 1, Config.Feathers.perWorld do featherSpot(ff, w, spots[i]) end
	local start = o + Vector3.new(0, 0, 80)
	part(f, Vector3.new(2, 18, 2), start + Vector3.new(-10, 9, 0), w.accent, M.Neon)
	part(f, Vector3.new(2, 18, 2), start + Vector3.new(10, 9, 0), w.accent, M.Neon)
	part(f, Vector3.new(22, 3, 2), start + Vector3.new(0, 18, 0), "10224A", M.SmoothPlastic)
	local gate = vcyl(f, start, 8, 0.6, "FFFFFF", M.Neon)
	gate.Transparency = 0.3
	gate:SetAttribute("RaceGate", w.id)
	gate:SetAttribute("Ground", true)
	label(f, start + Vector3.new(0, 23, 0), "Sky Race: stand here to join", "FFFFFF", 16)
	Map.raceStart[w.id] = start
	local rings = {}
	local rf = folder("RaceRings", f)
	for i = 1, Config.Race.rings do
		local a = (i - 1) / Config.Race.rings * math.pi * 2 + math.pi / 2
		local r = 170 + (i % 2) * 40
		local p = o + Vector3.new(math.cos(a) * r, 40 + math.sin(i * 1.7) * 30, math.sin(a) * r)
		rings[i] = p
	end
	for i, p in ipairs(rings) do
		local nextP = rings[i % #rings + 1]
		ring(rf, p, (nextP - p).Unit, Config.Race.ringRadius, i == #rings and "F2B51D" or w.accent, 1.2)
		label(rf, p + Vector3.new(0, Config.Race.ringRadius + 6, 0), tostring(i), "FFFFFF", 8, 400)
	end
	Map.rings[w.id] = rings
	if w.id ~= 1 then
		local pp = o + Vector3.new(0, 0, 60)
		ring(f, pp + Vector3.new(0, 9, 0), Vector3.new(0, 0, 1), 8, "3FB0FF", 1)
		local disc = part(f, Vector3.new(0.5, 15, 15), CFrame.new(pp + Vector3.new(0, 9, 0)) * CFrame.Angles(0, math.pi / 2, 0), "BFE3FF", M.Neon, "Cylinder", false)
		disc.Transparency = 0.5
		disc:SetAttribute("Portal", 1)
		label(f, pp + Vector3.new(0, 21, 0), "Back to Sky Haven", "FFFFFF", 14)
		table.insert(Map.portals, { target = 1, pos = pp + Vector3.new(0, 9, 0), world = w.id })
	end
	local spawnPos = o + Vector3.new(0, 1, 40)
	return f, spawnPos
end

local function board(parent, pos, title, key)
	local b = part(parent, Vector3.new(22, 26, 1.5), CFrame.new(pos + Vector3.new(0, 13, 0)) * CFrame.Angles(0, math.pi, 0), "10224A", M.SmoothPlastic)
	b.Name = "Board"
	b:SetAttribute("Board", key)
	vcyl(parent, pos, 1, 0.1, "FFFFFF", nil, false).Transparency = 1
	local g = Instance.new("SurfaceGui")
	g.Name = "BoardGui"
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 24
	g.LightInfluence = 0
	g.Parent = b
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.Size = UDim2.new(1, 0, 0.14, 0)
	t.BackgroundColor3 = Config.Palette.SkyDeep
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = title
	t.Parent = g
	local list = Instance.new("TextLabel")
	list.Name = "List"
	list.Position = UDim2.fromScale(0.04, 0.16)
	list.Size = UDim2.fromScale(0.92, 0.82)
	list.BackgroundTransparency = 1
	list.TextColor3 = Color3.new(1, 1, 1)
	list.Font = Enum.Font.GothamBold
	list.TextSize = 40
	list.TextXAlignment = Enum.TextXAlignment.Left
	list.TextYAlignment = Enum.TextYAlignment.Top
	list.Text = "Loading..."
	list.Parent = g
	return b
end

local function buildSpawnExtras(f, w)
	local o = w.origin
	board(f, o + Vector3.new(-40, 0, -40), "Top Wing Power", "power")
	board(f, o + Vector3.new(-14, 0, -48), "Most Rebirths", "rebirths")
	board(f, o + Vector3.new(12, 0, -48), "Fastest Sky Race", "race")
	station(f, "shop", o + Vector3.new(60, 0, -10), "Shop", "D6337A")
	station(f, "upgrades", o + Vector3.new(60, 0, 15), "Upgrades", "2BD99F")
	station(f, "rebirth", o + Vector3.new(-60, 0, -10), "Rebirth Altar", "A855F7")
	station(f, "daily", o + Vector3.new(-60, 0, 15), "Daily Rewards", "F2B51D")
	station(f, "worlds", o + Vector3.new(0, 0, 100), "World Portals", "3FB0FF")
	local gal = folder("WingGallery", f)
	for i, wing in ipairs(Config.Wings) do
		local a = math.rad(200 + (i - 1) * (140 / (#Config.Wings - 1)))
		local p = o + Vector3.new(math.cos(a) * 92, 0, math.sin(a) * 92 + 10)
		vcyl(gal, p, 3.2, 3, "F4FAFF", M.Marble)
		local look = CFrame.lookAt(p + Vector3.new(0, 7, 0), Vector3.new(o.X, p.Y + 7, o.Z)) * CFrame.Angles(0, math.pi, 0)
		local model = WingBuilder.build(wing.id, look)
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then d.Anchored = true end
		end
		model.Parent = gal
		label(gal, p + Vector3.new(0, 13 + wing.size * 2, 0), wing.name, Util.rarityColor(wing.rarity):ToHex(), 12, 120)
	end
	for i = 2, #Config.Worlds do
		local wd = Config.Worlds[i]
		local a = (i - 2) / (#Config.Worlds - 1) * math.pi - math.pi
		local pp = o + Vector3.new(math.cos(a) * 26, 9, 100 + math.sin(a) * -18)
		ring(f, pp, Vector3.new(0, 0, 1), 6, wd.accent, 0.8)
		local disc = part(f, Vector3.new(0.4, 11.5, 11.5), CFrame.new(pp) * CFrame.Angles(0, math.pi / 2, 0), wd.accent, M.Neon, "Cylinder", false)
		disc.Transparency = 0.55
		disc:SetAttribute("Portal", wd.id)
		label(f, pp + Vector3.new(0, 10, 0), wd.name, "FFFFFF", 10, 140)
		table.insert(Map.portals, { target = wd.id, pos = pp, world = 1 })
	end
end

function Map.build()
	local root = folder("Map", Workspace)
	local spawns = {}
	for _, w in ipairs(Config.Worlds) do
		local f, sp = buildWorld(root, w)
		spawns[w.id] = sp
		if w.id == 1 then buildSpawnExtras(f, w) end
		task.wait()
	end
	Map.spawns = spawns
	local s = Instance.new("SpawnLocation")
	s.Anchored = true
	s.Size = Vector3.new(12, 1, 12)
	s.CFrame = CFrame.new(spawns[1] - Vector3.new(0, 1, 0))
	s.Transparency = 1
	s.CanCollide = false
	s.Duration = 0
	s.Parent = root
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then n = n + 1 end
	end
	Map.partCount = n
	return root
end

return Map
