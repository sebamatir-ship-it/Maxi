--!nocheck
--===============================================================
--  MAXI STUDIO · AIM + PREDICCIÓN + ESP + HITBOX + TOMAS  v4.0
--  LocalScript -> StarterPlayer > StarterPlayerScripts
--===============================================================

local Players    = game:GetService("Players")
local UIS        = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace  = workspace

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

print("MAXI v4: script iniciado")

--===============================================================
--  AJUSTES
--===============================================================
local AimEnabled    = false
local AimKey        = Enum.KeyCode.Q
local WallCheck     = false
local TeamCheck     = true
local ESPEnabled    = false
local HitboxEnabled = false

local FOV         = 180      -- grados totales (el radio real es FOV/2)
local Smoothness  = 12
local AimSpeed    = 480      -- tope en °/s
local AimDeadzone = 1.5      -- grados
local MinAimSpeed, MaxAimSpeed   = 60, 1800
local MinDeadzone, MaxDeadzone   = 0, 20
local TargetStickiness = 6

local HitboxSize = 15
local MinHitboxSize, MaxHitboxSize = 2, 50

-- ESP · DISTANCIA DE DETECCIÓN (ahora con slider)
local ESPMaxHighlightDist = 800
local ESPMinDist, ESPMaxDist = 50, 8000
local ESPMaxInstances = 30   -- Roblox solo renderiza ~31 Highlight a la vez

-- PREDICCIÓN DE MOVIMIENTO
local PredictionEnabled = false
local ProjectileSpeed   = 600
local MinProjectile, MaxProjectile = 60, 4000
local LeadFactor        = 1
local GravityComp       = false
local Gravity           = 196.2

-- PARTE DEL CUERPO
local AimPartMode = "Head"
local PartOrder  = { "Head", "Torso", "Root", "Nearest" }
local PartLabels = { Head = "HEAD", Torso = "TORSO", Root = "ROOT", Nearest = "NEAREST" }

-- TOMAS
local FlyEnabled    = false
local FlySpeed      = 45
local MinFlySpeed, MaxFlySpeed = 10, 200
local WalkSpeed     = 16
local MinWalkSpeed, MaxWalkSpeed = 8, 200
local NoclipEnabled = false

local CurrentTarget = nil
local ManualUntil   = 0
local WaitingForKey = false

local updateButtons, OpenButton

--===============================================================
--  GUI
--===============================================================
local GUI = Instance.new("ScreenGui")
GUI.Name = "MaxiAimAssist"
GUI.ResetOnSpawn = false
GUI.IgnoreGuiInset = true
GUI.DisplayOrder = 100
GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
GUI.Parent = PlayerGui

local UiScale = Instance.new("UIScale")
UiScale.Scale = 1
UiScale.Parent = GUI

-- OVERLAY FOV
local Overlay = Instance.new("ScreenGui")
Overlay.Name = "MaxiOverlay"
Overlay.ResetOnSpawn = false
Overlay.IgnoreGuiInset = true
Overlay.DisplayOrder = 99
Overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Overlay.Parent = PlayerGui

local Circle = Instance.new("Frame")
Circle.Parent = Overlay
Circle.AnchorPoint = Vector2.new(0.5, 0.5)
Circle.BackgroundColor3 = Color3.fromRGB(85, 165, 255)
Circle.BackgroundTransparency = 0.96
Circle.BorderSizePixel = 0
Circle.Visible = false

local CircleCorner = Instance.new("UICorner")
CircleCorner.CornerRadius = UDim.new(0.5, 0)
CircleCorner.Parent = Circle

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(85, 165, 255)
Stroke.Thickness = 2
Stroke.Transparency = 0.25
Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
Stroke.Parent = Circle

local CenterDot = Instance.new("Frame")
CenterDot.Parent = Overlay
CenterDot.AnchorPoint = Vector2.new(0.5, 0.5)
CenterDot.Size = UDim2.fromOffset(6, 6)
CenterDot.BackgroundColor3 = Color3.new(1, 1, 1)
CenterDot.BackgroundTransparency = 0.25
CenterDot.BorderSizePixel = 0
CenterDot.Visible = false

local DotCorner = Instance.new("UICorner")
DotCorner.CornerRadius = UDim.new(0.5, 0)
DotCorner.Parent = CenterDot

local function corner(obj, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = obj
	return c
end

local function button(parent, text, pos, size)
	local b = Instance.new("TextButton")
	b.Parent = parent
	b.Text = text
	b.Position = pos
	b.Size = size
	b.BackgroundColor3 = Color3.fromRGB(48, 52, 64)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamSemibold
	b.TextSize = 13
	b.TextWrapped = true
	b.ZIndex = 2
	b.Active = true
	b.AutoButtonColor = true
	corner(b, 8)
	return b
end

local function label(parent, text, pos, size)
	local l = Instance.new("TextLabel")
	l.Parent = parent
	l.Text = text
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Enum.Font.Gotham
	l.TextSize = 13
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.ZIndex = 2
	return l
end

local function input(parent, value, pos, size)
	local b = Instance.new("TextBox")
	b.Parent = parent
	b.Text = value
	b.Position = pos
	b.Size = size
	b.BackgroundColor3 = Color3.fromRGB(40, 44, 55)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.Gotham
	b.TextSize = 14
	b.ClearTextOnFocus = false
	b.ZIndex = 2
	corner(b, 6)
	return b
end

local function makeSlider(parent, position, width, minValue, maxValue, initialValue, curve, onChange)
	local track = Instance.new("Frame")
	track.Parent = parent
	track.Position = position
	track.Size = UDim2.fromOffset(width, 14)
	track.BackgroundColor3 = Color3.fromRGB(45, 50, 66)
	track.BorderSizePixel = 0
	track.ZIndex = 2
	track.Active = true
	corner(track, 7)

	local fill = Instance.new("Frame")
	fill.Parent = track
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(85, 165, 255)
	fill.BorderSizePixel = 0
	fill.ZIndex = 3
	corner(fill, 7)

	local thumb = Instance.new("TextButton")
	thumb.Parent = track
	thumb.Text = ""
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.Position = UDim2.new(0, 0, 0.5, 0)
	thumb.Size = UDim2.fromOffset(24, 28)
	thumb.BackgroundColor3 = Color3.new(1, 1, 1)
	thumb.BorderSizePixel = 0
	thumb.ZIndex = 4
	thumb.Active = true
	corner(thumb, 10)

	local span = math.max(maxValue - minValue, 1e-6)
	local dragging, dragInput = false, nil

	local function alphaToValue(alpha)
		return minValue + span * (alpha ^ curve)
	end
	local function valueToAlpha(value)
		return math.clamp(((value - minValue) / span) ^ (1 / curve), 0, 1)
	end
	local function applyAlpha(alpha)
		fill.Size = UDim2.fromScale(alpha, 1)
		thumb.Position = UDim2.new(alpha, 0, 0.5, 0)
		onChange(alphaToValue(alpha))
	end
	local function setValue(value)
		applyAlpha(valueToAlpha(value))
	end
	local function fromX(absX)
		local origin = track.AbsolutePosition.X
		local w = math.max(track.AbsoluteSize.X, 1)
		applyAlpha(math.clamp((absX - origin) / w, 0, 1))
	end
	local function startDrag(inputObj)
		if inputObj.UserInputType == Enum.UserInputType.MouseButton1
			or inputObj.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragInput = inputObj
			fromX(inputObj.Position.X)
		end
	end

	track.InputBegan:Connect(startDrag)
	thumb.InputBegan:Connect(startDrag)

	UIS.InputChanged:Connect(function(inputObj)
		if dragging and (inputObj.UserInputType == Enum.UserInputType.MouseMovement
			or inputObj == dragInput) then
			fromX(inputObj.Position.X)
		end
	end)

	UIS.InputEnded:Connect(function(inputObj)
		if inputObj.UserInputType == Enum.UserInputType.MouseButton1
			or inputObj == dragInput then
			dragging = false
		end
	end)

	setValue(initialValue)
	return { SetValue = setValue }
end

--===============================================================
--  PANEL
--===============================================================
local Panel = Instance.new("Frame")
Panel.Parent = GUI
Panel.Size = UDim2.fromOffset(340, 560)
Panel.Position = UDim2.fromOffset(25, 80)
Panel.BackgroundColor3 = Color3.fromRGB(25, 28, 37)
Panel.BackgroundTransparency = 0.08
Panel.BorderSizePixel = 0
Panel.ClipsDescendants = true
Panel.Active = true
Panel.ZIndex = 5
corner(Panel, 12)

local BgGradient = Instance.new("UIGradient")
BgGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 26, 40)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(30, 34, 52)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 19, 29)),
})
BgGradient.Rotation = 135
BgGradient.Parent = Panel

local DragBar = Instance.new("Frame")
DragBar.Parent = Panel
DragBar.Size = UDim2.new(1, -52, 0, 42)
DragBar.Position = UDim2.fromOffset(0, 0)
DragBar.BackgroundTransparency = 1
DragBar.Active = true
DragBar.ZIndex = 3

local Title = label(DragBar, "MAXI  |  AIM, ESP & HITBOX", UDim2.fromOffset(14, 8), UDim2.new(1, -14, 1, -8))
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13

local lastViewport = Vector2.zero

local function viewportBounds()
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
	return viewport / math.max(UiScale.Scale, 0.01)
end

local function clampPanelPosition()
	if not OpenButton then return end
	local scale = math.max(UiScale.Scale, 0.01)
	local bounds = viewportBounds()

	local size = Panel.AbsoluteSize / scale
	if size.X <= 0 or size.Y <= 0 then return end
	local abs = Vector2.new(Panel.Position.X.Offset, Panel.Position.Y.Offset)
	Panel.Position = UDim2.fromOffset(
		math.clamp(abs.X, 0, math.max(bounds.X - size.X, 0)),
		math.clamp(abs.Y, 0, math.max(bounds.Y - size.Y, 0))
	)

	local openSize = OpenButton.AbsoluteSize / scale
	local openAbs = Vector2.new(OpenButton.Position.X.Offset, OpenButton.Position.Y.Offset)
	OpenButton.Position = UDim2.fromOffset(
		math.clamp(openAbs.X, 0, math.max(bounds.X - openSize.X, 0)),
		math.clamp(openAbs.Y, 0, math.max(bounds.Y - openSize.Y, 0))
	)
end

local function updateUiScale()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local viewport = camera.ViewportSize
	if viewport == lastViewport then return end
	lastViewport = viewport
	UiScale.Scale = math.clamp(math.min(viewport.X / 380, viewport.Y / 800), 0.58, 1.15)
	clampPanelPosition()
end

-- ARRASTRE
local dragging, openDragging, openMoved = false, false, false
local dragOffset, dragStart, openStart, openOffset = Vector2.zero, Vector2.zero, Vector2.zero, Vector2.zero
local openInput = nil

DragBar.InputBegan:Connect(function(inputObj)
	if inputObj.UserInputType ~= Enum.UserInputType.MouseButton1
		and inputObj.UserInputType ~= Enum.UserInputType.Touch then return end

	dragging = true
	dragStart = Vector2.new(inputObj.Position.X, inputObj.Position.Y)
	dragOffset = Vector2.new(Panel.Position.X.Offset, Panel.Position.Y.Offset)
end)

UIS.InputChanged:Connect(function(inputObj)
	local isPointer = inputObj.UserInputType == Enum.UserInputType.MouseMovement
		or inputObj.UserInputType == Enum.UserInputType.Touch
	if not isPointer then return end

	local scale = math.max(UiScale.Scale, 0.01)
	local bounds = viewportBounds()
	local pointer = Vector2.new(inputObj.Position.X, inputObj.Position.Y)

	if dragging then
		local target = dragOffset + (pointer - dragStart) / scale
		local size = Panel.AbsoluteSize / scale
		Panel.Position = UDim2.fromOffset(
			math.clamp(target.X, 0, math.max(bounds.X - size.X, 0)),
			math.clamp(target.Y, 0, math.max(bounds.Y - size.Y, 0))
		)
	end

	if openDragging and (inputObj == openInput
		or inputObj.UserInputType == Enum.UserInputType.MouseMovement) then
		local diff = pointer - openStart
		if diff.Magnitude > 20 then openMoved = true end
		if not openMoved then return end

		local target = openOffset + diff / scale
		local size = OpenButton.AbsoluteSize / scale
		OpenButton.Position = UDim2.fromOffset(
			math.clamp(target.X, 0, math.max(bounds.X - size.X, 0)),
			math.clamp(target.Y, 0, math.max(bounds.Y - size.Y, 0))
		)
	end
end)

UIS.InputEnded:Connect(function(inputObj)
	if inputObj.UserInputType == Enum.UserInputType.MouseButton1
		or inputObj.UserInputType == Enum.UserInputType.Touch then
		dragging = false
		openDragging = false
	end
end)

local CloseButton = button(Panel, "X", UDim2.new(1, -44, 0, 8), UDim2.fromOffset(34, 34))
CloseButton.ZIndex = 4

OpenButton = button(GUI, "MAXI MENU", UDim2.fromOffset(14, 150), UDim2.fromOffset(130, 46))
OpenButton.ZIndex = 10
OpenButton.Visible = false

local function setWindowVisible(state)
	Panel.Visible = state
	OpenButton.Visible = not state
end

CloseButton.Activated:Connect(function() setWindowVisible(false) end)

OpenButton.InputBegan:Connect(function(inputObj)
	if inputObj.UserInputType ~= Enum.UserInputType.MouseButton1
		and inputObj.UserInputType ~= Enum.UserInputType.Touch then return end
	openDragging = true
	openMoved = false
	openInput = inputObj
	openStart = Vector2.new(inputObj.Position.X, inputObj.Position.Y)
	openOffset = Vector2.new(OpenButton.Position.X.Offset, OpenButton.Position.Y.Offset)
end)

OpenButton.Activated:Connect(function()
	if not openMoved then setWindowVisible(true) end
end)

-- PESTAÑAS (3)
local TabBar = Instance.new("Frame")
TabBar.Parent = Panel
TabBar.Position = UDim2.fromOffset(12, 46)
TabBar.Size = UDim2.fromOffset(316, 34)
TabBar.BackgroundTransparency = 1
TabBar.ZIndex = 3

local TabAim    = button(TabBar, "AIM",    UDim2.fromOffset(0, 0),   UDim2.fromOffset(100, 34))
local TabTarget = button(TabBar, "TARGET", UDim2.fromOffset(108, 0), UDim2.fromOffset(100, 34))
local TabTomas  = button(TabBar, "TOMAS",  UDim2.fromOffset(216, 0), UDim2.fromOffset(100, 34))

local function newPage()
	local p = Instance.new("Frame")
	p.Parent = Panel
	p.Position = UDim2.fromOffset(0, 88)
	p.Size = UDim2.new(1, 0, 1, -88)
	p.BackgroundTransparency = 1
	p.ZIndex = 1
	return p
end

local PageAim    = newPage()
local PageTarget = newPage()
PageTarget.Visible = false
local PageTomas  = newPage()
PageTomas.Visible = false

-- CONTROLES · AIM
local AimButton    = button(PageAim, "Aim: OFF",       UDim2.fromOffset(12, 0),   UDim2.fromOffset(154, 40))
local WallButton   = button(PageAim, "Wallcheck: OFF", UDim2.fromOffset(174, 0),  UDim2.fromOffset(154, 40))
local TeamButton   = button(PageAim, "TeamCheck: ON",  UDim2.fromOffset(12, 46),  UDim2.fromOffset(154, 40))
local ESPButton    = button(PageAim, "ESP: OFF",       UDim2.fromOffset(174, 46), UDim2.fromOffset(154, 40))
local HitboxButton = button(PageAim, "Hitbox: OFF",    UDim2.fromOffset(12, 92),  UDim2.fromOffset(140, 40))

local HitboxValueLabel = label(PageAim, "Size: 15", UDim2.fromOffset(162, 102), UDim2.fromOffset(60, 22))

-- NUEVO: distancia de detección del ESP
local ESPDistLabel = label(
	PageAim,
	string.format("ESP dist: %d", ESPMaxHighlightDist),
	UDim2.fromOffset(12, 146),
	UDim2.fromOffset(90, 22)
)

label(PageAim, "FOV (°)", UDim2.fromOffset(12, 176), UDim2.fromOffset(78, 22))
local FOVBox = input(PageAim, tostring(FOV), UDim2.fromOffset(96, 171), UDim2.fromOffset(70, 32))

label(PageAim, "Smoothness", UDim2.fromOffset(176, 176), UDim2.fromOffset(80, 22))
local SmoothBox = input(PageAim, tostring(Smoothness), UDim2.fromOffset(258, 171), UDim2.fromOffset(70, 32))

local SpeedLabel    = label(PageAim, string.format("Speed: %d °/s", AimSpeed),      UDim2.fromOffset(12, 214), UDim2.fromOffset(140, 22))
local DeadzoneLabel = label(PageAim, string.format("Deadzone: %.1f°", AimDeadzone),  UDim2.fromOffset(12, 246), UDim2.fromOffset(140, 22))

local KeyButton      = button(PageAim, "Aim key: " .. AimKey.Name .. " (click to change)", UDim2.fromOffset(12, 278), UDim2.fromOffset(316, 40))
local PreviousButton = button(PageAim, "Previous target [Z]", UDim2.fromOffset(12, 326),  UDim2.fromOffset(154, 40))
local NextButton     = button(PageAim, "Next target [X]",     UDim2.fromOffset(174, 326), UDim2.fromOffset(154, 40))

local TargetLabel = label(PageAim, "Target: None", UDim2.fromOffset(12, 374), UDim2.fromOffset(316, 22))

label(PageAim, "Q: Toggle aim | Z/X: Switch targets\nRightShift: Hide/reopen UI",
	UDim2.fromOffset(12, 404), UDim2.fromOffset(316, 46))

-- CONTROLES · TARGET
label(PageTarget, "BODY PART", UDim2.fromOffset(12, 0), UDim2.fromOffset(200, 20))

local PartButtons = {}
local PartPositions = {
	Vector2.new(12, 24),  Vector2.new(174, 24),
	Vector2.new(12, 70),  Vector2.new(174, 70),
}
for i, mode in ipairs(PartOrder) do
	PartButtons[mode] = button(
		PageTarget,
		PartLabels[mode],
		UDim2.fromOffset(PartPositions[i].X, PartPositions[i].Y),
		UDim2.fromOffset(154, 40)
	)
end

label(PageTarget, "PREDICCIÓN", UDim2.fromOffset(12, 126), UDim2.fromOffset(200, 20))

local PredButton = button(PageTarget, "Prediction: OFF",  UDim2.fromOffset(12, 150),  UDim2.fromOffset(154, 40))
local GravButton = button(PageTarget, "Gravity comp: OFF", UDim2.fromOffset(174, 150), UDim2.fromOffset(154, 40))

local ProjLabel = label(PageTarget, string.format("Projectile: %d", ProjectileSpeed), UDim2.fromOffset(12, 202), UDim2.fromOffset(140, 22))
local LeadLabel = label(PageTarget, string.format("Lead: %d%%", math.floor(LeadFactor * 100)), UDim2.fromOffset(12, 234), UDim2.fromOffset(140, 22))

label(PageTarget,
	"Lead 0% apunta al cuerpo; 100% adelanta\ntodo el tiempo de vuelo. Sube Projectile\nsi tu arma dispara más rápido.",
	UDim2.fromOffset(12, 276), UDim2.fromOffset(316, 60))

-- CONTROLES · TOMAS
local FlyButton     = button(PageTomas, "Fly: OFF",    UDim2.fromOffset(12, 0),  UDim2.fromOffset(316, 44))
local NoclipButton  = button(PageTomas, "Noclip: OFF", UDim2.fromOffset(12, 50), UDim2.fromOffset(316, 44))
local FlySpeedLabel = label(PageTomas, string.format("Fly speed: %d", FlySpeed),  UDim2.fromOffset(12, 102), UDim2.fromOffset(140, 22))
local WalkSpeedLabel= label(PageTomas, string.format("WalkSpeed: %d", WalkSpeed), UDim2.fromOffset(12, 134), UDim2.fromOffset(140, 22))

local UpButton   = button(PageTomas, "▲ UP",   UDim2.fromOffset(12, 170),  UDim2.fromOffset(154, 50))
local DownButton = button(PageTomas, "▼ DOWN", UDim2.fromOffset(174, 170), UDim2.fromOffset(154, 50))

label(PageTomas, "Fly se maneja con el joystick.\nUP / DOWN solo para altura.",
	UDim2.fromOffset(12, 230), UDim2.fromOffset(316, 46))

local Pages = { PageAim, PageTarget, PageTomas }

local function setPage(index)
	for i = 1, 3 do
		Pages[i].Visible = (i == index)
	end
	TabAim.BackgroundColor3    = (index == 1) and Color3.fromRGB(40, 125, 85) or Color3.fromRGB(48, 52, 64)
	TabTarget.BackgroundColor3 = (index == 2) and Color3.fromRGB(40, 125, 85) or Color3.fromRGB(48, 52, 64)
	TabTomas.BackgroundColor3  = (index == 3) and Color3.fromRGB(40, 125, 85) or Color3.fromRGB(48, 52, 64)
end

TabAim.Activated:Connect(function() setPage(1) end)
TabTarget.Activated:Connect(function() setPage(2) end)
TabTomas.Activated:Connect(function() setPage(3) end)

--===============================================================
--  HELPERS
--===============================================================
local ON_COLOR  = Color3.fromRGB(40, 125, 85)
local OFF_COLOR = Color3.fromRGB(48, 52, 64)

local function isTeammate(player)
	if not TeamCheck then return false end
	if LocalPlayer.Team == nil or player.Team == nil then return false end
	return player.Team == LocalPlayer.Team
end

local function getCharacter(player)
	local char = player.Character
	if not char or not char.Parent then return nil end
	return char
end

local function getHumanoid(player)
	local char = getCharacter(player)
	if not char then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	return hum, char
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function hasLineOfSight(targetChar, targetPos)
	local cam = Workspace.CurrentCamera
	if not cam then return true end
	local ignore = {}
	if LocalPlayer.Character then ignore[#ignore + 1] = LocalPlayer.Character end
	if targetChar then ignore[#ignore + 1] = targetChar end
	rayParams.FilterDescendantsInstances = ignore
	local origin = cam.CFrame.Position
	local hit = Workspace:Raycast(origin, targetPos - origin, rayParams)
	return hit == nil
end

--===============================================================
--  PARTE DEL CUERPO
--===============================================================
local function torsoOf(char)
	return char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("LowerTorso")
end

local function resolvePart(char, mode, camPos, look)
	if mode == "Head" then
		return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	elseif mode == "Torso" then
		return torsoOf(char) or char:FindFirstChild("HumanoidRootPart")
	elseif mode == "Root" then
		return char:FindFirstChild("HumanoidRootPart") or torsoOf(char)
	elseif mode == "Nearest" then
		local best, bestAngle = nil, math.huge
		local names = { "Head", "UpperTorso", "Torso", "LowerTorso", "HumanoidRootPart" }
		for i = 1, #names do
			local p = char:FindFirstChild(names[i])
			if p then
				local d = p.Position - camPos
				local dist = d.Magnitude
				if dist > 0.1 then
					local ang = math.acos(math.clamp(look:Dot(d / dist), -1, 1))
					if ang < bestAngle then
						bestAngle, best = ang, p
					end
				end
			end
		end
		return best
	end
	return char:FindFirstChild("Head")
end

--===============================================================
--  HITBOX EXPANDER (5 Hz, resistente a respawn)
--===============================================================
local OriginalHitboxes = {}
local HitboxParts = { "Head", "HumanoidRootPart" }

local function restoreHitbox(player)
	local saved = OriginalHitboxes[player]
	if not saved then return end
	OriginalHitboxes[player] = nil
	for i = 1, #saved.List do
		local entry = saved.List[i]
		local part = entry.Part
		if part and part.Parent then
			part.Size         = entry.Size
			part.Transparency = entry.Transparency
			part.CanCollide   = entry.CanCollide
			part.Massless     = entry.Massless
		end
	end
end

local function restoreAllHitboxes()
	for player in pairs(OriginalHitboxes) do
		restoreHitbox(player)
	end
end

local function applyHitbox(player, char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		restoreHitbox(player)
		return
	end

	local saved = OriginalHitboxes[player]

	if saved and saved.Char ~= char then
		restoreHitbox(player)
		saved = nil
	end

	if not saved then
		local head = char:FindFirstChild("Head")
		local root = char:FindFirstChild("HumanoidRootPart")
		if not (head and root) then return end

		saved = { Char = char, List = {} }
		for _, name in ipairs(HitboxParts) do
			local part = char:FindFirstChild(name)
			if part then
				table.insert(saved.List, {
					Part         = part,
					Size         = part.Size,
					Transparency = part.Transparency,
					CanCollide   = part.CanCollide,
					Massless     = part.Massless,
				})
			end
		end
		OriginalHitboxes[player] = saved
	end

	for i = 1, #saved.List do
		if saved.List[i].Part.Parent ~= char then
			restoreHitbox(player)
			return
		end
	end

	local s = HitboxSize
	for i = 1, #saved.List do
		local part = saved.List[i].Part
		if part.Parent then
			if part.Name == "HumanoidRootPart" then
				part.Size = Vector3.new(s, s, math.min(s, 4))
			else
				part.Size = Vector3.new(s, s, s)
			end
			part.Transparency = 0.85
			part.CanCollide   = false
			part.Massless     = true
		end
	end
end

local function updateHitboxes()
	for _, player in ipairs(Players:GetPlayers()) do
		if player == LocalPlayer or isTeammate(player) then
			restoreHitbox(player)
		else
			local char = getCharacter(player)
			if char then
				applyHitbox(player, char)
			else
				restoreHitbox(player)
			end
		end
	end

	for player in pairs(OriginalHitboxes) do
		if not player.Parent then
			restoreHitbox(player)
		end
	end
end

--===============================================================
--  ESP  (v4 · distancia con slider, prioridad a los más cercanos)
--===============================================================
local ESPData = {}
local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "MaxiESP_Local"
ESPFolder.Parent = Workspace

local function clearESP(player)
	local e = ESPData[player]
	if not e then return end
	ESPData[player] = nil
	if e.HL then e.HL:Destroy() end
	if e.BB then e.BB:Destroy() end
end

local function clearAllESP()
	for player in pairs(ESPData) do
		clearESP(player)
	end
end

local function createESP(player, char)
	local accent = Color3.fromRGB(85, 255, 150)
	if TeamCheck and isTeammate(player) then
		accent = Color3.fromRGB(120, 180, 255)
	end

	local hl = Instance.new("Highlight")
	hl.Name = "MAXI_HL_" .. player.Name
	hl.Adornee = char
	hl.FillColor = accent
	hl.FillTransparency = 0.7
	hl.OutlineColor = accent
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Enabled = true
	hl.Parent = ESPFolder

	local anchor = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	local bb = Instance.new("BillboardGui")
	bb.Name = "MAXI_BB"
	bb.Size = UDim2.fromOffset(150, 54)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 0          -- 0 = sin límite de dibujado
	bb.LightInfluence = 0
	bb.Parent = anchor

	local nameLbl = Instance.new("TextLabel")
	nameLbl.BackgroundTransparency = 1
	nameLbl.Size = UDim2.new(1, 0, 0, 16)
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 12
	nameLbl.TextColor3 = accent
	nameLbl.TextStrokeTransparency = 0.4
	nameLbl.Text = player.DisplayName
	nameLbl.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(0.8, 0, 0, 7)
	barBg.Position = UDim2.new(0.1, 0, 0, 20)
	barBg.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	corner(barBg, 4)

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(1, 1)
	barFill.BackgroundColor3 = accent
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	corner(barFill, 4)

	local distLbl = Instance.new("TextLabel")
	distLbl.BackgroundTransparency = 1
	distLbl.Size = UDim2.new(1, 0, 0, 14)
	distLbl.Position = UDim2.new(0, 0, 0, 29)
	distLbl.Font = Enum.Font.GothamMedium
	distLbl.TextSize = 11
	distLbl.TextColor3 = Color3.fromRGB(230, 234, 245)
	distLbl.TextStrokeTransparency = 0.4
	distLbl.Text = "0 m"
	distLbl.Parent = bb

	return { Char = char, HL = hl, BB = bb, Name = nameLbl, Bar = barFill, Dist = distLbl }
end

local function refreshESP()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local camPos = cam.CFrame.Position

	-- 1) candidatos dentro del rango, ordenados de más cerca a más lejos
	local candidates = {}
	if ESPEnabled then
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				local hum, char = getHumanoid(player)
				if hum and char then
					local root = char:FindFirstChild("HumanoidRootPart")
						or char:FindFirstChild("Head")
					if root then
						local dist = (root.Position - camPos).Magnitude
						if dist <= ESPMaxHighlightDist then
							candidates[#candidates + 1] = {
								Player = player, Char = char, Hum = hum, Dist = dist,
							}
						end
					end
				end
			end
		end
		table.sort(candidates, function(a, b) return a.Dist < b.Dist end)
	end

	-- 2) el tope de 30 Highlight se gasta en los más cercanos
	local wanted = {}
	for i = 1, math.min(#candidates, ESPMaxInstances) do
		local c = candidates[i]
		wanted[c.Player] = c
	end

	-- 3) liberar lo que ya no aplica (fuera de rango, murió, respawneó)
	for player, entry in pairs(ESPData) do
		local w = wanted[player]
		if not w or entry.Char ~= w.Char or not entry.BB or not entry.BB.Parent then
			clearESP(player)
		end
	end

	-- 4) crear / actualizar
	for player, c in pairs(wanted) do
		local entry = ESPData[player]
		if not entry then
			entry = createESP(player, c.Char)
			ESPData[player] = entry
		end

		local ratio = math.clamp(c.Dist / math.max(ESPMaxHighlightDist, 1), 0, 1)
		entry.HL.Adornee = c.Char
		entry.HL.OutlineTransparency = ratio * 0.45
		entry.HL.FillTransparency = 0.7 + ratio * 0.25
		entry.Name.Text = string.format("%s [%d]", player.DisplayName, math.floor(c.Hum.Health))
		entry.Bar.Size = UDim2.fromScale(
			math.clamp(c.Hum.Health / math.max(c.Hum.MaxHealth, 1), 0, 1), 1)
		entry.Dist.Text = string.format("%d m", math.floor(c.Dist + 0.5))
	end

	-- 5) jugadores que salieron del juego
	for player in pairs(ESPData) do
		if not player.Parent then
			clearESP(player)
		end
	end
end

--===============================================================
--  PREDICCIÓN
--===============================================================
local VelSmooth = {}

local function smoothVelocity(player, root, vel, dt)
	local e = VelSmooth[player]
	if not e or e.Root ~= root then
		VelSmooth[player] = { Root = root, Vel = vel }
		return vel
	end
	local a = 1 - math.exp(-14 * dt)
	e.Vel = e.Vel:Lerp(vel, a)
	return e.Vel
end

local function predictPoint(target, camPos, dt)
	local char = target.Char
	local part = target.Part
	local root = char:FindFirstChild("HumanoidRootPart") or part

	local vel = root.AssemblyLinearVelocity
	if typeof(vel) ~= "Vector3" then vel = Vector3.zero end
	if vel.Magnitude > 400 then vel = vel.Unit * 400 end
	vel = smoothVelocity(target.Player, root, vel, dt)

	local dist = (part.Position - camPos).Magnitude
	local t = dist / math.max(ProjectileSpeed, 1)
	local te = t * LeadFactor

	local out = part.Position + vel * te
	if GravityComp then
		out += Vector3.new(0, 0.5 * Gravity * te * te, 0)
	end
	return out
end

--===============================================================
--  AIM
--===============================================================
local lastTargetText = ""

local function updateTargetLabel(target)
	local text = "Target: None"
	if target and target.Player and target.Player.Parent then
		local extra = ""
		if PredictionEnabled and LeadFactor > 0 then
			extra = string.format(" · lead %d%%", math.floor(LeadFactor * 100))
		end
		text = string.format("Target: %s  (%.0f m)%s", target.Player.DisplayName, target.Dist, extra)
	end
	if text ~= lastTargetText then
		lastTargetText = text
		TargetLabel.Text = text
	end
end

local function getCandidates(cam)
	local halfFov = math.clamp(FOV, 1, 360) * 0.5
	local camPos  = cam.CFrame.Position
	local look    = cam.CFrame.LookVector
	local list    = {}

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and not isTeammate(player) then
			local hum, char = getHumanoid(player)
			if hum and char then
				local part = resolvePart(char, AimPartMode, camPos, look)
				if part then
					local delta = part.Position - camPos
					local dist  = delta.Magnitude
					if dist > 1 and dist < 2500 then
						local dot   = math.clamp(look:Dot(delta / dist), -1, 1)
						local angle = math.deg(math.acos(dot))
						if angle <= halfFov then
							list[#list + 1] = {
								Player = player,
								Char   = char,
								Hum    = hum,
								Part   = part,
								Pos    = part.Position,
								Angle  = angle,
								Dist   = dist,
								Score  = angle + dist * 0.02,
							}
						end
					end
				end
			end
		end
	end

	if #list > 1 then
		table.sort(list, function(a, b) return a.Score < b.Score end)
	end

	if WallCheck and #list > 0 then
		local visible, budget = {}, math.min(#list, 6)
		for i = 1, budget do
			local c = list[i]
			if hasLineOfSight(c.Char, c.Pos) then
				visible[#visible + 1] = c
			end
		end
		return visible
	end

	return list
end

local function pickTarget(list)
	if #list == 0 then return nil end
	local first = list[1]
	if not CurrentTarget or CurrentTarget == first.Player then
		return first
	end
	for i = 2, #list do
		if list[i].Player == CurrentTarget then
			if first.Score < list[i].Score - TargetStickiness then
				return first
			end
			return list[i]
		end
	end
	return first
end

local function fovDiameterPixels(cam, deg)
	local half    = math.rad(math.clamp(deg, 1, 179) * 0.5)
	local camHalf = math.rad(math.clamp(cam.FieldOfView, 1, 120) * 0.5)
	local radius  = (cam.ViewportSize.Y * 0.5) * (math.tan(half) / math.tan(camHalf))
	return math.clamp(radius * 2, 16, cam.ViewportSize.Magnitude * 2)
end

local function onAimStep(dt)
	local cam = Workspace.CurrentCamera
	if not cam then return end

	if not AimEnabled then
		if CurrentTarget then
			CurrentTarget = nil
			updateTargetLabel(nil)
		end
		Circle.Visible = false
		CenterDot.Visible = false
		return
	end

	local center = cam.ViewportSize * 0.5
	Circle.Visible = true
	CenterDot.Visible = true
	local d = fovDiameterPixels(cam, FOV)
	Circle.Size = UDim2.fromOffset(d, d)
	Circle.Position = UDim2.fromOffset(center.X, center.Y)
	CenterDot.Position = Circle.Position

	local list   = getCandidates(cam)
	local target = pickTarget(list)

	if ManualUntil > os.clock() and CurrentTarget then
		for i = 1, #list do
			if list[i].Player == CurrentTarget then
				target = list[i]
				break
			end
		end
	end

	CurrentTarget = target and target.Player or nil
	updateTargetLabel(target)

	if not target then return end

	local camPos   = cam.CFrame.Position
	local aimPos   = target.Pos
	local halfFov  = math.clamp(FOV, 1, 360) * 0.5

	if PredictionEnabled and LeadFactor > 0 then
		aimPos = predictPoint(target, camPos, dt)
	end

	local delta = aimPos - camPos
	local dist  = delta.Magnitude
	if dist < 1 then return end
	local dot   = math.clamp(cam.CFrame.LookVector:Dot(delta / dist), -1, 1)
	local angle = math.deg(math.acos(dot))

	if angle > halfFov then
		aimPos = target.Pos
		delta  = aimPos - camPos
		dist   = delta.Magnitude
		dot    = math.clamp(cam.CFrame.LookVector:Dot(delta / dist), -1, 1)
		angle  = math.deg(math.acos(dot))
	end

	if angle <= AimDeadzone then return end

	local desired = CFrame.lookAt(camPos, aimPos, cam.CFrame.UpVector)
	local alpha   = 1 - math.exp(-Smoothness * dt)
	local capped  = math.min(angle * alpha, AimSpeed * dt)
	local frac    = math.clamp(capped / angle, 0, 1)

	if frac > 0 then
		cam.CFrame = cam.CFrame:Lerp(desired, frac)
	end
end

local function switchTarget(dir)
	local list = getCandidates(Workspace.CurrentCamera)
	if #list == 0 then
		CurrentTarget = nil
		updateTargetLabel(nil)
		return
	end
	local idx = 1
	for i = 1, #list do
		if list[i].Player == CurrentTarget then
			idx = i
			break
		end
	end
	idx = ((idx - 1 + dir) % #list) + 1
	CurrentTarget = list[idx].Player
	ManualUntil = os.clock() + 2.5
	updateTargetLabel(list[idx])
end

--===============================================================
--  TOMAS · FLY / NOCLIP
--===============================================================
local flyBV, flyGyro
local flyUp, flyDown = false, false
local controlModule = nil

task.spawn(function()
	local ok, module = pcall(function()
		return LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")
	end)
	if not ok or not module then return end
	local ok2, controls = pcall(function()
		return require(module):GetControls()
	end)
	if ok2 and controls then
		controlModule = controls
	end
end)

local function getMoveVector()
	if controlModule then
		local ok, mv = pcall(function() return controlModule:GetMoveVector() end)
		if ok and typeof(mv) == "Vector3" then
			return mv
		end
	end
	local mv = Vector3.new(0, 0, 0)
	if UIS:IsKeyDown(Enum.KeyCode.W) then mv += Vector3.new(0, 0, -1) end
	if UIS:IsKeyDown(Enum.KeyCode.S) then mv += Vector3.new(0, 0, 1) end
	if UIS:IsKeyDown(Enum.KeyCode.A) then mv += Vector3.new(-1, 0, 0) end
	if UIS:IsKeyDown(Enum.KeyCode.D) then mv += Vector3.new(1, 0, 0) end
	if mv.Magnitude > 1 then mv = mv.Unit end
	return mv
end

local function stopFly()
	if flyBV then flyBV:Destroy(); flyBV = nil end
	if flyGyro then flyGyro:Destroy(); flyGyro = nil end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum.PlatformStand = false end
end

local function updateFly()
	local char = getCharacter(LocalPlayer)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum  = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end

	if not flyBV or flyBV.Parent ~= root then
		if flyBV then flyBV:Destroy() end
		if flyGyro then flyGyro:Destroy() end

		flyBV = Instance.new("BodyVelocity")
		flyBV.Name = "MAXI_FLY_V"
		flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
		flyBV.Velocity = Vector3.new(0, 0, 0)
		flyBV.Parent = root

		flyGyro = Instance.new("BodyGyro")
		flyGyro.Name = "MAXI_FLY_G"
		flyGyro.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
		flyGyro.P = 1e4
		flyGyro.D = 100
		flyGyro.CFrame = root.CFrame
		flyGyro.Parent = root
	end

	hum.PlatformStand = true

	local cam = Workspace.CurrentCamera
	local mv  = getMoveVector()
	local dir = Vector3.new(mv.X, 0, mv.Z)
	if cam then dir = cam.CFrame:VectorToWorldSpace(dir) end

	local vel = dir * FlySpeed
	if flyUp   then vel += Vector3.new(0,  FlySpeed, 0) end
	if flyDown then vel -= Vector3.new(0,  FlySpeed, 0) end
	flyBV.Velocity = vel

	if cam then
		flyGyro.CFrame = CFrame.new(root.Position) * cam.CFrame.Rotation
	end
end

local noclipChar, noclipParts, noclipClock = nil, {}, 0

local function scanNoclipParts()
	local char = LocalPlayer.Character
	if not char then
		noclipChar, noclipParts = nil, {}
		return
	end
	noclipChar = char
	noclipParts = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(noclipParts, d)
		end
	end
end

local function updateNoclip(dt)
	if noclipChar ~= LocalPlayer.Character then
		scanNoclipParts()
		noclipClock = 0
	else
		noclipClock += dt
		if noclipClock >= 0.5 then
			noclipClock = 0
			scanNoclipParts()
		end
	end
	for i = 1, #noclipParts do
		local part = noclipParts[i]
		if part.Parent and part.CanCollide then
			part.CanCollide = false
		end
	end
end

--===============================================================
--  BOTONES / SLIDERS
--===============================================================
updateButtons = function()
	AimButton.Text = "Aim: " .. (AimEnabled and "ON" or "OFF")
	AimButton.BackgroundColor3 = AimEnabled and ON_COLOR or OFF_COLOR

	WallButton.Text = "Wallcheck: " .. (WallCheck and "ON" or "OFF")
	WallButton.BackgroundColor3 = WallCheck and ON_COLOR or OFF_COLOR

	TeamButton.Text = "TeamCheck: " .. (TeamCheck and "ON" or "OFF")
	TeamButton.BackgroundColor3 = TeamCheck and ON_COLOR or OFF_COLOR

	ESPButton.Text = "ESP: " .. (ESPEnabled and "ON" or "OFF")
	ESPButton.BackgroundColor3 = ESPEnabled and ON_COLOR or OFF_COLOR

	HitboxButton.Text = "Hitbox: " .. (HitboxEnabled and "ON" or "OFF")
	HitboxButton.BackgroundColor3 = HitboxEnabled and ON_COLOR or OFF_COLOR

	FlyButton.Text = "Fly: " .. (FlyEnabled and "ON" or "OFF")
	FlyButton.BackgroundColor3 = FlyEnabled and ON_COLOR or OFF_COLOR

	NoclipButton.Text = "Noclip: " .. (NoclipEnabled and "ON" or "OFF")
	NoclipButton.BackgroundColor3 = NoclipEnabled and ON_COLOR or OFF_COLOR

	KeyButton.Text = "Aim key: " .. (WaitingForKey and "..." or AimKey.Name) .. " (click to change)"

	PredButton.Text = "Prediction: " .. (PredictionEnabled and "ON" or "OFF")
	PredButton.BackgroundColor3 = PredictionEnabled and ON_COLOR or OFF_COLOR

	GravButton.Text = "Gravity comp: " .. (GravityComp and "ON" or "OFF")
	GravButton.BackgroundColor3 = GravityComp and ON_COLOR or OFF_COLOR

	for mode, btn in pairs(PartButtons) do
		local active = (AimPartMode == mode)
		btn.BackgroundColor3 = active and ON_COLOR or OFF_COLOR
		btn.Text = (active and "● " or "") .. PartLabels[mode]
	end
end

local function onHitboxChange(value)
	HitboxSize = math.clamp(math.floor(value + 0.5), MinHitboxSize, MaxHitboxSize)
	HitboxValueLabel.Text = string.format("Size: %d", HitboxSize)
	if HitboxEnabled then updateHitboxes() end
end

local function onESPDistChange(value)
	ESPMaxHighlightDist = math.floor(value + 0.5)
	ESPDistLabel.Text = string.format("ESP dist: %d", ESPMaxHighlightDist)
	if ESPEnabled then refreshESP() end
end

local function onSpeedChange(value)
	AimSpeed = math.floor(value)
	SpeedLabel.Text = string.format("Speed: %d °/s", AimSpeed)
end

local function onDeadzoneChange(value)
	AimDeadzone = math.floor(value * 10 + 0.5) / 10
	DeadzoneLabel.Text = string.format("Deadzone: %.1f°", AimDeadzone)
end

local function onFlySpeedChange(value)
	FlySpeed = math.floor(value)
	FlySpeedLabel.Text = string.format("Fly speed: %d", FlySpeed)
end

local function onWalkSpeedChange(value)
	WalkSpeed = math.floor(value)
	WalkSpeedLabel.Text = string.format("WalkSpeed: %d", WalkSpeed)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = WalkSpeed end
end

local function onProjectileChange(value)
	ProjectileSpeed = math.floor(value)
	ProjLabel.Text = string.format("Projectile: %d", ProjectileSpeed)
end

local function onLeadChange(value)
	LeadFactor = math.floor(value * 100 + 0.5) / 100
	LeadLabel.Text = string.format("Lead: %d%%", math.floor(LeadFactor * 100))
end

makeSlider(PageAim,    UDim2.fromOffset(160, 150), 168, ESPMinDist,    ESPMaxDist,    ESPMaxHighlightDist, 2, onESPDistChange)
makeSlider(PageAim,    UDim2.fromOffset(214, 128), 114, MinHitboxSize, MaxHitboxSize, HitboxSize, 1, onHitboxChange)
makeSlider(PageAim,    UDim2.fromOffset(160, 218), 168, MinAimSpeed,   MaxAimSpeed,   AimSpeed, 2, onSpeedChange)
makeSlider(PageAim,    UDim2.fromOffset(160, 250), 168, MinDeadzone,   MaxDeadzone,   AimDeadzone, 1, onDeadzoneChange)
makeSlider(PageTomas,  UDim2.fromOffset(160, 106), 168, MinFlySpeed,   MaxFlySpeed,   FlySpeed, 2, onFlySpeedChange)
makeSlider(PageTomas,  UDim2.fromOffset(160, 138), 168, MinWalkSpeed,  MaxWalkSpeed,  WalkSpeed, 2, onWalkSpeedChange)
makeSlider(PageTarget, UDim2.fromOffset(160, 206), 168, MinProjectile, MaxProjectile, ProjectileSpeed, 2, onProjectileChange)
makeSlider(PageTarget, UDim2.fromOffset(160, 238), 168, 0, 1, LeadFactor, 1, onLeadChange)

AimButton.Activated:Connect(function()
	AimEnabled = not AimEnabled
	updateButtons()
end)

WallButton.Activated:Connect(function()
	WallCheck = not WallCheck
	updateButtons()
end)

TeamButton.Activated:Connect(function()
	TeamCheck = not TeamCheck
	clearAllESP()
	updateHitboxes()
	updateButtons()
end)

ESPButton.Activated:Connect(function()
	ESPEnabled = not ESPEnabled
	if not ESPEnabled then clearAllESP() else refreshESP() end
	updateButtons()
end)

HitboxButton.Activated:Connect(function()
	HitboxEnabled = not HitboxEnabled
	if HitboxEnabled then updateHitboxes() else restoreAllHitboxes() end
	updateButtons()
end)

FlyButton.Activated:Connect(function()
	FlyEnabled = not FlyEnabled
	if not FlyEnabled then stopFly() end
	updateButtons()
end)

NoclipButton.Activated:Connect(function()
	NoclipEnabled = not NoclipEnabled
	noclipParts = {}
	noclipChar = nil
	updateButtons()
end)

PredButton.Activated:Connect(function()
	PredictionEnabled = not PredictionEnabled
	updateButtons()
end)

GravButton.Activated:Connect(function()
	GravityComp = not GravityComp
	updateButtons()
end)

for mode, btn in pairs(PartButtons) do
	btn.Activated:Connect(function()
		AimPartMode = mode
		ManualUntil = 0
		updateButtons()
	end)
end

FOVBox.FocusLost:Connect(function()
	local v = tonumber(FOVBox.Text)
	FOV = math.clamp(v or 180, 1, 360)
	FOVBox.Text = tostring(FOV)
end)

SmoothBox.FocusLost:Connect(function()
	local v = tonumber(SmoothBox.Text)
	Smoothness = math.clamp(v or 12, 1, 30)
	SmoothBox.Text = tostring(Smoothness)
end)

KeyButton.Activated:Connect(function()
	WaitingForKey = true
	updateButtons()
end)

PreviousButton.Activated:Connect(function() switchTarget(-1) end)
NextButton.Activated:Connect(function() switchTarget(1) end)

local function bindHold(btn, onDown, onUp)
	btn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Touch then
			onDown()
		end
	end)
	btn.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Touch then
			onUp()
		end
	end)
end

bindHold(UpButton,   function() flyUp = true end,   function() flyUp = false end)
bindHold(DownButton, function() flyDown = true end, function() flyDown = false end)

--===============================================================
--  TECLADO
--===============================================================
UIS.InputBegan:Connect(function(inputObj, processed)
	if UIS:GetFocusedTextBox() then return end
	if processed then return end

	if WaitingForKey and inputObj.UserInputType == Enum.UserInputType.Keyboard then
		AimKey = inputObj.KeyCode
		WaitingForKey = false
		updateButtons()
		return
	end

	if inputObj.KeyCode == AimKey then
		AimEnabled = not AimEnabled
		updateButtons()
	elseif inputObj.KeyCode == Enum.KeyCode.Z then
		switchTarget(-1)
	elseif inputObj.KeyCode == Enum.KeyCode.X then
		switchTarget(1)
	elseif inputObj.KeyCode == Enum.KeyCode.RightShift then
		setWindowVisible(not Panel.Visible)
	end
end)

--===============================================================
--  LOOPS
--===============================================================
RunService:BindToRenderStep("MAXI_AIM", Enum.RenderPriority.Camera.Value + 1, onAimStep)

local espClock, hitboxClock, uiClock = 0, 0, 0

RunService.Heartbeat:Connect(function(dt)
	uiClock += dt
	if uiClock >= 0.1 then
		uiClock = 0
		updateUiScale()
	end

	espClock += dt
	if espClock >= 0.15 then
		espClock = 0
		refreshESP()
	end

	hitboxClock += dt
	if hitboxClock >= 0.2 then
		hitboxClock = 0
		if HitboxEnabled then updateHitboxes() end
	end

	if FlyEnabled then updateFly() end
	if NoclipEnabled then updateNoclip(dt) end
end)

LocalPlayer.CharacterAdded:Connect(function()
	if not HitboxEnabled then restoreAllHitboxes() end
	scanNoclipParts()
end)

setPage(1)
updateButtons()
updateUiScale()
