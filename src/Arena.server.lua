-- PROJECT STRIKE v0.9.22 - Foundry
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
Players.CharacterAutoLoads = false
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
-- FOUNDRY: original industrial greybox with open circulation.
local Lighting = game:GetService("Lighting")
Lighting.ClockTime = 15.5
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(95,105,120)
Lighting.OutdoorAmbient = Color3.fromRGB(125,135,145)
local concrete = Color3.fromRGB(116,125,132)
local dark = Color3.fromRGB(48,59,68)
local steel = Color3.fromRGB(65,87,100)
local amber = Color3.fromRGB(211,153,72)
local teal = Color3.fromRGB(57,181,168)
local function block(name,x,z,w,d,h,color,material)
	local p = part(name,Vector3.new(w,h,d),Vector3.new(x,2.5+h/2,z),color)
	p.Material = material or Enum.Material.Concrete
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end
local function decor(name,size,pos,color,material)
	local p = part(name,size,pos,color)
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end
local floor = part("FoundryFloor",Vector3.new(150,1,150),Vector3.new(0,2,0),dark)
floor.Material = Enum.Material.Concrete
floor.TopSurface = Enum.SurfaceType.Smooth
for _,side in {-1,1} do
	block("OuterWall",0,side*75,150,2,24,concrete)
	block("OuterWall",side*75,0,2,150,24,concrete)
	-- Two building wings separate the three main routes, with cross passages.
	for _,z in {-18,18} do
		local x = side*25
		block("WarehouseWing",x,z,17,24,16,steel,Enum.Material.Metal)
		decor("FacadeStripe",Vector3.new(17.1,0.7,24.1),Vector3.new(x,14,z),amber)
		decor("RoofTrim",Vector3.new(18,0.5,25),Vector3.new(x,18.7,z),dark,Enum.Material.Metal)
	end
	-- Site cover stays outside the plant marker at x +/-43, z -38.
	block("SiteCrate",side*55,-41,8,10,7,amber,Enum.Material.Metal)
	block("SiteCrate",side*36,-49,8,6,6,steel,Enum.Material.Metal)
	block("MainContainer",side*54,19,12,20,9,steel,Enum.Material.Metal)
	block("MainCover",side*42,35,7,7,5,amber,Enum.Material.Metal)
	-- Open spawn plazas and short cover near the approaches.
	block("SpawnCover",side*17,45,8,6,6,concrete)
	block("BackCover",side*16,-50,6,6,5,concrete)
	for _,z in {-58,58} do
		decor("FloorGuide",Vector3.new(18,0.06,0.35),Vector3.new(side*43,2.54,z),teal,Enum.Material.Neon)
	end
end
block("MidCover",0,0,8,7,5,amber,Enum.Material.Metal)
block("MidCover",-8,27,5,5,5,steel)
block("MidCover",8,-27,5,5,5,steel)
local function sign(text,x,z)
	local p = decor("RouteSign",Vector3.new(1,1,1),Vector3.new(x,9,z),teal)
	p.Transparency=1
	local gui=Instance.new("BillboardGui")
	gui.Size=UDim2.fromOffset(150,34)
	gui.MaxDistance=65
	gui.Parent=p
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1)
	label.BackgroundColor3=dark
	label.BackgroundTransparency=0.15
	label.TextColor3=Color3.fromRGB(220,245,245)
	label.Font=Enum.Font.GothamBold
	label.TextScaled=true
	label.Text=text
	label.Parent=gui
end
sign("A MAIN",-44,28)
sign("B MAIN",44,28)
sign("MID",0,18)
sign("ROTATION",0,-45)
sign("FOUNDRY",0,63)
local Teams = game:GetService("Teams")
local function createTeam(name, color)
	local team = Instance.new("Team")
	team.Name = name
	team.TeamColor = BrickColor.new(color)
	team.AutoAssignable = false
	team.Parent = Teams
	return team
end
local attackers = createTeam("Attackers", "Bright red")
local defenders = createTeam("Defenders", "Bright blue")
local function teamSpawn(team, z)
	local p = Instance.new("SpawnLocation")
	p.Name = team.Name .. "Spawn"
	p.Size = Vector3.new(20,1,8)
	p.Position = Vector3.new(0,3,z)
	p.Anchored = true
	p.Neutral = false
	p.TeamColor = team.TeamColor
	p.BrickColor = team.TeamColor
	p.AllowTeamChangeOnTouch = false
	p.Duration = 0
	p.Parent = map
	return p
end
local redSpawn = teamSpawn(attackers,60)
local blueSpawn = teamSpawn(defenders,-60)
local sprint = Instance.new("RemoteEvent")
sprint.Name = "StrikeSprint"
sprint.Parent = ReplicatedStorage
local last = {}
local sliding, slideReady, sprinting = {}, {}, {}
local slide = Instance.new("RemoteEvent")
slide.Name="StrikeSlide"
slide.Parent=ReplicatedStorage
local phase = "Waiting"
local liveDeadline = 0
local roundEpoch = 0
local buyOpen = false
local roster = {}
local loading = {}
local scoreA, scoreD, roundNumber = 0, 0, 0
local credits = {}
local agents = {Phantom=18,Volt=12,Pulse=20,Echo=18}
local agentChoice, abilityReady = {}, {}
local ability = Instance.new("RemoteEvent")
ability.Name = "StrikeAbility"
ability.Parent = ReplicatedStorage
local effects = Instance.new("Folder")
effects.Name = "AgentEffects"
effects.Parent = map
local function resetAbility(p)
	abilityReady[p]=0
	p:SetAttribute("StrikeAbilityReady",0)
end
local START_CREDITS, MAX_CREDITS = 800, 9000
local function setCredits(p, value)
	credits[p] = math.clamp(value,0,MAX_CREDITS)
	if p.Parent == Players then p:SetAttribute("StrikeCredits",credits[p]) end
end
local function loadForRound(player)
	if loading[player] or player.Parent ~= Players then return end
	loading[player] = true
	task.spawn(function()
		local ok, err = pcall(function() player:LoadCharacterAsync() end)
		loading[player] = nil
		if not ok then warn("[STRIKE] Spawn failed: "..tostring(err)) end
	end)
end
local function stopSlide(p)
	local s=sliding[p]
	if not s then return end
	sliding[p]=nil
	if p.Parent==Players then
		p:SetAttribute("StrikeSlideExitSpeed",sprinting[p] and 28 or 16)
		p:SetAttribute("StrikeSliding",false)
	end
	if s.root.Parent and s.h.Health>0 then
		s.h.WalkSpeed=(phase=="Live" or phase=="Practice") and (sprinting[p] and 28 or 16) or 0
		s.h.AutoRotate=s.autoRotate
	end
end
local function setup(player)
	local a, d = #attackers:GetPlayers(), #defenders:GetPlayers()
	if a >= 5 and d >= 5 then
		player:Kick("Server penuh: maksimal 10 pemain.")
		return
	end
	local team = (a < 5 and (a <= d or d >= 5)) and attackers or defenders
	player.Team = team
	player.Neutral = false
	player.RespawnLocation = team == attackers and redSpawn or blueSpawn
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player
	for _, name in {"Kills","Deaths"} do
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = stats
	end
	local function characterAdded(character)
		stopSlide(player)
		sprinting[player]=nil
		player:SetAttribute("StrikeSprinting",false)
		slideReady[player]=0
		player:SetAttribute("StrikeSliding",false)
		player:SetAttribute("StrikeSlideReady",0)
		local h = character:WaitForChild("Humanoid", 10)
		if not h or player.Character ~= character then return end
		h.WalkSpeed = 16
		local root = character:WaitForChild("HumanoidRootPart",10)
		if root and player.Character == character then
			local p = player.RespawnLocation
			if p then
				local members = player.Team:GetPlayers()
				table.sort(members,function(a,b) return a.UserId<b.UserId end)
				local index = table.find(members,player) or 1
				local pos = p.Position + Vector3.new((index-3)*4,4,0)
				character:PivotTo(CFrame.lookAt(pos,pos+Vector3.new(0,0,player.Team==attackers and -1 or 1)))
			end
			h.WalkSpeed = phase == "Prep" and 0 or 16
			root.Anchored = phase == "Prep" or phase == "Result"
		end
		h.Died:Connect(function()
			stopSlide(player)
			if roster[player] and phase == "Live" then stats.Deaths.Value += 1 end
		end)
	end
	player.CharacterAdded:Connect(characterAdded)
	if player.Character then task.spawn(characterAdded, player.Character) end
	setCredits(player,START_CREDITS)
	agentChoice[player]="Phantom"
	player:SetAttribute("StrikeAgent","Phantom")
	resetAbility(player)
	player:SetAttribute("StrikeInRound",false)
	player:SetAttribute("StrikeSprinting",false)
end
Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do setup(player) end
Players.PlayerRemoving:Connect(function(player) stopSlide(player) sliding[player]=nil slideReady[player]=nil sprinting[player]=nil last[player] = nil roster[player] = nil loading[player] = nil credits[player] = nil agentChoice[player]=nil abilityReady[player]=nil end)
sprint.OnServerEvent:Connect(function(player, enabled)
	if typeof(enabled) ~= "boolean" or (phase ~= "Live" and phase ~= "Practice") or not roster[player] then return end
	local now = time()
	if enabled and last[player] and now-last[player] < 0.1 then return end
	last[player] = now
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 then
		sprinting[player]=enabled
		player:SetAttribute("StrikeSprinting",enabled)
		if not sliding[player] then h.WalkSpeed = enabled and 28 or 16 end
	end
end)
-- Short arcade slide; server owns movement while active.
slide.OnServerEvent:Connect(function(p,requested)
	if not roster[p] or (phase~="Live" and phase~="Practice") or sliding[p] then return end
	local now=Workspace:GetServerTimeNow()
	if now<(slideReady[p] or 0) then return end
	local char=p.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	local root=char and char:FindFirstChild("HumanoidRootPart")
	if not h or h.Health<=0 or not root or root.Anchored then return end
	local ground=RaycastParams.new()
	ground.FilterType=Enum.RaycastFilterType.Exclude
	ground.FilterDescendantsInstances={char}
	ground.RespectCanCollide=true
	local groundDistance=math.max(3.5,h.HipHeight+root.Size.Y/2+0.8)
	if h.FloorMaterial==Enum.Material.Air and not Workspace:Raycast(root.Position,Vector3.new(0,-groundDistance,0),ground) then
		slide:FireClient(p,"Rejected","Slide hanya di tanah")
		return
	end
	-- Use the ordinary Humanoid movement controller, not a competing physics motor.
	if typeof(requested)~="Vector3" or not (requested.Magnitude>0.8 and requested.Magnitude<1.2) then return end
	local dir=Vector3.new(requested.X,0,requested.Z)
	if dir.Magnitude<0.5 then return end
	dir=dir.Unit
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={char}
	params.RespectCanCollide=true
	local function blocked()
		return Workspace:Blockcast(root.CFrame+Vector3.new(0,0.45,0),Vector3.new(2.2,1.8,2.2),dir*1.6,params)~=nil
	end
	if blocked() then return end
	local duration=1.5
	local s={root=root,h=h,autoRotate=h.AutoRotate}
	sliding[p]=s
	slideReady[p]=now+3
	p:SetAttribute("StrikeSlideReady",now+3)
	p:SetAttribute("StrikeSlideDirection",dir)
	p:SetAttribute("StrikeSlideStart",now)
	p:SetAttribute("StrikeSlideDuration",duration)
	p:SetAttribute("StrikeSlideExitSpeed",sprinting[p] and 28 or 16)
	h.WalkSpeed=44
	p:SetAttribute("StrikeSliding",true)
	-- Client supplies the direction each render frame; server owns approval,
	-- duration, maximum speed, cooldown and collision cancellation.
	while sliding[p]==s and Workspace:GetServerTimeNow()-now<duration do
		if not roster[p] or (phase~="Live" and phase~="Practice") or p.Character~=char or h.Health<=0 or root.Anchored then break end
		if Workspace:GetServerTimeNow()-now>0.15 and h.FloorMaterial==Enum.Material.Air and not Workspace:Raycast(root.Position,Vector3.new(0,-groundDistance,0),ground) then break end
		if blocked() then break end
		local t=math.clamp((Workspace:GetServerTimeNow()-now)/duration,0,1)
		local u=math.clamp((t-0.2)/0.8,0,1)
		local finish=sprinting[p] and 28 or 16
		h.WalkSpeed=44+(finish-44)*u*u*(3-2*u)
		p:SetAttribute("StrikeSlideExitSpeed",finish)
		task.wait(0.08)
	end
	if sliding[p]==s then stopSlide(p) end
end)
print("[PROJECT STRIKE] Arena Ready!")

-- Fictional game weapons; server owns ammo, hit checks and damage.
local gun = Instance.new("RemoteEvent")
gun.Name = "StrikeGun"
gun.Parent = ReplicatedStorage
local guns = {
	Melee = {Magazine=1, Damage=40, Interval=0.65, Reload=0, Range=6},
	Pistol = {Magazine = 12, Damage = 25, Interval = 0.32, Reload = 1.4},
	Rifle = {Magazine = 30, Damage = 20, Interval = 0.12, Reload = 2, Price = 2000}
}
local states = {}
local function sync(player, s)
	if player.Parent ~= Players then return end
	player:SetAttribute("StrikeOwnRifle",s.owned.Rifle == true)
	player:SetAttribute("StrikeWeapon", s.weapon)
	player:SetAttribute("StrikeAmmo", s.ammo[s.weapon])
	player:SetAttribute("StrikeReloadStart",s.reloadStart or 0)
	player:SetAttribute("StrikeReloadDuration",s.reloading and guns[s.weapon].Reload or 0)
	player:SetAttribute("StrikeReloading", s.reloading)
end
local function reset(player, character)
	resetAbility(player)
	local practice = phase == "Practice"
	local s = {character = character, weapon = practice and "Rifle" or "Pistol", owned = {Pistol=true,Rifle=practice,Melee=true}, ammo = {Pistol = 12, Rifle = 30,Melee=1}, reloading = false, lastShot = -100, lastSwitch = -100}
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
for _, pos in {Vector3.new(-11,5,12),Vector3.new(11,5,12),Vector3.new(0,5,-18),Vector3.new(-44,5,2),Vector3.new(44,5,2)} do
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
-- Stylized moving training robots. Only present in Practice, never counted in PvP.
local bots=Instance.new("Folder")
bots.Name="PracticeBots"
bots.Parent=map
local botSlots={Vector3.new(-10,5,34),Vector3.new(10,5,34),Vector3.new(0,5,-30)}
local botReady={}
local function spawnBot(i)
	local bot=Instance.new("Model")
	bot.Name="Training Bot "..i
	local function limb(name,size,offset,color)
		local p=Instance.new("Part")
		p.Name=name p.Size=size p.Color=color
		p.Anchored=true p.CanCollide=false p.CanTouch=false
		p.Position=botSlots[i]+offset
		p.Parent=bot
		return p
	end
	local body=limb("Torso",Vector3.new(2,2,1),Vector3.zero,Color3.fromRGB(126,58,61))
	bot.PrimaryPart=body
	limb("Head",Vector3.new(1.3,1.3,1.3),Vector3.new(0,1.65,0),Color3.fromRGB(220,140,90))
	for _,sign in {-1,1} do
		limb("Arm",Vector3.new(0.65,1.9,0.75),Vector3.new(sign*1.4,0,0),body.Color)
		limb("Leg",Vector3.new(0.8,1.45,0.85),Vector3.new(sign*0.53,-1.65,0),Color3.fromRGB(49,57,68))
	end
	bot:SetAttribute("HP",100)
	bot:SetAttribute("Slot",i)
	local board=Instance.new("BillboardGui")
	board.Size=UDim2.fromOffset(120,30) board.StudsOffset=Vector3.new(0,2.6,0)
	board.Parent=body
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1) label.BackgroundTransparency=1 label.TextScaled=true
	label.TextColor3=Color3.new(1,1,1) label.Text="BOT | 100 HP" label.Parent=board
	bot:GetAttributeChangedSignal("HP"):Connect(function() label.Text="BOT | "..bot:GetAttribute("HP").." HP" end)
	bot.Parent=bots
end
task.spawn(function()
	while map.Parent do
		if phase=="Practice" then
			for i,pos in botSlots do
				local bot=bots:FindFirstChild("Training Bot "..i)
				if not bot and time()>=(botReady[i] or 0) then spawnBot(i) end
				if bot and bot.PrimaryPart then
					local nextPos=pos+Vector3.new(math.sin(time()*1.4+i)*4,0,0)
					bot:PivotTo(CFrame.new(nextPos)*CFrame.Angles(0,math.sin(time()+i)*0.35,0))
				end
			end
		else
			bots:ClearAllChildren()
			table.clear(botReady)
		end
		task.wait(0.05)
	end
end)
local function beginReload(player,s,character,h)
	if s.weapon=="Melee" or s.reloading or s.ammo[s.weapon]>=guns[s.weapon].Magazine then return end
	s.reloading=true
	s.reloadStart=Workspace:GetServerTimeNow()
	local weapon=s.weapon
	local token={}
	s.reloadToken=token
	sync(player,s)
	task.delay(guns[weapon].Reload,function()
		if states[player]~=s or s.reloadToken~=token or player.Character~=character or h.Health<=0 then return end
		if not roster[player] or (phase~="Prep" and phase~="Live" and phase~="Practice") then
			s.reloading=false
			s.reloadToken=nil
			sync(player,s)
			return
		end
		s.ammo[weapon]=guns[weapon].Magazine
		s.reloading=false
		s.reloadToken=nil
		sync(player,s)
	end)
end
gun.OnServerEvent:Connect(function(player, action, value)
	local s = states[player]
	local character = player.Character
	local h = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if (phase~="Prep" and phase~="Live" and phase~="Practice") or not roster[player] or not s or s.character ~= character or not h or h.Health <= 0 or not head or player.Neutral or not player.Team then return end
	local config = guns[s.weapon]
	local now = time()
	if action == "Buy" then
		if phase ~= "Prep" or not buyOpen or value ~= "Rifle" then return end
		if s.owned.Rifle then gun:FireClient(player,"Shop","Rifle sudah dimiliki") return end
		local balance = credits[player] or 0
		if balance < guns.Rifle.Price then gun:FireClient(player,"Shop","Credits tidak cukup") return end
		setCredits(player,balance-guns.Rifle.Price)
		s.owned.Rifle = true
		s.weapon = "Rifle"
		s.reloading = false
		s.reloadToken = nil
		s.lastSwitch = now
		sync(player,s)
		gun:FireClient(player,"Shop","Rifle dibeli!")
	elseif action == "Equip" then
		if typeof(value) ~= "string" or not guns[value] or not s.owned[value] or s.weapon == value or now-s.lastSwitch < 0.25 then return end
		s.lastSwitch = now
		s.weapon = value
		s.reloading = false
		s.reloadToken = nil
		sync(player,s)
	elseif action == "Reload" then
		beginReload(player,s,character,h)
	elseif action == "Fire" then
		if not roster[player] or (phase ~= "Live" and phase ~= "Practice") then return end
		if typeof(value) ~= "table" then return end
		local direction, cameraOrigin = value.direction, value.origin
		if typeof(direction) ~= "Vector3" or not (direction.Magnitude > 0.99 and direction.Magnitude < 1.01) then return end
		if typeof(cameraOrigin) ~= "Vector3" or not ((cameraOrigin-head.Position).Magnitude <= 2.5) then return end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {character}
		local cameraOffset = cameraOrigin-head.Position
		if cameraOffset.Magnitude > 0.05 and Workspace:Raycast(head.Position,cameraOffset,params) then return end
		if s.reloading or s.ammo[s.weapon] <= 0 or now-s.lastShot < config.Interval or now-s.lastSwitch < 0.25 then return end
		s.lastShot = now
		if s.weapon~="Melee" then
			s.ammo[s.weapon] -= 1
			sync(player,s)
			if s.ammo[s.weapon]==0 then beginReload(player,s,character,h) end
		end
		-- Camera ray defines the crosshair target; a second server ray
		-- prevents the camera offset from bypassing solid cover.
		local origin = head.Position
		local range=config.Range or 250
		local cameraHit = Workspace:Raycast(cameraOrigin,direction.Unit*range,params)
		local aimPoint = cameraHit and cameraHit.Position or cameraOrigin+direction.Unit*range
		local toAim = aimPoint-origin
		local hit = cameraHit
		if toAim.Magnitude>0.01 then
			local obstruction=Workspace:Raycast(origin,toAim,params)
			if obstruction then hit=obstruction end
		end
		local endpoint = hit and hit.Position or aimPoint
		if s.weapon=="Melee" and hit then
			gun:FireClient(player,"MeleeImpact",endpoint,s.weapon)
		end
		-- The shooter draws from their local viewmodel muzzle, not the head.
		gun:FireClient(player,"Shot",endpoint,s.weapon)
		for _,observer in Players:GetPlayers() do
			if observer~=player and s.weapon~="Melee" then
				gun:FireClient(observer,"Tracer",origin,endpoint)
			end
		end
		if hit then
			local model = hit.Instance:FindFirstAncestorOfClass("Model")
			local victim = model and Players:GetPlayerFromCharacter(model)
			local victimHumanoid = victim and model:FindFirstChildOfClass("Humanoid")
			if phase == "Live" and victim and roster[victim] and victim ~= player and not victim.Neutral and victim.Team and victim.Team ~= player.Team and victimHumanoid and victimHumanoid.Health > 0 then
				local before = victimHumanoid.Health
				victimHumanoid:TakeDamage(config.Damage)
				if victimHumanoid.Health < before then
					gun:FireClient(player,"Hit")
					if victimHumanoid.Health <= 0 then
						local stats = player:FindFirstChild("leaderstats")
						local kills = stats and stats:FindFirstChild("Kills")
						if kills then kills.Value += 1 end
						setCredits(player,(credits[player] or 0)+200)
						gun:FireAllClients("Kill",player.Name,victim.Name,s.weapon)
					end
				end
			end
		end
		if phase=="Practice" and hit and hit.Instance.Parent.Parent==bots then
			local bot=hit.Instance.Parent
			local hp=math.max(0,(bot:GetAttribute("HP") or 0)-config.Damage)
			bot:SetAttribute("HP",hp)
			gun:FireClient(player,"Hit")
			if hp==0 then
				botReady[bot:GetAttribute("Slot")]=time()+2
				bot:Destroy()
			end
		end
		if phase == "Practice" and hit and hit.Instance.Parent == targets then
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
					local epoch=roundEpoch
					task.delay(2,function()
						if target.Parent and epoch==roundEpoch then
							target:SetAttribute("HP",100)
							target.Transparency = phase == "Practice" and 0 or 1
							target.CanCollide = phase == "Practice"
							target.CanQuery = phase == "Practice"
						end
					end)
				end
			end
		end
	end
end)
print("[PROJECT STRIKE] Gun System Ready!")

-- Round lifecycle. Solo practice remains available without a second player.
local ROUND_TIME, PREP_TIME, WIN_SCORE = 90, 20, 5
-- Abstract in-game objective, no physical explosive simulation.
local OBJECTIVE_TIME = 35
local objective = {state="Idle", carrier=nil, deadline=0, site="", defused=false}
local sites = {}
local function objectivePrompt(parent, name, text)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = text
	p.ObjectText = "Spike"
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonB
	p.RequiresLineOfSight = true
	p.MaxActivationDistance = 9
	p.HoldDuration = 0
	p.Enabled = false
	p.Parent = parent
	return p
end
for _,data in {{"A",-43},{"B",43}} do
	local zone = part("Site"..data[1],Vector3.new(20,0.12,20),Vector3.new(data[2],2.58,-38),Color3.fromRGB(80,205,175))
	zone.Material = Enum.Material.Neon
	zone.Transparency = 0.65
	zone.CanCollide = false
	zone.CanTouch = false
	zone.CanQuery = false
	local marker = part("SiteMarker"..data[1],Vector3.new(1,1,1),Vector3.new(data[2],3.5,-38),Color3.fromRGB(80,205,175))
	marker.Transparency = 1
	marker.CanCollide = false
	marker.CanTouch = false
	marker.CanQuery = false
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(100,50)
	board.StudsOffset = Vector3.new(0,5,0)
	board.MaxDistance = 100
	board.Parent = marker
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1,1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(80,255,200)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = "SITE "..data[1]
	label.Parent = board
	table.insert(sites,{name=data[1],marker=marker,prompt=objectivePrompt(marker,"Plant","Plant")})
end
local spike = part("ObjectiveSpike",Vector3.new(1.5,1.5,1.5),Vector3.new(0,4,0),Color3.fromRGB(255,190,70))
spike.Material = Enum.Material.Neon
spike.CanCollide = false
spike.CanTouch = false
spike.CanQuery = false
spike.Transparency = 1
local pickup = objectivePrompt(spike,"Pickup","Ambil Spike")
local defuse = objectivePrompt(spike,"Defuse","Defuse")
local function living(p)
	local h = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	local root = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	return p and p.Parent == Players and roster[p] and h and h.Health>0 and root or nil
end
local function updateObjective()
	ReplicatedStorage:SetAttribute("StrikeObjective",objective.state)
	ReplicatedStorage:SetAttribute("StrikeSite",objective.site)
	ReplicatedStorage:SetAttribute("StrikeCarrier",objective.carrier and objective.carrier.UserId or 0)
	for _,site in sites do site.prompt.Enabled = phase=="Live" and objective.state=="Carried" end
	pickup.Enabled = phase=="Live" and objective.state=="Dropped"
	defuse.Enabled = phase=="Live" and objective.state=="Planted"
	spike.Transparency = (objective.state=="Dropped" or objective.state=="Planted") and 0 or 1
end
local function clearObjective()
	objective = {state="Idle",carrier=nil,deadline=0,site="",defused=false}
	updateObjective()
end
local function assignObjective()
	for p in pairs(roster) do
		if p.Team==attackers and living(p) then
			objective.state="Carried"
			objective.carrier=p
			objective.lastPosition=p.Character.HumanoidRootPart.Position
			break
		end
	end
	updateObjective()
end
local function near(p,pos,team)
	local root = living(p)
	if phase~="Live" or p.Team~=team or not root or (root.Position-pos).Magnitude>9 then return false end
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={p.Character}
	return Workspace:Raycast(root.Position,pos-root.Position,params)==nil
end
for _,site in sites do
	site.prompt.Triggered:Connect(function(p)
		if time()>=liveDeadline or objective.state~="Carried" or objective.carrier~=p or not near(p,site.marker.Position,attackers) then return end
		objective.state="Planted"
		objective.site=site.name
		objective.carrier=nil
		objective.deadline=time()+OBJECTIVE_TIME
		spike.Position=site.marker.Position
		updateObjective()
	end)
end
pickup.Triggered:Connect(function(p)
	if objective.state~="Dropped" or not near(p,spike.Position,attackers) then return end
	objective.state="Carried"
	objective.carrier=p
	objective.lastPosition=p.Character.HumanoidRootPart.Position
	updateObjective()
end)
defuse.Triggered:Connect(function(p)
	if objective.state~="Planted" or time()>=objective.deadline or not near(p,spike.Position,defenders) then return end
	objective.defused=true
	objective.state="Defused"
	updateObjective()
end)
local function tickObjective()
	if objective.state=="Carried" then
		local root=living(objective.carrier)
		if root then
			local pos=root.Position
			objective.lastPosition=Vector3.new(math.clamp(pos.X,-70,70),3.5,math.clamp(pos.Z,-70,70))
		else
			spike.Position=objective.lastPosition or Vector3.new(0,3.5,60)
			objective.carrier=nil
			objective.state="Dropped"
			updateObjective()
		end
	end
end
-- Game-only abilities. Server validates phase, living character and cooldown.
ability.OnServerEvent:Connect(function(p,action,value)
	local root=living(p)
	if not root then return end
	if action=="Select" then
		if (phase~="Practice" and (phase~="Prep" or not buyOpen)) or typeof(value)~="string" or not agents[value] then return end
		agentChoice[p]=value
		p:SetAttribute("StrikeAgent",value)
		-- Selecting again cannot bypass the cooldown in practice.
		return
	end
	if action~="Use" or (phase~="Live" and phase~="Practice") then return end
	local now=Workspace:GetServerTimeNow()
	if now<(abilityReady[p] or 0) then return end
	local name=agentChoice[p] or "Phantom"
	local char=p.Character
	local h=char:FindFirstChildOfClass("Humanoid")
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={char,effects}
	local forward=root.CFrame.LookVector
	if name=="Pulse" then
		if h.Health>=h.MaxHealth then return end
		h.Health=math.min(h.MaxHealth,h.Health+35)
	elseif name=="Volt" then
		local direction=Vector3.new(forward.X,0,forward.Z)
		if direction.Magnitude<0.1 then return end
		direction=direction.Unit
		local hit=Workspace:Blockcast(root.CFrame,Vector3.new(2.5,3,2.5),direction*12,params)
		local distance=hit and math.max(0,hit.Distance-1) or 12
		if distance<1 then return end
		local dest=root.Position+direction*distance
		if math.abs(dest.X)>70 or math.abs(dest.Z)>70 then return end
		char:PivotTo(char:GetPivot()+direction*distance)
	elseif name=="Phantom" then
		local hit=Workspace:Raycast(root.Position,forward*15,params)
		local distance=hit and math.max(2,hit.Distance-2) or 15
		local smoke=Instance.new("Part")
		smoke.Name="PhantomSmoke"
		smoke.Shape=Enum.PartType.Ball
		smoke.Size=Vector3.new(17,17,17)
		smoke.Position=root.Position+forward*distance
		smoke.Color=Color3.fromRGB(74,84,105)
		smoke.Material=Enum.Material.SmoothPlastic
		smoke.Anchored=true
		smoke.CanCollide=false
		smoke.CanTouch=false
		smoke.CanQuery=false
		smoke.Parent=effects
		Debris:AddItem(smoke,7)
	elseif name=="Echo" then
		for enemy in pairs(roster) do
			local er=living(enemy)
			if enemy~=p and enemy.Team~=p.Team and er and (er.Position-root.Position).Magnitude<=22 then
				local delta=er.Position-root.Position
				local hit=Workspace:Raycast(root.Position,delta,params)
				if not hit or hit.Instance:IsDescendantOf(enemy.Character) then
					ability:FireClient(enemy,"Flash",1.2)
				end
			end
		end
	end
	abilityReady[p]=now+agents[name]
	p:SetAttribute("StrikeAbilityReady",abilityReady[p])
	ability:FireClient(p,"Used",name)
end)
ReplicatedStorage:SetAttribute("StrikeBuyOpen",false)
local function publish(name, seconds, message)
	if phase ~= name then
		-- Keep training targets visible and interactive only in solo practice.
		for _,target in targets:GetChildren() do
			target.Transparency = name == "Practice" and 0 or 1
			target.CanCollide = name == "Practice"
			target.CanQuery = name == "Practice"
			local board = target:FindFirstChildOfClass("BillboardGui")
			if board then board.Enabled = name == "Practice" end
			if name == "Practice" then target:SetAttribute("HP",100) end
		end
	end
	phase = name
	ReplicatedStorage:SetAttribute("StrikePhase",name)
	ReplicatedStorage:SetAttribute("StrikeTime",seconds)
	ReplicatedStorage:SetAttribute("StrikeMessage",message or "")
	ReplicatedStorage:SetAttribute("StrikeScoreA",scoreA)
	ReplicatedStorage:SetAttribute("StrikeScoreD",scoreD)
	ReplicatedStorage:SetAttribute("StrikeRound",roundNumber)
end
local function hasBoth()
	return #attackers:GetPlayers()>0 and #defenders:GetPlayers()>0
end
local function aliveCounts()
	local a,d = 0,0
	for p in pairs(roster) do
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if p.Parent == Players and h and h.Health > 0 then
			if p.Team == attackers then a += 1 elseif p.Team == defenders then d += 1 end
		end
	end
	return a,d
end
local function freeze(enabled)
	for p in pairs(roster) do
		sprinting[p]=nil
		p:SetAttribute("StrikeSprinting",false)
		stopSlide(p)
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then
			h.WalkSpeed = enabled and 0 or 16
			h:SetStateEnabled(Enum.HumanoidStateType.Jumping,not enabled)
			local root = p.Character:FindFirstChild("HumanoidRootPart")
			if root then root.Anchored = enabled end
		end
	end
end
local function clearRoster()
	freeze(false)
	for p in pairs(roster) do
		if p.Parent == Players then p:SetAttribute("StrikeInRound",false) end
	end
	roster = {}
end
while true do
	if not hasBoth() then
		if phase~="Practice" then roundEpoch+=1 end
		clearObjective()
		publish("Practice",0,"Latihan | Menunggu lawan")
		for _,p in Players:GetPlayers() do
			if p.Team == attackers or p.Team == defenders then
				roster[p] = true
				p:SetAttribute("StrikeInRound",true)
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if not h or h.Health <= 0 then loadForRound(p) elseif states[p] and not states[p].owned.Rifle then states[p].owned.Rifle=true sync(p,states[p]) end
			end
		end
		task.wait(1)
		continue
	end
	clearRoster()
	roundEpoch+=1
	effects:ClearAllChildren()
	clearObjective()
	roundNumber += 1
	publish("Prep",PREP_TIME,"Persiapan")
	for _,p in Players:GetPlayers() do
		if p.Team == attackers or p.Team == defenders then
			roster[p] = true
			p:SetAttribute("StrikeInRound",true)
		end
	end
	-- Wait for any earlier practice spawn before requesting fresh characters.
	local startDeadline = time()+12
	while next(loading) and time()<startDeadline do task.wait(0.1) end
	for p in pairs(roster) do loadForRound(p) end
	local deadline = time()+15
	while next(loading) and time()<deadline do task.wait(0.1) end
	for p in pairs(roster) do
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if loading[p] or not h or h.Health<=0 or not states[p] or states[p].character~=p.Character then
			roster[p] = nil
			p:SetAttribute("StrikeInRound",false)
		end
	end
	freeze(true)
	buyOpen=true
	ReplicatedStorage:SetAttribute("StrikeBuyOpen",true)
	for t = PREP_TIME,1,-1 do
		if not hasBoth() then break end
		publish("Prep",t,"BUY PHASE | B untuk toko")
		task.wait(1)
	end
	buyOpen=false
	ReplicatedStorage:SetAttribute("StrikeBuyOpen",false)
	local a,d = aliveCounts()
	local winner
	if a>0 and d>0 and hasBoth() then
		freeze(false)
		local endAt = time()+ROUND_TIME
		liveDeadline=endAt
		publish("Live",ROUND_TIME,"Bawa Spike ke Site A atau B")
		assignObjective()
		while true do
			a,d = aliveCounts()
			if not hasBoth() then break end
			tickObjective()
			if objective.defused then winner="Defenders" break end
			if objective.state=="Planted" then
				local remaining=math.ceil(objective.deadline-time())
				if remaining<=0 or d==0 then winner="Attackers" break end
				publish("Live",remaining,"Spike aktif | Site "..objective.site)
			else
				if a==0 or d==0 then
					if a>0 then winner="Attackers" elseif d>0 then winner="Defenders" end
					break
				end
				local remaining=math.ceil(endAt-time())
				if remaining<=0 then winner="Defenders" break end
				publish("Live",remaining,"Bawa Spike ke Site A atau B")
			end
			task.wait(0.25)
		end
	end
	phase="Result"
	effects:ClearAllChildren()
	clearObjective()
	freeze(true)
	if winner=="Attackers" then scoreA+=1 elseif winner=="Defenders" then scoreD+=1 end
	if winner then
		for p in pairs(roster) do
			if p.Parent==Players then
				setCredits(p,(credits[p] or 0)+((p.Team and p.Team.Name==winner) and 2000 or 1400))
			end
		end
	end
	local message = winner and (winner.." menang ronde!") or "Ronde dibatalkan / seri"
	local matchOver = scoreA>=WIN_SCORE or scoreD>=WIN_SCORE
	if matchOver then message=winner.." menang pertandingan!" end
	for t = 5,1,-1 do publish("Result",t,message) task.wait(1) end
	clearRoster()
	if matchOver then
		scoreA,scoreD,roundNumber=0,0,0
		for _,p in Players:GetPlayers() do setCredits(p,START_CREDITS) end
	end
end
