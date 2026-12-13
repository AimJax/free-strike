-- PROJECT STRIKE v0.5 - FPS Controller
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
	player.CameraMode = Enum.CameraMode.LockFirstPerson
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

local gun = game:GetService("ReplicatedStorage"):WaitForChild("StrikeGun")
local RunService = game:GetService("RunService")
local ammo = Instance.new("TextLabel")
ammo.AnchorPoint = Vector2.new(1,0)
ammo.Position = UDim2.new(0.96,0,0.76,0)
ammo.Size = UDim2.fromOffset(165,44)
ammo.BackgroundColor3 = Color3.fromRGB(20,25,35)
ammo.TextColor3 = Color3.new(1,1,1)
ammo.Font = Enum.Font.GothamBold
ammo.TextScaled = true
ammo.Parent = gui
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0,8)
round.Parent = ammo
local function updateAmmo()
	ammo.Text = (player:GetAttribute("StrikeWeapon") or "...").." | "..(player:GetAttribute("StrikeReloading") and "Reload..." or tostring(player:GetAttribute("StrikeAmmo") or 0))
end
for _, key in {"StrikeWeapon","StrikeAmmo","StrikeReloading"} do
	player:GetAttributeChangedSignal(key):Connect(updateAmmo)
end
updateAmmo()
local hitmark = Instance.new("TextLabel")
hitmark.AnchorPoint = Vector2.new(0.5,0.5)
hitmark.Position = UDim2.fromScale(0.5,0.5)
hitmark.Size = UDim2.fromOffset(40,40)
hitmark.BackgroundTransparency = 1
hitmark.Text = "×"
hitmark.TextSize = 34
hitmark.TextColor3 = Color3.fromRGB(255,100,100)
hitmark.Visible = false
hitmark.Parent = gui
local hitId = 0
gun.OnClientEvent:Connect(function(kind)
	if kind ~= "Hit" then return end
	hitId += 1
	local id = hitId
	hitmark.Visible = true
	task.delay(0.15,function() if hitId == id then hitmark.Visible = false end end)
end)
local held = false
local nextFire = 0
local function fire()
	local phase = game:GetService("ReplicatedStorage"):GetAttribute("StrikePhase")
	if not player:GetAttribute("StrikeInRound") or (phase ~= "Live" and phase ~= "Practice") then return end
	local camera = workspace.CurrentCamera
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not camera or not h or h.Health <= 0 or player:GetAttribute("StrikeReloading") or (player:GetAttribute("StrikeAmmo") or 0) <= 0 then return end
	local rifle = player:GetAttribute("StrikeWeapon") == "Rifle"
	if time() < nextFire then return end
	nextFire = time() + (rifle and 0.14 or 0.34)
	gun:FireServer("Fire",camera.CFrame.LookVector)
	camera.CFrame *= CFrame.Angles(math.rad(rifle and 0.65 or 1.0),0,0)
end
CAS:BindAction("StrikeFire",function(_,state)
	if state == Enum.UserInputState.Begin then
		held = true
		fire()
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then held = false end
	return Enum.ContextActionResult.Sink
end,true,Enum.UserInputType.MouseButton1,Enum.KeyCode.ButtonR2)
CAS:SetTitle("StrikeFire","Fire")
CAS:SetPosition("StrikeFire",UDim2.new(0.75,0,0.15,0))
RunService.RenderStepped:Connect(function()
	if held and player:GetAttribute("StrikeWeapon") == "Rifle" then fire() end
end)
local function bind(name,title,position,action,value,...)
	CAS:BindAction(name,function(_,state)
		if state == Enum.UserInputState.Begin then gun:FireServer(action,value) end
		return Enum.ContextActionResult.Sink
	end,true,...)
	CAS:SetTitle(name,title)
	CAS:SetPosition(name,position)
end
bind("StrikeReload","Reload",UDim2.new(0.55,0,0.2,0),"Reload",nil,Enum.KeyCode.R,Enum.KeyCode.ButtonX)
bind("StrikeRifle","Rifle",UDim2.new(0.35,0,0.08,0),"Equip","Rifle",Enum.KeyCode.One,Enum.KeyCode.DPadUp)
bind("StrikePistol","Pistol",UDim2.new(0.55,0,0.08,0),"Equip","Pistol",Enum.KeyCode.Two,Enum.KeyCode.DPadDown)
UIS.WindowFocusReleased:Connect(function() held = false end)
player.CharacterAdded:Connect(function() held = false end)
-- Simple local-only placeholder weapon, not a finished animated viewmodel.
local view = Instance.new("Part")
view.Name = "StrikeViewmodel"
view.Size = Vector3.new(0.32,0.35,1.4)
view.Color = Color3.fromRGB(45,52,65)
view.Material = Enum.Material.Metal
view.Anchored = true
view.CanCollide = false
view.CanTouch = false
view.CanQuery = false
view.CastShadow = false
view.Parent = workspace
RunService:BindToRenderStep("StrikeViewmodel",Enum.RenderPriority.Camera.Value+1,function()
	local camera = workspace.CurrentCamera
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not camera or not h or h.Health <= 0 then view.Transparency = 1 return end
	view.Transparency = 0
	local rifle = player:GetAttribute("StrikeWeapon") == "Rifle"
	view.Size = Vector3.new(0.32,0.35,rifle and 1.4 or 0.65)
	view.CFrame = camera.CFrame * CFrame.new(0.65,-0.55,-1.25)
end)

-- Team HUD: reflects replicated team and live roster.
local Teams = game:GetService("Teams")
local teamHud = Instance.new("TextLabel")
teamHud.Name = "TeamHUD"
teamHud.AnchorPoint = Vector2.new(0.5,0)
teamHud.Position = UDim2.new(0.5,0,0.12,0)
teamHud.Size = UDim2.new(0.65,0,0,42)
teamHud.BackgroundColor3 = Color3.fromRGB(20,25,35)
teamHud.TextScaled = true
teamHud.Font = Enum.Font.GothamBold
teamHud.Parent = gui
local teamCorner = Instance.new("UICorner")
teamCorner.CornerRadius = UDim.new(0,8)
teamCorner.Parent = teamHud
local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 20
limit.Parent = teamHud
local function updateTeam()
	local a = Teams:FindFirstChild("Attackers")
	local d = Teams:FindFirstChild("Defenders")
	local team = player.Team
	teamHud.Text = (team and team.Name or "Menunggu tim").." | A "..(a and #a:GetPlayers() or 0).."/5 - D "..(d and #d:GetPlayers() or 0).."/5"
	teamHud.TextColor3 = team and team.TeamColor.Color or Color3.new(1,1,1)
end
player:GetPropertyChangedSignal("Team"):Connect(updateTeam)
task.spawn(function()
	while gui.Parent do
		updateTeam()
		task.wait(0.5)
	end
end)

local RS = game:GetService("ReplicatedStorage")
local roundHud = Instance.new("TextLabel")
roundHud.Name = "RoundHUD"
roundHud.AnchorPoint = Vector2.new(0.5,0)
roundHud.Position = UDim2.new(0.5,0,0.025,0)
roundHud.Size = UDim2.new(0.78,0,0,46)
roundHud.BackgroundColor3 = Color3.fromRGB(20,25,35)
roundHud.TextColor3 = Color3.new(1,1,1)
roundHud.TextScaled = true
roundHud.TextWrapped = true
roundHud.Font = Enum.Font.GothamBold
roundHud.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0,8)
corner.Parent = roundHud
local cap = Instance.new("UITextSizeConstraint")
cap.MaxTextSize = 20
cap.Parent = roundHud
local status = Instance.new("TextLabel")
status.AnchorPoint = Vector2.new(0.5,0.5)
status.Position = UDim2.fromScale(0.5,0.35)
status.Size = UDim2.new(0.75,0,0,42)
status.BackgroundTransparency = 0.2
status.BackgroundColor3 = Color3.fromRGB(20,25,35)
status.TextColor3 = Color3.new(1,1,1)
status.TextScaled = true
status.Font = Enum.Font.GothamBold
status.Parent = gui
local function updateRound()
	local phase = RS:GetAttribute("StrikePhase") or "Waiting"
	local seconds = RS:GetAttribute("StrikeTime") or 0
	local a,d = RS:GetAttribute("StrikeScoreA") or 0,RS:GetAttribute("StrikeScoreD") or 0
	local n = RS:GetAttribute("StrikeRound") or 0
	roundHud.Text = string.format("A %d  |  %02d:%02d  |  D %d   •   Ronde %d",a,math.floor(seconds/60),seconds%60,d,n)
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local dead = not h or h.Health<=0 or not player:GetAttribute("StrikeInRound")
	status.Visible = phase ~= "Live" or dead
	status.Text = phase == "Live" and "Menunggu ronde berikutnya..." or RS:GetAttribute("StrikeMessage") or "Menunggu pemain"
	if phase ~= "Live" and phase ~= "Practice" then held = false end
end
for _,key in {"StrikePhase","StrikeTime","StrikeScoreA","StrikeScoreD","StrikeRound","StrikeMessage"} do
	RS:GetAttributeChangedSignal(key):Connect(updateRound)
end
player:GetAttributeChangedSignal("StrikeInRound"):Connect(updateRound)
task.spawn(function()
	while gui.Parent do updateRound() task.wait(0.25) end
end)

-- Objective status HUD
local objectiveHud = Instance.new("TextLabel")
objectiveHud.Name = "ObjectiveHUD"
objectiveHud.AnchorPoint = Vector2.new(0.5,0)
objectiveHud.Position = UDim2.new(0.5,0,0.22,0)
objectiveHud.Size = UDim2.new(0.72,0,0,38)
objectiveHud.BackgroundColor3 = Color3.fromRGB(20,25,35)
objectiveHud.TextColor3 = Color3.fromRGB(255,205,90)
objectiveHud.Font = Enum.Font.GothamBold
objectiveHud.TextScaled = true
objectiveHud.TextWrapped = true
objectiveHud.Parent = gui
local objectiveCorner = Instance.new("UICorner")
objectiveCorner.CornerRadius = UDim.new(0,8)
objectiveCorner.Parent = objectiveHud
local objectiveLimit = Instance.new("UITextSizeConstraint")
objectiveLimit.MaxTextSize = 18
objectiveLimit.Parent = objectiveHud
local function updateObjectiveHud()
	local state = RS:GetAttribute("StrikeObjective")
	local carrier = RS:GetAttribute("StrikeCarrier")
	objectiveHud.Visible = RS:GetAttribute("StrikePhase") == "Live" and state ~= nil and state ~= "Idle"
	if state == "Carried" then
		objectiveHud.Text = carrier == player.UserId and "KAMU MEMBAWA SPIKE | E di Site A / B" or (player.Team and player.Team.Name == "Attackers" and "Spike dibawa rekan tim" or "Lindungi Site A dan B")
	elseif state == "Dropped" then
		objectiveHud.Text = "Spike terjatuh"
	elseif state == "Planted" then
		objectiveHud.Text = "SPIKE AKTIF | SITE "..(RS:GetAttribute("StrikeSite") or "?")
	elseif state == "Defused" then
		objectiveHud.Text = "SPIKE DINONAKTIFKAN"
	else
		objectiveHud.Text = ""
	end
end
for _,key in {"StrikeObjective","StrikeCarrier","StrikeSite","StrikePhase"} do
	RS:GetAttributeChangedSignal(key):Connect(updateObjectiveHud)
end
player:GetPropertyChangedSignal("Team"):Connect(updateObjectiveHud)
updateObjectiveHud()
