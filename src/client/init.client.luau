--!strict
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Foundation")
local Net = require(Shared:WaitForChild("Net"))
local remote = Shared:WaitForChild(Net.name) :: RemoteEvent
local gui = Instance.new("ScreenGui")
gui.Name = "PulseRelay"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true

local white = Color3.fromRGB(241, 249, 255)
local muted = Color3.fromRGB(179, 199, 227)
local mint = Color3.fromRGB(91, 243, 203)
local ink = Color3.fromRGB(10, 19, 38)

local function panel(parent: Instance, size: UDim2, color: Color3, radius: number): Frame
	local box = Instance.new("Frame")
	box.Size, box.BackgroundColor3, box.BorderSizePixel = size, color, 0
	box.Parent = parent
	if radius > 0 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = box
	end
	return box
end

local backdrop = panel(gui, UDim2.fromScale(1, 1), white, 0)
local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new(Color3.fromRGB(29, 48, 85), ink)
gradient.Rotation = 70
gradient.Parent = backdrop
local board = panel(backdrop, UDim2.fromScale(0.88, 0.82), ink, 28)
board.AnchorPoint, board.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local bounds = Instance.new("UISizeConstraint")
bounds.MaxSize = Vector2.new(580, 500)
bounds.Parent = board
local border = Instance.new("UIStroke")
border.Color = Color3.fromRGB(62, 91, 132)
border.Parent = board

local function label(y: number, height: number, maxSize: number, color: Color3): TextLabel
	local item = Instance.new("TextLabel")
	item.Position, item.Size = UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, height)
	item.BackgroundTransparency = 1
	item.Font = Enum.Font.GothamBold
	item.TextScaled = true
	item.TextColor3, item.Text = color, ""
	local clamp = Instance.new("UITextSizeConstraint")
	clamp.MaxTextSize = maxSize
	clamp.Parent = item
	item.Parent = board
	return item
end

local header = label(0.07, 0.065, 20, mint)
local title = label(0.18, 0.115, 44, white)
local score = label(0.335, 0.13, 58, white)
local status = label(0.55, 0.075, 23, muted)
local hint = label(0.875, 0.06, 18, muted)
local track = panel(board, UDim2.fromScale(0.84, 0.03), Color3.fromRGB(47, 66, 99), 8)
track.Position = UDim2.fromScale(0.08, 0.49)
local fill = panel(track, UDim2.fromScale(0, 1), mint, 8)
local button = Instance.new("TextButton")
button.Position, button.Size = UDim2.fromScale(0.08, 0.67), UDim2.fromScale(0.84, 0.155)
button.TextColor3, button.BackgroundColor3 = ink, mint
button.Text, button.Font, button.TextScaled = "CHARGE", Enum.Font.GothamBold, true
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 16)
corner.Parent = button
local cap = Instance.new("UITextSizeConstraint")
cap.MaxTextSize = 28
cap.Parent = button
button.Parent = board
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function focus()
	if Input.GamepadEnabled and not GuiService.SelectedObject then
		GuiService.SelectedObject = button
	end
end
Input.GamepadConnected:Connect(focus)
focus()

local function value(name: string): number
	local attribute = remote:GetAttribute(name)
	return if typeof(attribute) == "number" then attribute else 0
end

local seenRound = 0
local acknowledgedUntil = 0
local previous = -1
local pulse: Tween? = nil
local function update()
	local id = value("RoundId")
	local phase = remote:GetAttribute("Phase")
	local current = value("Score")
	local goal = value("Target")
	local playing = phase == "Active"
	local won = phase == "Won"
	local left = math.max(0, math.ceil((value("EndsAt")) - workspace:GetServerTimeNow()))
	header.Text = string.format("PULSE RELAY   /   ROUND %02d", id)
	title.Text = if playing
		then "Power the relay"
		elseif won then "Relay online!"
		elseif phase == "Expired" then "Time’s up"
		else "Connecting…"
	score.Text = string.format("%d / %d", current, goal)
	status.Text = if playing
		then string.format("%ds left    •    %d online", left, value("Players"))
		else "Next round in " .. left .. "s"
	button.Text = if playing and os.clock() < acknowledgedUntil
		then "+1 CHARGE"
		elseif playing then "CHARGE"
		elseif won then "TEAM WIN"
		else "STANDBY"
	button.BackgroundColor3 = if playing or won then mint else muted
	hint.Text = if playing then "Tap together to fill the meter" else "A fresh target every round"
	if current ~= previous or id ~= seenRound then
		if pulse then
			pulse:Cancel()
		end
		local target = UDim2.fromScale(math.clamp(current / math.max(goal, 1), 0, 1), 1)
		if id ~= seenRound or current == 0 then
			fill.Size = target
		else
			local tween = TweenService:Create(fill, TweenInfo.new(0.12), { Size = target })
			pulse = tween
			tween:Play()
		end
		previous, seenRound = current, id
	end
end
button.Activated:Connect(function()
	if remote:GetAttribute("Phase") == "Active" then
		remote:FireServer(Net.action, seenRound)
	end
end)
remote.OnClientEvent:Connect(function(result: string, id: number)
	if result == "OK" and id == seenRound then
		acknowledgedUntil = os.clock() + 0.23
		update()
	end
end)
remote.AttributeChanged:Connect(update)
update()
while gui.Parent do
	task.wait(0.1)
	update()
end
