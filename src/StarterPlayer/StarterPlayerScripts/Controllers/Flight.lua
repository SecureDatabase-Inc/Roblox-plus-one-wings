local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local W = ReplicatedStorage:WaitForChild("Wings")
local Config = require(W.Config)
local Util = require(W.Util)
local F = Config.Flight

local Flight = { flying = false, vertical = 0, touchVertical = 0, speed = F.baseSpeed }
local player = Players.LocalPlayer
local velocity = Vector3.zero
local attachment, mover, aligner
local onChange

function Flight.onChange(fn) onChange = fn end

local function parts()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return char, hum, root end
end

local function cleanup()
	if mover then mover:Destroy() end
	if aligner then aligner:Destroy() end
	if attachment then attachment:Destroy() end
	mover, aligner, attachment = nil, nil, nil
end

function Flight.stop(silent)
	if not Flight.flying then return end
	Flight.flying = false
	cleanup()
	local _, hum = parts()
	if hum then
		hum.PlatformStand = false
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	if not silent then Flight.send("Fly", false) end
	if onChange then onChange(false) end
end

function Flight.start()
	if Flight.flying then return end
	local _, hum, root = parts()
	if not hum then return end
	Flight.flying = true
	attachment = Instance.new("Attachment")
	attachment.Name = "FlightAttachment"
	attachment.Parent = root
	mover = Instance.new("LinearVelocity")
	mover.Attachment0 = attachment
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	mover.MaxForce = 1e6
	velocity = root.AssemblyLinearVelocity + Vector3.new(0, 18, 0)
	mover.VectorVelocity = velocity
	mover.Parent = root
	aligner = Instance.new("AlignOrientation")
	aligner.Attachment0 = attachment
	aligner.Mode = Enum.OrientationAlignmentMode.OneAttachment
	aligner.Responsiveness = 18
	aligner.MaxTorque = 1e6
	aligner.CFrame = root.CFrame.Rotation
	aligner.Parent = root
	hum.PlatformStand = true
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, t in ipairs(animator:GetPlayingAnimationTracks()) do t:Stop(0.2) end
	end
	Flight.send("Fly", true)
	if onChange then onChange(true) end
end

function Flight.toggle(canFly)
	if Flight.flying then
		Flight.stop()
	elseif canFly then
		Flight.start()
	end
end

local held = {}
local UP = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true }
local DOWN = { [Enum.KeyCode.Q] = true, [Enum.KeyCode.LeftControl] = true, [Enum.KeyCode.ButtonB] = true }
UserInputService.InputBegan:Connect(function(input, processed)
	if processed and input.KeyCode ~= Enum.KeyCode.Space then return end
	if UP[input.KeyCode] or DOWN[input.KeyCode] then held[input.KeyCode] = true end
end)
UserInputService.InputEnded:Connect(function(input)
	held[input.KeyCode] = nil
end)

local function verticalInput()
	local v = Flight.touchVertical
	for k in pairs(held) do
		if UP[k] then v = v + 1 elseif DOWN[k] then v = v - 1 end
	end
	return math.clamp(v, -1, 1)
end

local landRay = RaycastParams.new()
landRay.FilterType = Enum.RaycastFilterType.Exclude

function Flight.update(dt, S)
	local char, hum, root = parts()
	if not Flight.flying then return end
	if not root or not mover or mover.Parent ~= root then
		Flight.stop(true)
		Flight.send("Fly", false)
		return
	end
	local cam = Workspace.CurrentCamera
	local move = hum.MoveDirection
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 1e-3 and flat.Unit or Vector3.new(0, 0, -1)
	local up = verticalInput()
	local forward = move:Dot(flat)
	local dir = move + Vector3.new(0, look.Y * math.max(forward, 0) + up, 0)
	local speed = (S and S.speed) or F.baseSpeed
	Flight.speed = speed
	local target
	if dir.Magnitude > 1e-3 then
		local horiz = Vector3.new(dir.X, 0, dir.Z)
		target = horiz * speed + Vector3.new(0, math.clamp(dir.Y, -1, 1) * math.max(F.verticalSpeed, speed * 0.7), 0)
	else
		target = Vector3.new(0, math.sin(os.clock() * 2) * 1.2, 0)
	end
	local w = S and Util.WorldById[S.world]
	if w then
		local ceiling = w.origin.Y + F.maxHeightAbove - 12
		if root.Position.Y > ceiling and target.Y > 0 then target = Vector3.new(target.X, -4, target.Z) end
	end
	velocity = velocity:Lerp(target, 1 - math.exp(-dt * F.accel))
	mover.VectorVelocity = velocity
	local h = Vector3.new(velocity.X, 0, velocity.Z)
	local facing = h.Magnitude > 2 and h.Unit or flat
	local lean = -math.clamp(h.Magnitude / speed, 0, 1) * 1.05
	local turn = facing:Cross(flat).Y
	aligner.CFrame = CFrame.lookAt(Vector3.zero, facing) * CFrame.Angles(lean, 0, math.clamp(turn * 0.8, -0.6, 0.6))
	if up < 0 or velocity.Y < -8 then
		landRay.FilterDescendantsInstances = { char }
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), landRay)
		if hit then
			Flight.stop()
			if Flight.onLand then Flight.onLand() end
		end
	end
end

function Flight.start_loop(getState)
	RunService.RenderStepped:Connect(function(dt) Flight.update(dt, getState()) end)
	player.CharacterAdded:Connect(function()
		Flight.flying = false
		cleanup()
		if onChange then onChange(false) end
	end)
end

function Flight.velocity() return velocity end

return Flight
