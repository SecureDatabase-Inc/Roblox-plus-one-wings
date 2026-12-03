local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Wings").Config)
local P = Config.Palette

local K = {}
K.font = Enum.Font.FredokaOne
K.body = Enum.Font.GothamBold
K.onClick = nil

function K.new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local new = K.new

function K.corner(o, r) return new("UICorner", { CornerRadius = r and UDim.new(0, r) or UDim.new(0, 14) }, o) end
function K.stroke(o, color, t) return new("UIStroke", { Color = color or P.Navy, Thickness = t or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
function K.pad(o, px) return new("UIPadding", { PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px), PaddingTop = UDim.new(0, px), PaddingBottom = UDim.new(0, px) }, o) end
function K.gradient(o, a, b, rot)
	return new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 90 }, o)
end
function K.tween(o, t, props, style)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function K.text(parent, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, Font = K.body, TextColor3 = P.Navy, TextScaled = true, Size = UDim2.fromScale(1, 1) }, parent)
	for k, v in pairs(props or {}) do t[k] = v end
	return t
end

function K.press(btn, fn)
	btn.Activated:Connect(fn)
end

function K.button(parent, text, color, props)
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(160, 52) }, parent)
	for k, v in pairs(props or {}) do holder[k] = v end
	local base = new("Frame", { Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromOffset(0, 4), BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.4) }, holder)
	K.corner(base, 14)
	local face = new("TextButton", { Name = "Face", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = color, Text = "", AutoButtonColor = false }, holder)
	K.corner(face, 14)
	K.stroke(face, P.Navy, 2.5)
	K.gradient(face, color:Lerp(Color3.new(1, 1, 1), 0.25), color, 90)
	local label = K.text(face, { Name = "Label", Text = text, Font = K.font, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.6,
		Size = UDim2.new(1, -16, 1, -12), Position = UDim2.fromOffset(8, 6) })
	local scale = new("UIScale", {}, holder)
	face.MouseEnter:Connect(function() K.tween(scale, 0.12, { Scale = 1.06 }) end)
	face.MouseLeave:Connect(function() K.tween(scale, 0.12, { Scale = 1 }) end)
	face.MouseButton1Down:Connect(function() K.tween(face, 0.06, { Position = UDim2.fromOffset(0, 3) }) end)
	face.MouseButton1Up:Connect(function() K.tween(face, 0.08, { Position = UDim2.fromOffset(0, 0) }) end)
	local api = { holder = holder, face = face, label = label }
	function api.onClick(fn)
		K.press(face, function()
			if api.disabled then return end
			if K.onClick then K.onClick() end
			fn()
		end)
	end
	function api.set(textValue, colorValue, disabled)
		if textValue then label.Text = textValue end
		api.disabled = disabled == true
		local c = disabled and Color3.fromHex("8C98B8") or colorValue or color
		face.BackgroundColor3 = c
		face.UIGradient.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.25), c)
		base.BackgroundColor3 = c:Lerp(Color3.new(0, 0, 0), 0.4)
	end
	return api
end

function K.iconButton(parent, image, emoji, caption, color)
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(74, 86) }, parent)
	local face = new("ImageButton", { Name = "Face", Size = UDim2.fromOffset(68, 68), Position = UDim2.fromOffset(3, 0), BackgroundColor3 = color, AutoButtonColor = false, Image = "" }, holder)
	K.corner(face, 20)
	K.stroke(face, P.Navy, 3)
	K.gradient(face, color:Lerp(Color3.new(1, 1, 1), 0.35), color, 90)
	if image and image ~= "" then
		new("ImageLabel", { BackgroundTransparency = 1, Image = image, Size = UDim2.fromScale(0.82, 0.82), Position = UDim2.fromScale(0.09, 0.07), ScaleType = Enum.ScaleType.Fit }, face)
	else
		K.text(face, { Text = emoji, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.13) })
	end
	K.text(holder, { Text = caption, Font = K.font, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.2, TextStrokeColor3 = P.Navy,
		Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 68) })
	local badge = new("Frame", { Name = "Badge", Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(54, -4), BackgroundColor3 = P.Red, Visible = false }, holder)
	K.corner(badge, 10)
	K.stroke(badge, Color3.new(1, 1, 1), 2)
	local scale = new("UIScale", {}, holder)
	face.MouseEnter:Connect(function() K.tween(scale, 0.12, { Scale = 1.08 }) K.tween(face, 0.12, { Rotation = -4 }) end)
	face.MouseLeave:Connect(function() K.tween(scale, 0.12, { Scale = 1 }) K.tween(face, 0.12, { Rotation = 0 }) end)
	return holder, face, badge
end

function K.pill(parent, emoji, color, props)
	local f = new("Frame", { Size = UDim2.fromOffset(170, 44), BackgroundColor3 = Color3.new(1, 1, 1) }, parent)
	for k, v in pairs(props or {}) do f[k] = v end
	K.corner(f, 22)
	K.stroke(f, P.Navy, 3)
	local icon = new("Frame", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(-6, 0), BackgroundColor3 = color }, f)
	K.corner(icon, 22)
	K.stroke(icon, P.Navy, 3)
	K.text(icon, { Text = emoji, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(0.62, 0.62), Position = UDim2.fromScale(0.19, 0.19) })
	local value = K.text(f, { Text = "0", Font = K.font, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -54, 1, -12), Position = UDim2.fromOffset(46, 6) })
	return f, value
end

function K.bar(parent, props)
	local back = new("Frame", { Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = Color3.fromHex("DCE8F7") }, parent)
	for k, v in pairs(props or {}) do back[k] = v end
	K.corner(back, 7)
	K.stroke(back, P.Navy, 2)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = P.Mint }, back)
	K.corner(fill, 7)
	K.gradient(fill, P.Mint:Lerp(Color3.new(1, 1, 1), 0.3), P.Mint, 90)
	return back, fill
end

return K
