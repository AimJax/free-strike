-- PROJECT STRIKE v0.1 - FPS Controller
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local player = Players.LocalPlayer
local sprint = game:GetService("ReplicatedStorage"):WaitForChild("StrikeSprint")
player.CameraMode = Enum.CameraMode.LockFirstPerson
UIS.MouseIconEnabled = false
local gui = Instance.new("ScreenGui")
gui.Name = "StrikeHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")
local function crosshair(x,y,w,h)
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5,0.5)
	line.Position = UDim2.new(0.5,x,0.5,y)
	line.Size = UDim2.fromOffset(w,h)
	line.BackgroundColor3 = Color3.fromRGB(80,255,160)
	line.BorderSizePixel = 0
	line.Parent = gui
end
crosshair(-9,0,8,2)
crosshair(9,0,8,2)
crosshair(0,-9,2,8)
crosshair(0,9,2,8)
crosshair(0,0,2,2)
local hp = Instance.new("TextLabel")
hp.Size = UDim2.fromOffset(145,44)
hp.Position = UDim2.new(0.04,0,0.76,0)
hp.BackgroundColor3 = Color3.fromRGB(20,25,35)
hp.TextColor3 = Color3.new(1,1,1)
hp.Font = Enum.Font.GothamBold
hp.TextSize = 22
hp.Text = "HP: --"
hp.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0,8)
corner.Parent = hp
local healthConnection
local function setup(character)
	if healthConnection then healthConnection:Disconnect() end
	local h = character:WaitForChild("Humanoid")
	if player.Character ~= character then return end
	sprint:FireServer(false)
	local function update() hp.Text = "HP: "..math.floor(h.Health) end
	update()
	healthConnection = h.HealthChanged:Connect(update)
end
player.CharacterAdded:Connect(setup)
if player.Character then task.spawn(setup,player.Character) end
CAS:BindAction("StrikeSprint",function(_,state)
	if state == Enum.UserInputState.Begin then
		sprint:FireServer(true)
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		sprint:FireServer(false)
	end
	return Enum.ContextActionResult.Sink
end,true,Enum.KeyCode.LeftShift,Enum.KeyCode.ButtonL3)
CAS:SetTitle("StrikeSprint","Sprint")
CAS:SetPosition("StrikeSprint",UDim2.new(0.75,0,0.4,0))
UIS.WindowFocusReleased:Connect(function() sprint:FireServer(false) end)
print("[PROJECT STRIKE] FPS Controller Ready!")
