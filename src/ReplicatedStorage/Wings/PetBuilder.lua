local Util = require(script.Parent.Util)

local B = {}

local function part(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end

function B.build(petId, shiny)
	local pet = Util.PetById[petId] or Util.PetById[1]
	local m = Instance.new("Model")
	m.Name = pet.name
	local c = Color3.fromHex(pet.color)
	local dark = c:Lerp(Color3.new(0, 0, 0), 0.45)
	local light = c:Lerp(Color3.new(1, 1, 1), 0.5)
	local ball, block = Enum.PartType.Ball, Enum.PartType.Block
	local shape = pet.shape
	local bodySize = (shape == "whale" or shape == "golem" or shape == "dragon") and 2.2 or 1.6
	local body = part(m, Vector3.new(bodySize, bodySize, bodySize), CFrame.new(), c, Enum.Material.SmoothPlastic, (shape == "golem") and block or ball)
	m.PrimaryPart = body
	local face = CFrame.new(0, bodySize * 0.12, -bodySize * 0.42)
	for _, x in ipairs({ -0.28, 0.28 }) do
		part(m, Vector3.new(0.32, 0.32, 0.32) * (bodySize / 1.6), face * CFrame.new(x * bodySize / 1.6, 0, 0), Color3.fromHex("10224A"), Enum.Material.SmoothPlastic, ball)
		part(m, Vector3.new(0.1, 0.1, 0.1), face * CFrame.new(x * bodySize / 1.6 + 0.05, 0.07, -0.14), Color3.new(1, 1, 1), Enum.Material.Neon, ball)
	end
	local function pair(size, cf, color, mat, sh)
		part(m, size, cf, color, mat, sh)
		part(m, size, CFrame.new(-cf.Position.X, cf.Position.Y, cf.Position.Z) * (cf - cf.Position):Inverse(), color, mat, sh)
	end
	if shape == "bunny" then
		pair(Vector3.new(0.3, 1.1, 0.3), CFrame.new(0.32, 1.15, 0) * CFrame.Angles(0, 0, -0.15), c, nil, nil)
	elseif shape == "cat" or shape == "fox" or shape == "dog" then
		local earH = shape == "fox" and 0.7 or 0.5
		pair(Vector3.new(0.4, earH, 0.25), CFrame.new(0.45, 0.85, 0) * CFrame.Angles(0, 0, -0.3), shape == "dog" and dark or c, nil, nil)
		part(m, Vector3.new(0.5, 0.35, 0.4), CFrame.new(0, -0.1, -0.75), light, nil, ball)
	elseif shape == "bird" then
		part(m, Vector3.new(0.35, 0.25, 0.5), CFrame.new(0, 0, -0.9), Color3.fromHex("F2A93B"), nil, nil)
		pair(Vector3.new(0.9, 0.15, 0.6), CFrame.new(0.85, 0.1, 0.1) * CFrame.Angles(0, 0, -0.4), light, nil, nil)
	elseif shape == "turtle" then
		part(m, Vector3.new(1.9, 0.9, 1.9), CFrame.new(0, 0.45, 0.1), dark, Enum.Material.SmoothPlastic, ball)
	elseif shape == "seal" then
		pair(Vector3.new(0.6, 0.12, 0.35), CFrame.new(0.75, -0.5, 0) * CFrame.Angles(0, 0, 0.4), dark, nil, nil)
	elseif shape == "slime" then
		body.Transparency = 0.2
		body.Material = Enum.Material.Glass
		part(m, Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 0.95, 0), light, Enum.Material.Neon, ball).Transparency = 0.3
	elseif shape == "bat" or shape == "dragon" then
		pair(Vector3.new(1.3, 0.12, 0.8), CFrame.new(1.1, 0.3, 0.2) * CFrame.Angles(0, 0, -0.5), dark, nil, nil)
		if shape == "dragon" then
			pair(Vector3.new(0.18, 0.6, 0.18), CFrame.new(0.4, 1.2, 0.1) * CFrame.Angles(0, 0, -0.3), Color3.fromHex("FFF1B8"), nil, nil)
		end
	elseif shape == "golem" then
		part(m, Vector3.new(0.8, 0.4, 0.8), CFrame.new(0, 1.3, 0), Color3.fromHex("FF6A1A"), Enum.Material.Neon, nil)
	elseif shape == "whale" then
		part(m, Vector3.new(1.2, 0.2, 0.7), CFrame.new(0, 0.2, 1.3) * CFrame.Angles(0.3, 0, 0), dark, nil, nil)
		body.Material = Enum.Material.Glass
	end
	pair(Vector3.new(0.7, 0.1, 0.45), CFrame.new(bodySize * 0.55, bodySize * 0.25, 0.2) * CFrame.Angles(0, 0.3, -0.5), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, nil)
	if shiny then
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromHex("FFF1B8"))
		e.Size = NumberSequence.new(0.2)
		e.Rate = 6
		e.Lifetime = NumberRange.new(0.5, 1)
		e.Speed = NumberRange.new(0.5, 1)
		e.LightEmission = 1
		e.Parent = body
		m:SetAttribute("Shiny", true)
	end
	return m
end

return B
