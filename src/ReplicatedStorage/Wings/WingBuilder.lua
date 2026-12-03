local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)

local B = {}

local function part(parent, name, size, cf, color, material, shape)
	local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "Ball" then p.Shape = Enum.PartType.Ball end
	if shape == "Cylinder" then p.Shape = Enum.PartType.Cylinder end
	p.Parent = parent
	return p
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function col(h) return Color3.fromHex(h) end

local function half(model, hinge, wing, s, stage)
	local size = wing.size
	local main, tip, glow = col(wing.colors[1]), col(wing.colors[2]), col(wing.colors[3])
	local style = wing.style
	local at = hinge.CFrame
	local count = math.clamp(5 + math.floor(stage / 2), 5, 12)
	local neon = Config.RarityIndex[wing.rarity] >= 5
	local function place(name, sizeV, localCf, color, material, shape)
		local p = part(model, name, sizeV, at * localCf, color, material, shape)
		weld(hinge, p)
		return p
	end
	if style == "bat" then
		local fingers = 4
		local prev
		for i = 1, fingers do
			local a = math.rad(55 - (i - 1) * 32)
			local len = (2.2 + i * 0.25) * size
			local dir = CFrame.Angles(0, 0, s * (math.pi / 2 - a))
			local bone = place("Bone", Vector3.new(0.18 * size, len, 0.18 * size), CFrame.new(s * 0.3 * size, 0, 0) * dir * CFrame.new(0, len / 2, 0), tip, Enum.Material.SmoothPlastic)
			if prev then
				local mid = (bone.CFrame.Position + prev.CFrame.Position) / 2
				local span = (bone.CFrame.Position - prev.CFrame.Position).Magnitude
				local m = part(model, "Membrane", Vector3.new(span + 0.2, len * 0.9, 0.06), CFrame.lookAt(mid, mid + at.LookVector) , main, Enum.Material.Fabric)
				m.Transparency = 0.08
				weld(hinge, m)
			end
			if neon then
				local edge = place("Edge", Vector3.new(0.08, len * 0.95, 0.08), CFrame.new(s * 0.3 * size, 0, -0.06) * dir * CFrame.new(0, len / 2, 0), glow, Enum.Material.Neon)
				edge.Transparency = 0.1
			end
			prev = bone
		end
		return
	end
	for i = 1, count do
		local t = (i - 1) / math.max(count - 1, 1)
		local ang = math.rad(70 - t * 115)
		local len = (1.4 + 1.6 * math.sin(math.pi * (0.25 + 0.6 * t))) * size
		local width = (style == "swift" and 0.32 or 0.46) * size
		local sweep = style == "swift" and math.rad(24) or 0
		local base = CFrame.new(s * (0.25 + t * 1.05) * size, (0.35 - t * 0.5) * size, 0)
		local rot = CFrame.Angles(0, s * sweep, s * (math.pi / 2 - ang))
		local color = main:Lerp(tip, t)
		if style == "crystal" then
			local shard = place("Shard", Vector3.new(0.12 * size, len, width * 1.1), base * rot * CFrame.new(0, len / 2, 0), color, Enum.Material.Glass, "Wedge")
			shard.Transparency = 0.25
		elseif style == "galaxy" then
			place("Feather", Vector3.new(width, len, 0.12 * size), base * rot * CFrame.new(0, len / 2, 0), color, Enum.Material.Glass)
			if i % 2 == 0 then
				place("Star", Vector3.new(0.18, 0.18, 0.18) * size, base * rot * CFrame.new(0, len * 0.8, -0.08), glow, Enum.Material.Neon, "Ball")
			end
		else
			local mat = (style == "flame") and Enum.Material.Neon or Enum.Material.SmoothPlastic
			place("Feather", Vector3.new(width, len, 0.12 * size), base * rot * CFrame.new(0, len / 2, 0), color, mat)
			local tipLen = len * 0.32
			place("Tip", Vector3.new(width * 0.9, tipLen, 0.13 * size), base * rot * CFrame.new(0, len - tipLen / 2, -0.01), tip:Lerp(glow, 0.4), mat)
		end
	end
	for i = 1, 3 do
		local t = (i - 1) / 2
		local len = (0.9 + t * 0.3) * size
		local base = CFrame.new(s * (0.3 + t * 0.4) * size, 0.45 * size, -0.08)
		place("Covert", Vector3.new(0.5 * size, len, 0.14 * size), base * CFrame.Angles(0, 0, s * math.rad(30 + t * 25)) * CFrame.new(0, len / 2, 0), main:Lerp(glow, 0.3), Enum.Material.SmoothPlastic)
	end
end

function B.build(wingId, origin)
	local wing = Util.WingById[wingId] or Util.WingById[1]
	origin = origin or CFrame.new()
	local stage = wing.id
	local model = Instance.new("Model")
	model.Name = "Wings"
	model:SetAttribute("WingId", wing.id)
	if wing.rainbow then model:SetAttribute("Rainbow", true) end
	local root = part(model, "Root", Vector3.new(0.3, 0.3, 0.3), origin, Color3.new(1, 1, 1))
	root.Transparency = 1
	model.PrimaryPart = root
	for _, s in ipairs({ -1, 1 }) do
		local side = s < 0 and "Left" or "Right"
		local hingeCf = origin * CFrame.new(s * 0.35, 0.2, 0.15)
		local hinge = part(model, side .. "Hinge", Vector3.new(0.2, 0.2, 0.2), hingeCf, Color3.new(1, 1, 1))
		hinge.Transparency = 1
		local motor = Instance.new("Motor6D")
		motor.Name = side .. "Motor"
		motor.Part0 = root
		motor.Part1 = hinge
		motor.C0 = CFrame.new(s * 0.35, 0.2, 0.15)
		motor.C1 = CFrame.new()
		motor.Parent = root
		half(model, hinge, wing, s, stage)
	end
	local rarity = Config.RarityIndex[wing.rarity]
	if rarity >= 4 then
		local light = Instance.new("PointLight")
		light.Color = col(wing.colors[3])
		light.Range = 10 + rarity * 2
		light.Brightness = 1.2
		light.Parent = root
	end
	if rarity >= 5 then
		local e = Instance.new("ParticleEmitter")
		e.Name = "Sparkle"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(col(wing.colors[3]))
		e.Size = NumberSequence.new(0.25)
		e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Rate = 6 + rarity
		e.Speed = NumberRange.new(0.5, 1.5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.LightEmission = 1
		e.Parent = root
	end
	if wing.style == "flame" then
		local fire = Instance.new("ParticleEmitter")
		fire.Name = "Embers"
		fire.Texture = "rbxasset://textures/particles/fire_main.dds"
		fire.Color = ColorSequence.new(col(wing.colors[1]), col(wing.colors[2]))
		fire.Size = NumberSequence.new(0.6, 0)
		fire.Lifetime = NumberRange.new(0.4, 0.8)
		fire.Rate = 18
		fire.Speed = NumberRange.new(1, 3)
		fire.LightEmission = 1
		fire.Acceleration = Vector3.new(0, 6, 0)
		fire.Parent = root
	end
	if wing.style == "angel" then
		local center = origin * CFrame.new(0, 2.75, 0.45)
		for i = 0, 11 do
			local a0 = i / 12 * math.pi * 2
			local seg = part(model, "Halo", Vector3.new(0.36, 0.1, 0.1), center * CFrame.Angles(0, a0, 0) * CFrame.new(0, 0, -0.6) , col(wing.colors[2]), Enum.Material.Neon)
			weld(root, seg)
		end
	end
	return model
end

return B
