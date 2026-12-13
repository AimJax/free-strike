-- PROJECT STRIKE v0.1 - Training Arena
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
