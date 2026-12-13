-- PROJECT STRIKE v0.2 - Training Arena
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local map = Instance.new("Model")
map.Name = "StrikeArena"
map.Parent = Workspace
local function part(name, size, position, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = position
	p.Color = color
	p.Material = Enum.Material.Concrete
	p.Anchored = true
	p.Parent = map
	return p
end
local grey = Color3.fromRGB(90,100,115)
local orange = Color3.fromRGB(200,130,65)
part("Floor", Vector3.new(150,1,150), Vector3.new(0,2,0), Color3.fromRGB(45,50,60))
for _, side in {-1,1} do
	part("Wall", Vector3.new(150,20,2), Vector3.new(0,12.5,side*75), grey)
	part("Wall", Vector3.new(2,20,150), Vector3.new(side*75,12.5,0), grey)
	part("MiddleWall", Vector3.new(4,12,45), Vector3.new(side*23,8.5,0), grey)
end
for _, pos in {Vector3.new(-45,6.5,-30),Vector3.new(45,6.5,-30),Vector3.new(-45,6.5,30),Vector3.new(45,6.5,30),Vector3.new(0,6.5,0),Vector3.new(-12,6.5,35),Vector3.new(12,6.5,-35)} do
	part("Cover", Vector3.new(8,8,8), pos, orange)
end
local spawn = Instance.new("SpawnLocation")
spawn.Name = "TrainingSpawn"
spawn.Size = Vector3.new(8,1,8)
spawn.Position = Vector3.new(0,3,60)
spawn.Anchored = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = map
local sprint = Instance.new("RemoteEvent")
sprint.Name = "StrikeSprint"
sprint.Parent = ReplicatedStorage
local last = {}
local function setup(player)
	player.RespawnLocation = spawn
	local function characterAdded(character)
		local h = character:WaitForChild("Humanoid", 10)
		if h then h.WalkSpeed = 16 end
	end
	player.CharacterAdded:Connect(characterAdded)
	if player.Character then task.spawn(characterAdded, player.Character) end
end
Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do setup(player) end
Players.PlayerRemoving:Connect(function(player) last[player] = nil end)
sprint.OnServerEvent:Connect(function(player, enabled)
	if typeof(enabled) ~= "boolean" then return end
	local now = time()
	if enabled and last[player] and now-last[player] < 0.1 then return end
	last[player] = now
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 then h.WalkSpeed = enabled and 23 or 16 end
end)
print("[PROJECT STRIKE] Arena Ready!")

-- Fictional game weapons; server owns ammo, hit checks and damage.
local gun = Instance.new("RemoteEvent")
gun.Name = "StrikeGun"
gun.Parent = ReplicatedStorage
local guns = {
	Pistol = {Magazine = 12, Damage = 25, Interval = 0.32, Reload = 1.4},
	Rifle = {Magazine = 30, Damage = 20, Interval = 0.12, Reload = 2}
}
local states = {}
local function sync(player, s)
	if player.Parent ~= Players then return end
	player:SetAttribute("StrikeWeapon", s.weapon)
	player:SetAttribute("StrikeAmmo", s.ammo[s.weapon])
	player:SetAttribute("StrikeReloading", s.reloading)
end
local function reset(player, character)
	local s = {character = character, weapon = "Rifle", ammo = {Pistol = 12, Rifle = 30}, reloading = false, lastShot = -100, lastSwitch = -100}
	states[player] = s
	sync(player, s)
end
local function register(player)
	player.CharacterAdded:Connect(function(character) reset(player, character) end)
	if player.Character then reset(player, player.Character) end
end
Players.PlayerAdded:Connect(register)
for _, player in Players:GetPlayers() do register(player) end
Players.PlayerRemoving:Connect(function(player) states[player] = nil end)
local targets = Instance.new("Folder")
targets.Name = "PracticeTargets"
targets.Parent = map
for _, pos in {Vector3.new(-12,5,12),Vector3.new(12,5,12),Vector3.new(0,5,-18),Vector3.new(-42,5,8),Vector3.new(42,5,8)} do
	local target = part("PracticeTarget", Vector3.new(3,5,1), pos, Color3.fromRGB(230,80,90))
	target.Parent = targets
	target:SetAttribute("HP",100)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(100,32)
	gui.StudsOffset = Vector3.new(0,3.5,0)
	gui.AlwaysOnTop = false
	gui.Parent = target
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1,1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1,1,1)
	label.TextScaled = true
	label.Text = "100 HP"
	label.Parent = gui
	target:GetAttributeChangedSignal("HP"):Connect(function()
		label.Text = tostring(target:GetAttribute("HP")).." HP"
	end)
end
local Debris = game:GetService("Debris")
gun.OnServerEvent:Connect(function(player, action, value)
	local s = states[player]
	local character = player.Character
	local h = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if not s or s.character ~= character or not h or h.Health <= 0 or not head then return end
	local config = guns[s.weapon]
	local now = time()
	if action == "Equip" then
		if typeof(value) ~= "string" or not guns[value] or s.weapon == value or now-s.lastSwitch < 0.25 then return end
		s.lastSwitch = now
		s.weapon = value
		s.reloading = false
		s.reloadToken = nil
		sync(player,s)
	elseif action == "Reload" then
		if s.reloading or s.ammo[s.weapon] >= config.Magazine then return end
		s.reloading = true
		local weapon = s.weapon
		local token = {}
		s.reloadToken = token
		sync(player,s)
		task.delay(config.Reload,function()
			if states[player] ~= s or s.reloadToken ~= token or player.Character ~= character or h.Health <= 0 then return end
			s.ammo[weapon] = guns[weapon].Magazine
			s.reloading = false
			s.reloadToken = nil
			sync(player,s)
		end)
	elseif action == "Fire" then
		if typeof(value) ~= "Vector3" or not (value.Magnitude > 0.99 and value.Magnitude < 1.01) then return end
		if s.reloading or s.ammo[s.weapon] <= 0 or now-s.lastShot < config.Interval or now-s.lastSwitch < 0.25 then return end
		s.lastShot = now
		s.ammo[s.weapon] -= 1
		sync(player,s)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {character}
		local origin = head.Position
		local hit = Workspace:Raycast(origin,value.Unit*250,params)
		local endpoint = hit and hit.Position or origin+value.Unit*250
		local length = (endpoint-origin).Magnitude
		if length > 0.1 then
			local tracer = Instance.new("Part")
			tracer.Name = "StrikeTracer"
			tracer.Size = Vector3.new(0.06,0.06,length)
			tracer.CFrame = CFrame.lookAt((origin+endpoint)/2,endpoint)
			tracer.Anchored = true
			tracer.CanCollide = false
			tracer.CanTouch = false
			tracer.CanQuery = false
			tracer.Material = Enum.Material.Neon
			tracer.Color = Color3.fromRGB(255,220,100)
			tracer.Parent = map
			Debris:AddItem(tracer,0.07)
		end
		if hit and hit.Instance.Parent == targets then
			local target = hit.Instance
			local hp = target:GetAttribute("HP")
			if hp and hp > 0 then
				hp = math.max(0,hp-config.Damage)
				target:SetAttribute("HP",hp)
				gun:FireClient(player,"Hit")
				if hp == 0 then
					target.Transparency = 0.8
					target.CanCollide = false
					target.CanQuery = false
					task.delay(2,function()
						if target.Parent then
							target:SetAttribute("HP",100)
							target.Transparency = 0
							target.CanCollide = true
							target.CanQuery = true
						end
					end)
				end
			end
		end
	end
end)
print("[PROJECT STRIKE] Gun System Ready!")
