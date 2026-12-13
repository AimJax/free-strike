-- PROJECT STRIKE v0.9.35 - FPS Controller
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local player = Players.LocalPlayer
local sprint = game:GetService("ReplicatedStorage"):WaitForChild("StrikeSprint")
local shopOpen, settingsOpen = false, false
local sprintEnabled=false
local function setSprint(enabled)
	sprintEnabled=enabled
	sprint:FireServer(enabled)
end
player.CameraMode = Enum.CameraMode.LockFirstPerson
UIS.MouseIconEnabled = false
local gui = Instance.new("ScreenGui")
gui.Name = "StrikeHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
local crosshairParts = {}
gui.Parent = player:WaitForChild("PlayerGui")
local function crosshair(x,y,w,h)
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5,0.5)
	line.Position = UDim2.new(0.5,x,0.5,y)
	line.Size = UDim2.fromOffset(w,h)
	line.BackgroundColor3 = Color3.fromRGB(80,255,160)
	line.BorderSizePixel = 0
	line.Parent = gui
	table.insert(crosshairParts,line)
end
crosshair(-9,0,8,2)
crosshair(9,0,8,2)
crosshair(0,-9,2,8)
crosshair(0,9,2,8)
crosshair(0,0,2,2)
local hp = Instance.new("TextLabel")
hp.Size = UDim2.new(0.27,0,0,42)
hp.AnchorPoint = Vector2.new(0,1)
hp.Position = UDim2.new(0.035,0,0.94,0)
hp.BackgroundColor3 = Color3.fromRGB(20,25,35)
hp.TextColor3 = Color3.new(1,1,1)
hp.Font = Enum.Font.GothamBold
hp.TextScaled = true
local hpLimit = Instance.new("UITextSizeConstraint")
hpLimit.MaxTextSize = 22
hpLimit.Parent = hp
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
	setSprint(false)
	local function update() hp.Text = "HP: "..math.floor(h.Health) end
	update()
	healthConnection = h.HealthChanged:Connect(update)
end
player.CharacterAdded:Connect(setup)
if player.Character then task.spawn(setup,player.Character) end
CAS:BindAction("StrikeSprint",function(_,state)
	if state == Enum.UserInputState.Begin and not shopOpen and not settingsOpen and not UIS:GetFocusedTextBox() then
		local phase=game:GetService("ReplicatedStorage"):GetAttribute("StrikePhase")
		local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if (phase=="Live" or phase=="Practice") and player:GetAttribute("StrikeInRound") and h and h.Health>0 then
			setSprint(not sprintEnabled)
		end
	end
	return Enum.ContextActionResult.Sink
end,true,Enum.KeyCode.LeftShift,Enum.KeyCode.ButtonL3)
CAS:SetTitle("StrikeSprint","Sprint")
player:GetAttributeChangedSignal("StrikeSprinting"):Connect(function()
	sprintEnabled=player:GetAttribute("StrikeSprinting")==true
	CAS:SetTitle("StrikeSprint",sprintEnabled and "Walk" or "Sprint")
end)
CAS:SetPosition("StrikeSprint",UDim2.new(0.75,0,0.4,0))
UIS.WindowFocusReleased:Connect(function() setSprint(false) end)
print("[PROJECT STRIKE] FPS Controller Ready!")

local gun = game:GetService("ReplicatedStorage"):WaitForChild("StrikeGun")
local RunService = game:GetService("RunService")
local ammo = Instance.new("TextLabel")
ammo.AnchorPoint = Vector2.new(1,1)
ammo.Position = UDim2.new(0.965,0,0.94,0)
ammo.Size = UDim2.new(0.28,0,0,42)
ammo.BackgroundColor3 = Color3.fromRGB(20,25,35)
ammo.TextColor3 = Color3.new(1,1,1)
ammo.Font = Enum.Font.GothamBold
ammo.TextScaled = true
ammo.Parent = gui
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0,8)
round.Parent = ammo
local function updateAmmo()
	if player:GetAttribute("StrikeWeapon")=="Melee" then ammo.Text="Pisau | ∞" return end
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
local recoil = 0
local recoilTarget = 0
local kick = 0
local lastVisualShot = -100
local meleeStart=-100
local meleeVariant=0
local meleeImpact=-100
local meleeHold=0
local aiming = false
local aimBlend = 0
local lastCamera, lastBase, lastRendered
local normalFov = 70
-- Menu state declared above sprint input.
local slideRemote=game:GetService("ReplicatedStorage"):WaitForChild("StrikeSlide")
local slideBlend=0
local shotAnim=0
local baseSensitivity = UIS.MouseDeltaSensitivity
local hipSensitivity, adsSensitivity = 1, 0.65
local predictShot
local nextFire = 0
local pendingFire = false
local function fire()
	if shopOpen or settingsOpen then return end
	local phase = game:GetService("ReplicatedStorage"):GetAttribute("StrikePhase")
	if not player:GetAttribute("StrikeInRound") or (phase ~= "Live" and phase ~= "Practice") then return end
	local camera = workspace.CurrentCamera
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not camera or not h or h.Health <= 0 or player:GetAttribute("StrikeReloading") or (player:GetAttribute("StrikeAmmo") or 0) <= 0 then return end
	local rifle = player:GetAttribute("StrikeWeapon") == "Rifle"
	local melee=player:GetAttribute("StrikeWeapon")=="Melee"
	if time() < nextFire then return end
	nextFire = time() + (melee and 0.68 or (rifle and 0.14 or 0.34))
	local ray=camera:ViewportPointToRay(camera.ViewportSize.X/2,camera.ViewportSize.Y/2)
	if melee then
		meleeStart=time()
		meleeImpact=-100
		meleeHold=0
		meleeVariant=meleeVariant%4+1
	elseif predictShot then predictShot(ray,rifle) end
	gun:FireServer("Fire",{origin=ray.Origin,direction=ray.Direction.Unit})
	-- Local feedback is immediate; server owns damage and ammo.
end
CAS:BindAction("StrikeFire",function(_,state)
	if shopOpen or settingsOpen then held=false pendingFire=false return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.Begin then
		held = true
		pendingFire = true
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then held = false end
	return Enum.ContextActionResult.Sink
end,true,Enum.UserInputType.MouseButton1,Enum.KeyCode.ButtonR2)
CAS:BindAction("StrikeAim",function(_,state)
	if shopOpen or settingsOpen then aiming=false return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then aiming=true
	elseif state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then aiming=false end
	return Enum.ContextActionResult.Sink
end,true,Enum.UserInputType.MouseButton2,Enum.KeyCode.ButtonR3)
CAS:BindAction("StrikeSlide",function(_,state)
	if state==Enum.UserInputState.Begin and not shopOpen and not settingsOpen then
		local camera=workspace.CurrentCamera
		local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not camera or not h or h.Health<=0 then return Enum.ContextActionResult.Sink end
		local d=h.MoveDirection
		if d.Magnitude<0.1 then d=camera.CFrame.LookVector end
		d=Vector3.new(d.X,0,d.Z)
		if d.Magnitude>0.1 then slideRemote:FireServer(d.Unit) end
	end
	return Enum.ContextActionResult.Sink
end,true,Enum.KeyCode.C,Enum.KeyCode.ButtonR1)
-- Run after the default Roblox input controller so its movement command
-- cannot cancel the approved slide when the player releases W.
do
	local previousHumanoid
	RunService:BindToRenderStep("StrikeSlideMovement",Enum.RenderPriority.Input.Value+2,function()
		local char=player.Character
		local h=char and char:FindFirstChildOfClass("Humanoid")
		local root=char and char:FindFirstChild("HumanoidRootPart")
		local phase=game:GetService("ReplicatedStorage"):GetAttribute("StrikePhase")
		local allowed=(phase=="Live" or phase=="Practice") and player:GetAttribute("StrikeInRound")==true
		local dir=player:GetAttribute("StrikeSlideDirection")
		local active=allowed and h and h.Health>0 and root and not root.Anchored and player:GetAttribute("StrikeSliding")==true and typeof(dir)=="Vector3"
		if active then
			previousHumanoid=h
			h:Move(dir,false)
		elseif previousHumanoid then
			previousHumanoid=nil
			-- Default control module resumes automatically on the next frame.
		end
	end)
end
CAS:SetTitle("StrikeSlide","Slide")
CAS:SetPosition("StrikeSlide",UDim2.new(0.83,0,0.58,0))
CAS:SetTitle("StrikeAim","Aim")
CAS:SetPosition("StrikeAim",UDim2.new(0.68,0,0.55,0))
CAS:SetTitle("StrikeFire","Fire")
CAS:SetPosition("StrikeFire",UDim2.new(0.75,0,0.15,0))
-- Firing is processed after camera and viewmodel transforms below.
local function bind(name,title,position,action,value,...)
	CAS:BindAction(name,function(_,state)
		if shopOpen or settingsOpen then return Enum.ContextActionResult.Pass end
		if state == Enum.UserInputState.Begin then gun:FireServer(action,value) end
		return Enum.ContextActionResult.Sink
	end,true,...)
	CAS:SetTitle(name,title)
	CAS:SetPosition(name,position)
end
bind("StrikeReload","Reload",UDim2.new(0.55,0,0.2,0),"Reload",nil,Enum.KeyCode.R,Enum.KeyCode.ButtonX)
bind("StrikeRifle","Rifle",UDim2.new(0.35,0,0.08,0),"Equip","Rifle",Enum.KeyCode.One,Enum.KeyCode.DPadUp)
bind("StrikePistol","Pistol",UDim2.new(0.55,0,0.08,0),"Equip","Pistol",Enum.KeyCode.Two,Enum.KeyCode.DPadDown)
bind("StrikeMelee","Pisau",UDim2.new(0.75,0,0.08,0),"Equip","Melee",Enum.KeyCode.Three,Enum.KeyCode.DPadRight)
UIS.WindowFocusReleased:Connect(function() held = false pendingFire=false aiming=false end)
player:GetAttributeChangedSignal("StrikeWeapon"):Connect(function() meleeStart=-100 meleeImpact=-100 meleeHold=0 end)
player.CharacterAdded:Connect(function() held = false pendingFire=false aiming=false recoil=0 recoilTarget=0 kick=0 lastVisualShot=-100 meleeStart=-100 meleeVariant=0 meleeImpact=-100 meleeHold=0 end)
-- Stylized local game weapon, procedural reload and recoil.
local view = Instance.new("Model")
view.Name="StrikeViewmodel"
view.Parent=workspace
local pieces={}
local function piece(name,size,offset,color,rifleOnly)
	local p=Instance.new("Part")
	p.Name=name
	p.Size=size
	p.Color=color
	p.Material=Enum.Material.SmoothPlastic
	p.Anchored=true
	p.CanCollide=false
	p.CanTouch=false
	p.CanQuery=false
	p.CastShadow=false
	p.Parent=view
	p.Transparency=1
	table.insert(pieces,{part=p,offset=offset,rifleOnly=rifleOnly})
	return p
end
local graphite=Color3.fromRGB(43,53,66)
local trim=Color3.fromRGB(80,195,180)
local pistolBody=piece("Body",Vector3.new(0.27,0.30,0.65),CFrame.new(),graphite)
piece("Grip",Vector3.new(0.19,0.38,0.22),CFrame.new(0,-0.24,0.17),graphite)
piece("Accent",Vector3.new(0.28,0.045,0.39),CFrame.new(0,0.16,0),trim)
local rifleBody=piece("FrontShell",Vector3.new(0.23,0.24,0.65),CFrame.new(0,0,-0.55),graphite,true)
piece("RearShell",Vector3.new(0.23,0.23,0.42),CFrame.new(0,0,0.48),graphite,true)
local rifleMagazine=piece("Magazine",Vector3.new(0.18,0.36,0.27),CFrame.new(0,-0.26,-0.22),graphite,true)
local pistolMagazine=piece("PistolMagazine",Vector3.new(0.16,0.12,0.19),CFrame.new(0,-0.44,0.17),trim)
local meleeParts={}
local function knifePiece(name,size,offset,color)
	local p=piece(name,size,offset,color)
	meleeParts[p]=true
	return p
end
local knifeGrip=knifePiece("KnifeGrip",Vector3.new(0.16,0.17,0.44),CFrame.new(0,0,0.20),Color3.fromRGB(35,42,48))
for i=0,4 do
	knifePiece("GripDetail",Vector3.new(0.17,0.18,0.025),CFrame.new(0,0,0.06+i*0.075),Color3.fromRGB(69,76,80))
end
knifePiece("KnifeGuard",Vector3.new(0.23,0.31,0.055),CFrame.new(0,0,-0.035),Color3.fromRGB(80,86,92)).Material=Enum.Material.Metal
knifePiece("KnifeBlade",Vector3.new(0.065,0.24,0.61),CFrame.new(0,0,-0.355),Color3.fromRGB(173,186,198)).Material=Enum.Material.Metal
knifePiece("BladeHighlight",Vector3.new(0.035,0.055,0.61),CFrame.new(0,-0.10,-0.355),Color3.fromRGB(223,231,239)).Material=Enum.Material.Metal
local knifeTip=knifePiece("KnifeTip",Vector3.new(0.065,0.24,0.23),CFrame.new(0,0,-0.77),Color3.fromRGB(199,209,221))
knifeTip.Material=Enum.Material.Metal
local mesh=Instance.new("SpecialMesh")
mesh.MeshType=Enum.MeshType.Wedge
mesh.Parent=knifeTip
local knifeRibbon=Instance.new("Trail")
knifeRibbon.Enabled=false
knifeRibbon.Parent=knifeTip
local function ease(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
-- Stylized first-person sleeves and gloves, independent of the avatar rig.
-- These are cosmetic keyframed props, not a physical weapon simulation.
local sleeveColor=Color3.fromRGB(55,65,74)
local gloveColor=Color3.fromRGB(34,39,45)
local reloadProps={}
local function prop(name,size,color)
	local p=Instance.new("Part")
	p.Name=name
	p.Size=size
	p.Color=color
	p.Material=Enum.Material.SmoothPlastic
	p.Anchored=true
	p.CanCollide=false
	p.CanTouch=false
	p.CanQuery=false
	p.CastShadow=false
	p.Transparency=1
	p.Parent=view
	table.insert(reloadProps,p)
	return p
end
local rightGlove=prop("RightGlove",Vector3.new(0.22,0.23,0.24),gloveColor)
local rightSleeve=prop("RightSleeve",Vector3.new(0.24,0.24,0.65),sleeveColor)
local leftGlove=prop("LeftGlove",Vector3.new(0.22,0.24,0.23),gloveColor)
local leftSleeve=prop("LeftSleeve",Vector3.new(0.24,0.24,0.65),sleeveColor)
local rightUpper=prop("RightUpperSleeve",Vector3.new(0.25,0.25,0.45),sleeveColor)
local leftUpper=prop("LeftUpperSleeve",Vector3.new(0.25,0.25,0.45),sleeveColor)
local function placeSegment(p,a,b,width)
	local length=math.max(0.03,(b-a).Magnitude)
	p.Size=Vector3.new(width,width,length)
	p.CFrame=CFrame.lookAt((a+b)/2,b)
	p.Transparency=0
end
local function placeBentArm(glove,forearm,upper,hand,shoulder,bend)
	local wrist=hand.Position
	local delta=wrist-shoulder
	local distance=math.max(delta.Magnitude,0.01)
	local axis=delta/distance
	local perpendicular=bend-axis*bend:Dot(axis)
	if perpendicular.Magnitude<0.01 then perpendicular=axis:Cross(Vector3.yAxis) end
	if perpendicular.Magnitude<0.01 then perpendicular=axis:Cross(Vector3.xAxis) end
	-- Two-link cosmetic arm solver. Bend decreases as the arm extends,
	-- instead of retaining an almost constant elbow angle.
	local upperLength,lowerLength=0.88,0.82
	-- The shoulder is a cosmetic off-screen anchor. Translate it if
	-- required rather than stretching the visible sleeves.
	local reach=math.clamp(distance,0.18,upperLength+lowerLength-0.025)
	shoulder=wrist-axis*reach
	local along=(upperLength*upperLength-lowerLength*lowerLength+reach*reach)/(2*reach)
	local bendHeight=math.sqrt(math.max(0.0001,upperLength*upperLength-along*along))
	local elbow=shoulder+axis*along+perpendicular.Unit*bendHeight
	glove.CFrame=hand
	glove.Transparency=0
	placeSegment(upper,shoulder,elbow,0.25)
	placeSegment(forearm,elbow,wrist,0.23)
end
local function placeArm(glove,sleeve,hand,elbow)
	glove.CFrame=hand
	local delta=hand.Position-elbow
	local length=math.max(0.12,delta.Magnitude)
	sleeve.Size=Vector3.new(0.24,0.24,length)
	sleeve.CFrame=CFrame.lookAt((hand.Position+elbow)/2,hand.Position)
	glove.Transparency=0
	sleeve.Transparency=0
end
local function samplePose(frames,t)
	for i=2,#frames do
		if t<=frames[i][1] then
			local a,b=frames[i-1],frames[i]
			return a[2]:Lerp(b[2],ease((t-a[1])/(b[1]-a[1])))
		end
	end
	return frames[#frames][2]
end
-- Artistic poses expressed in viewmodel space; smooth interpolation per frame.
-- Cinematic viewmodel choreography: independent timing for anticipation,
-- sweeping screen-space motion and a soft settling pose.
-- Original FPS screen-space animation, with a fast sweep and longer settle.
-- Vertical screen-space katana animation. The blade stays in its own
-- local Y/Z plane; no lateral translation or yaw during the slash.
-- Cosmetic vertical animation: no yaw or roll, and modest pitch only.
-- Original arcade viewmodel motion along the camera's forward axis.
-- Three original, cosmetic FPS viewmodel clips. They share the existing
-- arcade attack event; animation does not alter hit range or damage.
-- Exaggerated, original first-person animation clips, in camera space.
-- Translation and Euler channels are independently splined for continuous
-- screen motion. These curves are purely visual and do not affect gameplay.
local knifeClips={
	{
		{0,Vector3.zero,Vector3.zero},
		{0.11,Vector3.new(0.16,0.10,0.16),Vector3.new(0.24,-0.30,0.46)},
		{0.23,Vector3.new(-0.28,-0.10,-0.18),Vector3.new(-0.25,0.36,-0.78)},
		{0.34,Vector3.new(-0.22,-0.20,0.06),Vector3.new(-0.16,0.24,-0.42)},
		{0.50,Vector3.new(0.03,-0.04,0.03),Vector3.new(0.03,-0.06,0.08)},
		{0.61,Vector3.zero,Vector3.zero}
	},
	{
		{0,Vector3.zero,Vector3.zero},
		{0.12,Vector3.new(-0.13,0.08,0.14),Vector3.new(0.16,0.26,-0.42)},
		{0.24,Vector3.new(0.25,-0.09,-0.17),Vector3.new(-0.20,-0.34,0.75)},
		{0.36,Vector3.new(0.19,-0.18,0.05),Vector3.new(-0.12,-0.18,0.40)},
		{0.61,Vector3.zero,Vector3.zero}
	},
	{
		{0,Vector3.zero,Vector3.zero},
		{0.13,Vector3.new(0,0.21,0.14),Vector3.new(0.42,0,0.22)},
		{0.25,Vector3.new(0,-0.25,-0.20),Vector3.new(-0.44,0,-0.12)},
		{0.37,Vector3.new(0,-0.18,0.04),Vector3.new(-0.20,0,0)},
		{0.61,Vector3.zero,Vector3.zero}
	},
	{
		{0,Vector3.zero,Vector3.zero},
		{0.13,Vector3.new(0,0.04,0.10),Vector3.new(0.08,0,0)},
		{0.25,Vector3.new(0,0.04,-0.30),Vector3.new(-0.08,0,0)},
		{0.36,Vector3.new(0,0,-0.22),Vector3.new(-0.04,0,0)},
		{0.61,Vector3.zero,Vector3.zero}
	}

}
local function meleePose(t,variant)
	local frames=knifeClips[variant] or knifeClips[1]
	t=math.clamp(t,0,0.61)
	for i=2,#frames do
		if t<=frames[i][1] then
			local a,b=frames[i-1],frames[i]
			local d=b[1]-a[1]
			local u=(t-a[1])/d
			local u2,u3=u*u,u*u*u
			local function spline(channel)
				local p,q=a[channel],b[channel]
				local m0,m1=Vector3.zero,Vector3.zero
				if i>2 then
					local prev=frames[i-2]
					m0=(q-prev[channel])/(b[1]-prev[1])
				end
				if i<#frames then
					local nextFrame=frames[i+1]
					m1=(nextFrame[channel]-p)/(nextFrame[1]-a[1])
				end
				return p*(2*u3-3*u2+1)+m0*d*(u3-2*u2+u)+q*(-2*u3+3*u2)+m1*d*(u3-u2)
			end
			local p,rot=spline(2),spline(3)
			-- Amplify cosmetic screen-space motion only; keep the same gameplay range.
			p=Vector3.new(p.X*2.35,p.Y*2.0,p.Z*1.8)
			return CFrame.new(p)*CFrame.Angles(math.clamp(rot.X*1.25,-0.82,0.82),math.clamp(rot.Y*1.25,-0.6,0.6),rot.Z*1.25)
		end
	end
	return CFrame.new()
end
local reloadPoses={
	{0,CFrame.new()},
	{0.18,CFrame.new(-0.12,-0.18,0.05)*CFrame.Angles(-0.28,0,0.2)},
	{0.44,CFrame.new(-0.20,-0.23,0.03)*CFrame.Angles(-0.33,0,0.35)},
	{0.72,CFrame.new(-0.14,-0.16,0.03)*CFrame.Angles(-0.23,0,0.24)},
	{1,CFrame.new()}
}
local magazinePoses={
	{0,CFrame.new()},
	{0.2,CFrame.new()},
	{0.38,CFrame.new(-0.08,-0.44,0.03)},
	{0.50,CFrame.new(-0.12,-0.58,0.08)},
	{0.62,CFrame.new(-0.08,-0.40,0.03)},
	{0.78,CFrame.new()},
	{1,CFrame.new()}
}
piece("OpticBase",Vector3.new(0.19,0.07,0.28),CFrame.new(0,0.19,0.04),graphite,true)
piece("OpticLeft",Vector3.new(0.045,0.18,0.16),CFrame.new(-0.09,0.31,0.04),graphite,true)
piece("OpticRight",Vector3.new(0.045,0.18,0.16),CFrame.new(0.09,0.31,0.04),graphite,true)
piece("OpticTop",Vector3.new(0.22,0.04,0.16),CFrame.new(0,0.40,0.04),graphite,true)
local aimDot=Instance.new("Frame")
aimDot.Name="AimDot"
aimDot.AnchorPoint=Vector2.new(0.5,0.5)
aimDot.Position=UDim2.fromScale(0.5,0.5)
aimDot.Size=UDim2.fromOffset(4,4)
aimDot.BackgroundColor3=Color3.fromRGB(255,100,95)
aimDot.BorderSizePixel=0
aimDot.Visible=false
aimDot.Parent=gui
local dotCorner=Instance.new("UICorner")
dotCorner.CornerRadius=UDim.new(1,0)
dotCorner.Parent=aimDot
local function muzzleAttachment(p)
	local a=Instance.new("Attachment")
	a.Name="Muzzle"
	a.Position=Vector3.new(0,0,-p.Size.Z/2)
	a.Parent=p
	return a
end
local pistolMuzzle=muzzleAttachment(pistolBody)
local rifleMuzzle=muzzleAttachment(rifleBody)
local flash=Instance.new("Part")
flash.Name="ShotGlow"
flash.Shape=Enum.PartType.Ball
flash.Material=Enum.Material.Neon
flash.Color=Color3.fromRGB(255,204,105)
flash.Size=Vector3.new(0.32,0.32,0.4)
flash.Anchored=true
flash.CanCollide=false
flash.CanTouch=false
flash.CanQuery=false
flash.CastShadow=false
flash.Transparency=1
flash.Parent=view
local Debris=game:GetService("Debris")
-- Short, non-colliding 3D arcade projectile visuals. Damage remains server hitscan.
local TweenServiceBullet=game:GetService("TweenService")
local function drawBullet(origin,endpoint)
	local delta=endpoint-origin
	local length=delta.Magnitude
	if length<=0.05 then return end
	local direction=delta.Unit
	local bullet=Instance.new("Part")
	bullet.Name="StrikeVisualBullet"
	bullet.Shape=Enum.PartType.Ball
	bullet.Size=Vector3.new(0.12,0.12,0.26)
	bullet.Color=Color3.fromRGB(190,143,77)
	bullet.Material=Enum.Material.Metal
	bullet.Anchored=true
	bullet.CanCollide=false
	bullet.CanTouch=false
	bullet.CanQuery=false
	bullet.CastShadow=false
	bullet.CFrame=CFrame.lookAt(origin,origin+direction)
	bullet.Parent=workspace
	local spark=Instance.new("ParticleEmitter")
	spark.Name="BulletSpark"
	spark.Texture="rbxasset://textures/particles/sparkles_main.dds"
	spark.Rate=22
	spark.Speed=NumberRange.new(0.5,1.5)
	spark.Lifetime=NumberRange.new(0.025,0.05)
	spark.Size=NumberSequence.new(0.045)
	spark.Color=ColorSequence.new(Color3.fromRGB(255,203,112))
	spark.LightEmission=1
	spark.LockedToPart=true
	spark.Parent=bullet
	local duration=math.clamp(length/420,0.025,0.6)
	local tween=TweenServiceBullet:Create(bullet,TweenInfo.new(duration,Enum.EasingStyle.Linear),{CFrame=CFrame.lookAt(endpoint,endpoint+direction)})
	tween.Completed:Once(function() bullet:Destroy() end)
	tween:Play()
	Debris:AddItem(bullet,duration+0.2)
end
-- Local muzzle effect: a warm core and short, soft light, no persistent beam.
local flashLight=Instance.new("PointLight")
flashLight.Name="MuzzleLight"
flashLight.Color=Color3.fromRGB(255,187,92)
flashLight.Brightness=3
flashLight.Range=7
flashLight.Enabled=false
flashLight.Parent=flash
local muzzleSpark=Instance.new("ParticleEmitter")
muzzleSpark.Name="MuzzleSpark"
muzzleSpark.Texture="rbxasset://textures/particles/sparkles_main.dds"
muzzleSpark.Rate=0
muzzleSpark.Speed=NumberRange.new(3,7)
muzzleSpark.Lifetime=NumberRange.new(0.04,0.08)
muzzleSpark.Size=NumberSequence.new(0.08)
muzzleSpark.Color=ColorSequence.new(Color3.fromRGB(255,195,90))
muzzleSpark.LightEmission=1
muzzleSpark.SpreadAngle=Vector2.new(35,35)
muzzleSpark.EmissionDirection=Enum.NormalId.Front
muzzleSpark.Parent=flash
local flashEnd=-100
local function updateMuzzle(muzzle)
	local remaining=math.max(0,flashEnd-time())
	local active=remaining>0
	flash.CFrame=muzzle.WorldCFrame*CFrame.new(0,0,-0.14)
	flash.Size=Vector3.new(0.45,0.45,0.65)
	flash.Transparency=active and 0 or 1
	flashLight.Enabled=active
end
-- Client audio. Creator Store IDs may be replaced if experience permissions differ.
local sfx=(function()
	local service=game:GetService("SoundService")
	local folder=Instance.new("Folder")
	folder.Name="StrikeSFX"
	folder.Parent=service
	local ids={Shot="rbxassetid://213603013",Reload="rbxassetid://140069224599018",Slide="rbxassetid://9119195254",Steps="rbxasset://sounds/action_footsteps_plastic.mp3"}
	local function make(name,id,volume,loop)
		local sound=Instance.new("Sound")
		sound.Name=name
		sound.SoundId=id
		sound.Volume=volume
		sound.Looped=loop
		sound.Parent=folder
		return sound
	end
	local shots={}
	for i=1,8 do shots[i]=make("Shot"..i,ids.Shot,0.32,false) end
	local reload=make("Reload",ids.Reload,0.42,false)
	local slide=make("Slide",ids.Slide,0.42,true)
	local steps=make("Footsteps",ids.Steps,0.45,true)
	local index=0
	local reloadStamp=0
	local mutedDefault
	local oldVolume
	local function restoreDefault()
		if mutedDefault and mutedDefault.Parent then mutedDefault.Volume=oldVolume end
		mutedDefault=nil
	end
	local function playShot(rifle)
		index=index%#shots+1
		local sound=shots[index]
		sound:Stop()
		sound.PlaybackSpeed=rifle and 1 or 1.13
		sound:Play()
	end
	local function remoteShot(position)
		local anchor=Instance.new("Part")
		anchor.Size=Vector3.new(0.1,0.1,0.1)
		anchor.Transparency=1
		anchor.Anchored=true
		anchor.CanCollide=false
		anchor.CanQuery=false
		anchor.CanTouch=false
		anchor.Position=position
		anchor.Parent=workspace
		local sound=Instance.new("Sound")
		sound.SoundId=ids.Shot
		sound.Volume=0.28
		sound.RollOffMaxDistance=100
		sound.Parent=anchor
		sound:Play()
		Debris:AddItem(anchor,3)
	end
	local function update(active,h,sliding,reloading)
		local char=player.Character
		local root=char and char:FindFirstChild("HumanoidRootPart")
		if active and root then
			local default=root:FindFirstChild("Running")
			if default and default:IsA("Sound") then
				if mutedDefault~=default then restoreDefault() mutedDefault=default oldVolume=default.Volume end
				default.Volume=0
			end
		else restoreDefault() end
		local moving=active and root and h.FloorMaterial~=Enum.Material.Air and h.MoveDirection.Magnitude>0.1
		local speed=root and Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude or 0
		if moving and speed>2 and not sliding then
			steps.PlaybackSpeed=math.clamp(speed/16,0.65,1.75)
			if not steps.IsPlaying then steps:Play() end
		else steps:Stop() end
		if active and sliding then
			if not slide.IsPlaying then slide:Play() end
		else slide:Stop() end
		local stamp=player:GetAttribute("StrikeReloadStart") or 0
		if active and reloading and stamp>0 then
			if reloadStamp~=stamp then
				reloadStamp=stamp
				reload:Stop()
				local duration=player:GetAttribute("StrikeReloadDuration") or 2
				reload.PlaybackSpeed=2/math.max(duration,0.1)
				reload:Play()
			end
		else
			reload:Stop()
			reloadStamp=0
		end
	end
	task.spawn(function()
		local assets={reload,slide,steps}
		for _,s in shots do table.insert(assets,s) end
		pcall(function() game:GetService("ContentProvider"):PreloadAsync(assets) end)
	end)
	return {shot=playShot,remote=remoteShot,update=update}
end)()
predictShot=function(ray,rifle)
	local char=player.Character
	local head=char and char:FindFirstChild("Head")
	if not head then return end
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={char,view}
	local hit=workspace:Raycast(ray.Origin,ray.Direction.Unit*250,params)
	local endpoint=hit and hit.Position or ray.Origin+ray.Direction.Unit*250
	local delta=endpoint-head.Position
	if delta.Magnitude>0.01 then
		local obstruction=workspace:Raycast(head.Position,delta,params)
		if obstruction then endpoint=obstruction.Position end
	end
	local muzzle=rifle and rifleMuzzle or pistolMuzzle
	drawBullet(muzzle.WorldPosition,endpoint)
	sfx.shot(rifle)
	-- Fictional arcade camera kick: visible lift, bounded burst and smooth recovery.
	local strength=rifle and (aiming and 0.65 or 1) or 1
	recoilTarget=math.min(recoilTarget+math.rad(1.5)*strength,math.rad(8))
	kick=math.min(kick+0.075,0.16)
	lastVisualShot=time()
	shotAnim=1
	flashEnd=time()+0.045
	updateMuzzle(muzzle)
	muzzleSpark:Emit(4)
end
gun.OnClientEvent:Connect(function(kind,a,b)
	-- Own shot already rendered locally. Never draw a duplicate on confirmation.
	if kind=="Tracer" and typeof(a)=="Vector3" and typeof(b)=="Vector3" then drawBullet(a,b) sfx.remote(a) end
end)
local reloadBlend=0
local magazineBlend=0
local reloadPose=CFrame.new()
local magazinePose=CFrame.new()
local handBlend=0
local slideCameraBlend=0
local knifeSway=CFrame.new()
local knifeRunBlend=0
local knifeMotion=CFrame.new()
local knifeShoulder=Vector3.zero
gun.OnClientEvent:Connect(function(kind,position,weapon)
	if kind=="MeleeImpact" and typeof(position)=="Vector3" and weapon=="Melee" then
		if player:GetAttribute("StrikeWeapon")=="Melee" and time()-meleeStart<0.65 then
			meleeImpact=time()
			meleeHold=0
		end
		local p=Instance.new("Part")
		p.Name="StrikeKnifeImpact"
		p.Size=Vector3.new(0.1,0.1,0.1)
		p.Position=position
		p.Anchored=true
		p.CanCollide=false
		p.CanQuery=false
		p.CanTouch=false
		p.Transparency=1
		p.Parent=workspace
		local sparks=Instance.new("ParticleEmitter")
		sparks.Texture="rbxasset://textures/particles/sparkles_main.dds"
		sparks.Rate=0
		sparks.Lifetime=NumberRange.new(0.06,0.13)
		sparks.Speed=NumberRange.new(3,8)
		sparks.SpreadAngle=Vector2.new(180,180)
		sparks.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.12),NumberSequenceKeypoint.new(1,0)})
		sparks.Color=ColorSequence.new(Color3.fromRGB(240,222,170))
		sparks.LightEmission=1
		sparks.Parent=p
		sparks:Emit(9)
		Debris:AddItem(p,0.25)
	end
end)
local knifeEquip=-100
player:GetAttributeChangedSignal("StrikeWeapon"):Connect(function()
	knifeEquip=time()
	knifeRibbon.Enabled=false
	knifeRibbon:Clear()
end)
-- Remove our previous cosmetic camera offset before Roblox updates its camera.
RunService:BindToRenderStep("StrikeRecoilRestore",Enum.RenderPriority.Camera.Value-1,function()
	local camera=workspace.CurrentCamera
	if camera and camera==lastCamera and lastBase and lastRendered and camera.CFrame==lastRendered then
		camera.CFrame=lastBase
	end
	lastCamera,lastBase,lastRendered=nil,nil,nil
end)
RunService:BindToRenderStep("StrikeViewmodel",Enum.RenderPriority.Camera.Value+1,function(dt)
	local camera=workspace.CurrentCamera
	local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local visible=camera and h and h.Health>0 and not shopOpen and not settingsOpen and player:GetAttribute("StrikeInRound")
	local rifle=player:GetAttribute("StrikeWeapon")=="Rifle"
	local melee=player:GetAttribute("StrikeWeapon")=="Melee"
	if time()-lastVisualShot>0.18 then
		recoilTarget*=math.exp(-dt*6)
	end
	recoil+=(recoilTarget-recoil)*(1-math.exp(-dt*24))
	kick*=math.exp(-dt*13)
	shotAnim=math.max(0,1-(time()-lastVisualShot)/0.14)
	local firePose=shotAnim*shotAnim
	local sliding=visible and player:GetAttribute("StrikeSliding")==true
	slideBlend+=((sliding and 1 or 0)-slideBlend)*(1-math.exp(-dt*(sliding and 8 or 5)))
	slideCameraBlend+=(slideBlend-slideCameraBlend)*(1-math.exp(-dt*12))
	local target=player:GetAttribute("StrikeReloading") and 1 or 0
	sfx.update(visible,h,sliding,target==1)
	local progress=0
	if target==1 then
		local duration=player:GetAttribute("StrikeReloadDuration") or 0
		local started=player:GetAttribute("StrikeReloadStart") or 0
		if duration>0 and started>0 then progress=math.clamp((workspace:GetServerTimeNow()-started)/duration,0,1) end
	end
	local pose=target==1 and ease(progress/0.18)*(1-ease((progress-0.74)/0.26)) or 0
	local mag=target==1 and ease((progress-0.18)/0.2)*(1-ease((progress-0.52)/0.2)) or 0
	reloadBlend+=(pose-reloadBlend)*(1-math.exp(-dt*18))
	magazineBlend+=(mag-magazineBlend)*(1-math.exp(-dt*22))
	reloadPose=reloadPose:Lerp(target==1 and samplePose(reloadPoses,progress) or CFrame.new(),1-math.exp(-dt*22))
	magazinePose=magazinePose:Lerp(target==1 and samplePose(magazinePoses,progress) or CFrame.new(),1-math.exp(-dt*26))
	handBlend+=(magazineBlend-handBlend)*(1-math.exp(-dt*22))
	local phase=game:GetService("ReplicatedStorage"):GetAttribute("StrikePhase")
	local ads=visible and not sliding and rifle and aiming and target==0 and (phase=="Live" or phase=="Practice")
	aimBlend+=((ads and 1 or 0)-aimBlend)*math.min(1,dt*15)
	if camera then camera.FieldOfView=normalFov-18*aimBlend+2*slideCameraBlend end
	UIS.MouseDeltaSensitivity=math.clamp(baseSensitivity*(hipSensitivity+(adsSensitivity-hipSensitivity)*aimBlend),0,10)
	aimDot.Visible=ads and aimBlend>0.85
	if visible then
		lastCamera,lastBase=camera,camera.CFrame
		local impactAge=time()-meleeImpact
		local impact=melee and impactAge>=0 and impactAge<0.18 and math.exp(-impactAge*16)*math.sin(math.min(impactAge*45,math.pi)) or 0
		camera.CFrame=lastBase*CFrame.new(0,-0.65*slideCameraBlend,0)*CFrame.Angles(recoil+0.035*impact,0,math.rad(-1.5)*slideCameraBlend)
		lastRendered=camera.CFrame
		local bob=h.MoveDirection.Magnitude*math.sin(time()*9)*0.018*(1-aimBlend)*(1-slideBlend)*(1-reloadBlend)
		local hip=CFrame.new(0.65,-0.55,-1.25)
		local sight=CFrame.new(0,-0.31,-1.05)
		local cf=camera.CFrame*hip:Lerp(sight,aimBlend)*CFrame.new(0,bob-0.08*slideBlend,kick+0.12*firePose)*CFrame.Angles(0.11*firePose,0,0.04*slideBlend)*reloadPose
		if melee then
			if meleeHold>0 then
				local hold=math.min(dt,meleeHold)
				meleeStart+=hold
				meleeHold-=hold
			end
			local elapsed=time()-meleeStart
			local mouse=UIS:GetMouseDelta()
			local swayGoal=CFrame.Angles(math.clamp(-mouse.Y*0.0015,-0.055,0.055),math.clamp(-mouse.X*0.0015,-0.055,0.055),0)
			knifeSway=knifeSway:Lerp(swayGoal,1-math.exp(-dt*13))
			local idle=math.sin(time()*2.1)*0.009
			local equip=1-ease((time()-knifeEquip)/0.24)
			local stride=h.MoveDirection.Magnitude*math.sin(time()*(sprintEnabled and 13 or 8))
			local runBlend=sprintEnabled and h.MoveDirection.Magnitude or 0
			local attackWeight=ease(elapsed/0.09)*(1-ease((elapsed-0.40)/0.21))
			if elapsed<0 or elapsed>0.61 then attackWeight=0 end
			local run=runBlend*(1-attackWeight)
			knifeRunBlend+=(run-knifeRunBlend)*(1-math.exp(-dt*12))
			knifeMotion=meleePose(elapsed,meleeVariant)
			local p=knifeMotion.Position
			knifeShoulder=knifeShoulder:Lerp(Vector3.new(p.X*0.48,p.Y*0.62,p.Z*0.38),1-math.exp(-dt*22))
			cf=camera.CFrame*CFrame.new(0.54,-0.57+bob*(1-attackWeight)+idle-0.35*equip-0.12*knifeRunBlend,-1.25+0.12*equip)*knifeMotion*CFrame.Angles(0.82,-0.12,-0.48)*knifeSway:Lerp(CFrame.new(),attackWeight)
			knifeRibbon.Enabled=false
		else
			knifeRibbon.Enabled=false
			knifeSway=CFrame.new()
			knifeRunBlend=0
			knifeMotion=CFrame.new()
			knifeShoulder=Vector3.zero
		end
		for _,v in pieces do
			local show=melee and meleeParts[v.part] or (not melee and not meleeParts[v.part] and not ((v.rifleOnly and not rifle) or (v.part==pistolMagazine and rifle)))
			v.part.Transparency=show and 0 or 1
			local offset=v.offset
			if v.part==rifleMagazine or v.part==pistolMagazine then
				offset=offset*magazinePose
			end
			v.part.CFrame=cf*offset
		end
		local rightHand=cf*(melee and CFrame.new(0.025,-0.025,0.20)*CFrame.Angles(0,0,0.15) or CFrame.new(0.06,-0.27,0.19))
		local support=rifle and CFrame.new(-0.09,-0.18,-0.56) or CFrame.new(-0.10,-0.27,0.15)
		local selectedMag=rifle and rifleMagazine or pistolMagazine
		local grip=cf*support
		local magHand=selectedMag.CFrame*CFrame.new(-0.10,-0.06,0.04)
		local reach=target==1 and ease((progress-0.08)/0.14)*(1-ease((progress-0.77)/0.20)) or 0
		local leftHand=grip:Lerp(magHand,reach)
		if melee then
			local p=knifeMotion.Position
			leftHand=camera.CFrame*CFrame.new(-0.53-p.X*0.28,-0.79-p.Y*0.22,-0.65-p.Z*0.20)*CFrame.Angles(-0.18+p.Y*0.28,0,p.X*0.28+0.10)
		end
		if melee then
			local rightShoulder=camera.CFrame:PointToWorldSpace(Vector3.new(0.72,-0.90,-0.12)+knifeShoulder)
			local leftShoulder=camera.CFrame:PointToWorldSpace(Vector3.new(-0.60,-0.90,-0.12)+knifeShoulder*0.8)
			local bendY=-1+math.clamp(knifeMotion.Position.Y*1.3,-0.55,0.55)
			local roll=knifeMotion.RightVector.Y
			placeBentArm(rightGlove,rightSleeve,rightUpper,rightHand,rightShoulder,camera.CFrame:VectorToWorldSpace(Vector3.new(0.8+0.25*roll,bendY,0.35)))
			placeBentArm(leftGlove,leftSleeve,leftUpper,leftHand,leftShoulder,camera.CFrame:VectorToWorldSpace(Vector3.new(-0.8-0.25*roll,bendY,0.35)))
		else
			rightUpper.Transparency=1
			leftUpper.Transparency=1
			placeArm(rightGlove,rightSleeve,rightHand,(camera.CFrame*CFrame.new(0.67,-0.82,-0.35)).Position)
			placeArm(leftGlove,leftSleeve,leftHand,(camera.CFrame*CFrame.new(-0.45,-0.85,-0.35)).Position)
		end
		local muzzle=rifle and rifleMuzzle or pistolMuzzle
		if melee then flash.Transparency=1 flashLight.Enabled=false flashEnd=-100 else updateMuzzle(muzzle) end
		if pendingFire or (held and rifle) then
			pendingFire=false
			fire()
		end
	else
		pendingFire=false
		knifeRibbon.Enabled=false
		knifeRibbon:Clear()
		knifeSway=CFrame.new()
		knifeRunBlend=0
		knifeMotion=CFrame.new()
		knifeShoulder=Vector3.zero
		flash.Transparency=1
		flashLight.Enabled=false
		flashEnd=-100
		shotAnim=0
		reloadBlend=0
		magazineBlend=0
		reloadPose=CFrame.new()
		magazinePose=CFrame.new()
		handBlend=0
		for _,p in reloadProps do p.Transparency=1 end
		recoil=0
		recoilTarget=0
		kick=0
		for _,v in pieces do v.part.Transparency=1 end
	end
end)

-- Team HUD: reflects replicated team and live roster.
local Teams = game:GetService("Teams")
local teamHud = Instance.new("TextLabel")
teamHud.Name = "TeamHUD"
teamHud.AnchorPoint = Vector2.new(0.5,0)
teamHud.Position = UDim2.new(0.5,0,0,76)
teamHud.Size = UDim2.new(0.62,0,0,25)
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
roundHud.Position = UDim2.new(0.5,0,0,36)
roundHud.Size = UDim2.new(0.65,0,0,36)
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
status.Position = UDim2.new(0.5,0,0,122)
status.Size = UDim2.new(0.65,0,0,30)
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
	if phase=="Live" and dead then status.Position=UDim2.new(0.5,0,0,154) else status.Position=UDim2.new(0.5,0,0,122) end
	status.Text = phase == "Live" and "Menunggu ronde berikutnya..." or RS:GetAttribute("StrikeMessage") or "Menunggu pemain"
	if phase ~= "Live" and phase ~= "Practice" then
		held=false pendingFire=false aiming=false
		if sprintEnabled then setSprint(false) end
	end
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
objectiveHud.Position = UDim2.new(0.5,0,0,105)
objectiveHud.Size = UDim2.new(0.66,0,0,30)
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

-- Credits and buy menu
local balanceHud = Instance.new("TextLabel")
balanceHud.AnchorPoint = Vector2.new(0.5,1)
balanceHud.Position = UDim2.new(0.5,0,0.94,0)
balanceHud.Size = UDim2.new(0.28,0,0,42)
balanceHud.BackgroundColor3 = Color3.fromRGB(20,25,35)
balanceHud.TextColor3 = Color3.fromRGB(255,215,100)
balanceHud.TextScaled = true
balanceHud.Font = Enum.Font.GothamBold
balanceHud.Parent = gui
local bc = Instance.new("UICorner")
bc.CornerRadius = UDim.new(0,8)
bc.Parent = balanceHud
local shop = Instance.new("Frame")
shop.Name = "WeaponShop"
shop.AnchorPoint = Vector2.new(0.5,0.5)
shop.Position = UDim2.fromScale(0.5,0.5)
shop.Size = UDim2.fromScale(0.76,0.52)
shop.BackgroundColor3 = Color3.fromRGB(20,25,35)
shop.Visible = false
shop.ZIndex = 10
shop.Parent = gui
local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MaxSize = Vector2.new(560,340)
sizeLimit.Parent = shop
local sc = Instance.new("UICorner")
sc.CornerRadius = UDim.new(0,12)
sc.Parent = shop
local function shopText(text,y,height,button)
	local obj = Instance.new(button and "TextButton" or "TextLabel")
	obj.Size = UDim2.new(0.88,0,height,0)
	obj.Position = UDim2.new(0.06,0,y,0)
	obj.BackgroundColor3 = Color3.fromRGB(44,55,69)
	obj.TextColor3 = Color3.new(1,1,1)
	obj.Text = text
	obj.TextScaled = true
	obj.TextWrapped = true
	obj.Font = Enum.Font.GothamBold
	obj.ZIndex = 11
	obj.Parent = shop
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0,8)
	corner.Parent = obj
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.Parent = obj
	return obj
end
local title = shopText("WEAPON SHOP",0.05,0.14,false)
local pistol = shopText("PISTOL | GRATIS",0.23,0.16,true)
local rifle = shopText("RIFLE | 2000 CREDITS",0.43,0.16,true)
local feedback = shopText("Beli senjata sebelum ronde dimulai",0.63,0.14,false)
local close = shopText("TUTUP [B]",0.81,0.14,true)
close.Modal = true
local function eligible()
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return RS:GetAttribute("StrikeBuyOpen")==true and RS:GetAttribute("StrikePhase")=="Prep" and player:GetAttribute("StrikeInRound") and h and h.Health>0
end
local function setShop(open)
	if open and (settingsOpen or not eligible()) then return end
	shopOpen = open
	shop.Visible = open
	if open then setSprint(false) end
	aiming=false
	held = false
	pendingFire=false
	if open then
		player.CameraMode = Enum.CameraMode.Classic
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		UIS.MouseIconEnabled = true
		feedback.Text = "Pilih senjata"
	else
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		UIS.MouseIconEnabled = false
	end
end
local function updateShop()
	local balance = player:GetAttribute("StrikeCredits") or 0
	balanceHud.Text = tostring(balance).." CR"
	title.Text = "WEAPON SHOP | "..balance.." CR"
	local owned = player:GetAttribute("StrikeOwnRifle")
	rifle.Text = owned and "RIFLE | DIMILIKI" or "RIFLE | 2000 CREDITS"
	rifle.BackgroundColor3 = (owned or balance>=2000) and Color3.fromRGB(38,99,81) or Color3.fromRGB(100,50,55)
	if shopOpen and not eligible() then setShop(false) end
end
pistol.Activated:Connect(function() if eligible() then gun:FireServer("Equip","Pistol") end end)
rifle.Activated:Connect(function()
	if not eligible() then return end
	if player:GetAttribute("StrikeOwnRifle") then gun:FireServer("Equip","Rifle") else gun:FireServer("Buy","Rifle") end
end)
close.Activated:Connect(function() setShop(false) end)
gun.OnClientEvent:Connect(function(kind,message)
	if kind=="Shop" then feedback.Text=tostring(message) end
end)
CAS:BindAction("StrikeShop",function(_,state)
	if state==Enum.UserInputState.Begin then setShop(not shopOpen) end
	return Enum.ContextActionResult.Sink
end,true,Enum.KeyCode.B,Enum.KeyCode.ButtonY)
CAS:SetTitle("StrikeShop","Shop")
CAS:SetPosition("StrikeShop",UDim2.new(0.15,0,0.15,0))
for _,key in {"StrikeCredits","StrikeOwnRifle","StrikeInRound"} do
	player:GetAttributeChangedSignal(key):Connect(updateShop)
end
RS:GetAttributeChangedSignal("StrikePhase"):Connect(updateShop)
RS:GetAttributeChangedSignal("StrikeBuyOpen"):Connect(updateShop)
player.CharacterAdded:Connect(function() setShop(false) end)
task.spawn(function()
	while gui.Parent do updateShop() task.wait(0.25) end
end)
updateShop()

-- Foundry location indicator, calculated from the local character.
local locationHud = Instance.new("TextLabel")
locationHud.Name = "LocationHUD"
locationHud.Position = UDim2.new(0.025,0,0,145)
locationHud.Size = UDim2.new(0.22,0,0,32)
locationHud.BackgroundColor3 = Color3.fromRGB(20,25,35)
locationHud.BackgroundTransparency = 0.15
locationHud.TextColor3 = Color3.fromRGB(125,235,215)
locationHud.TextScaled = true
locationHud.Font = Enum.Font.GothamBold
locationHud.Parent = gui
local lc = Instance.new("UICorner")
lc.CornerRadius = UDim.new(0,6)
lc.Parent = locationHud
local ls = Instance.new("UITextSizeConstraint")
ls.MaxTextSize = 16
ls.Parent = locationHud
task.spawn(function()
	while gui.Parent do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		locationHud.Visible = root ~= nil and h ~= nil and h.Health > 0
		if root then
			local x,z = root.Position.X,root.Position.Z
			local name = "Mid"
			if math.abs(x+43)<=10 and math.abs(z+38)<=10 then name="Site A"
			elseif math.abs(x-43)<=10 and math.abs(z+38)<=10 then name="Site B"
			elseif z>=51 then name="Attacker Spawn"
			elseif z<=-53 then name="Defender Spawn"
			elseif z<=-33 and math.abs(x)<32 then name="Rotation"
			elseif x < -33 then name="A Main"
			elseif x > 33 then name="B Main" end
			locationHud.Text = "FOUNDRY | "..name
		end
		task.wait(0.25)
	end
end)

-- Agent selection uses Z/X/G/V in preparation or solo practice.
local ability = RS:WaitForChild("StrikeAbility")
local agentHud = Instance.new("TextLabel")
agentHud.AnchorPoint = Vector2.new(0.5,1)
agentHud.Position = UDim2.new(0.5,0,0.94,-49)
agentHud.Size = UDim2.new(0.44,0,0,38)
agentHud.BackgroundColor3 = Color3.fromRGB(20,25,35)
agentHud.TextColor3 = Color3.fromRGB(145,235,215)
agentHud.Font = Enum.Font.GothamBold
agentHud.TextScaled = true
agentHud.TextWrapped = true
agentHud.Parent = gui
local ac = Instance.new("UICorner")
ac.CornerRadius = UDim.new(0,8)
ac.Parent = agentHud
local al = Instance.new("UITextSizeConstraint")
al.MaxTextSize = 16
al.Parent = agentHud
local choices = {{"Phantom",Enum.KeyCode.Z},{"Volt",Enum.KeyCode.X},{"Pulse",Enum.KeyCode.G},{"Echo",Enum.KeyCode.V}}
local panel = Instance.new("Frame")
panel.Size = UDim2.new(0.8,0,0,38)
panel.AnchorPoint = Vector2.new(0.5,0)
panel.Position = UDim2.new(0.5,0,0.68,0)
panel.BackgroundTransparency = 1
panel.Parent = gui
for i,entry in choices do
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.24,0,1,0)
	b.Position = UDim2.new((i-1)*0.25,0,0,0)
	b.BackgroundColor3 = Color3.fromRGB(42,65,75)
	b.TextColor3 = Color3.new(1,1,1)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Text = entry[1].." ["..entry[2].Name.."]"
	b.Parent = panel
	b.Activated:Connect(function() if not shopOpen and not settingsOpen then ability:FireServer("Select",entry[1]) end end)
end
UIS.InputBegan:Connect(function(input,processed)
	if processed or shopOpen or settingsOpen then return end
	local phase = RS:GetAttribute("StrikePhase")
	if phase~="Practice" and not (phase=="Prep" and RS:GetAttribute("StrikeBuyOpen")==true) then return end
	for _,entry in choices do
		if input.KeyCode==entry[2] then ability:FireServer("Select",entry[1]) break end
	end
end)
CAS:BindAction("StrikeAbilityUse",function(_,state)
	if state==Enum.UserInputState.Begin and not shopOpen and not settingsOpen then ability:FireServer("Use") end
	return Enum.ContextActionResult.Sink
end,true,Enum.KeyCode.Q,Enum.KeyCode.ButtonL2)
CAS:SetTitle("StrikeAbilityUse","Ability")
CAS:SetPosition("StrikeAbilityUse",UDim2.new(0.15,0,0.48,0))
local flash = Instance.new("Frame")
flash.Size=UDim2.fromScale(1,1)
flash.BackgroundColor3=Color3.fromRGB(205,210,220)
flash.BackgroundTransparency=1
flash.ZIndex=30
flash.Parent=gui
local flashId=0
local TweenService=game:GetService("TweenService")
local flashTween
ability.OnClientEvent:Connect(function(kind,duration)
	if kind~="Flash" then return end
	flashId+=1
	if flashTween then flashTween:Cancel() end
	flash.BackgroundTransparency=0.12
	flashTween=TweenService:Create(flash,TweenInfo.new(math.clamp(tonumber(duration) or 1.2,0.1,2)),{BackgroundTransparency=1})
	flashTween:Play()
end)
player.CharacterAdded:Connect(function()
	if flashTween then flashTween:Cancel() end
	flash.BackgroundTransparency=1
end)
task.spawn(function()
	while gui.Parent do
		local phase=RS:GetAttribute("StrikePhase")
		local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		panel.Visible=not shopOpen and not settingsOpen and h~=nil and h.Health>0 and ((phase=="Prep" and RS:GetAttribute("StrikeBuyOpen")==true) or (phase=="Practice" and UIS.TouchEnabled))
		local remaining=math.max(0,math.ceil((player:GetAttribute("StrikeAbilityReady") or 0)-workspace:GetServerTimeNow()))
		agentHud.Text=(player:GetAttribute("StrikeAgent") or "Phantom").." | Q | "..(remaining>0 and remaining.."s" or "READY")
		task.wait(0.15)
	end
end)

-- Kill feed, limited to four entries, and teammate spectator.
do
	local feed=Instance.new("Frame")
	feed.AnchorPoint=Vector2.new(1,0)
	feed.Position=UDim2.new(0.98,0,0,180)
	feed.Size=UDim2.new(0.34,0,0,110)
	feed.BackgroundTransparency=1
	feed.Parent=gui
	local layout=Instance.new("UIListLayout")
	layout.Padding=UDim.new(0,3)
	layout.Parent=feed
	local entries={}
	gun.OnClientEvent:Connect(function(kind,killer,victim,weapon)
		if kind~="Kill" then return end
		local line=Instance.new("TextLabel")
		line.Size=UDim2.new(1,0,0,24)
		line.BackgroundColor3=Color3.fromRGB(22,30,40)
		line.TextColor3=Color3.new(1,1,1)
		line.TextScaled=true
		line.Font=Enum.Font.GothamBold
		line.Text=tostring(killer).." > "..tostring(victim).." ["..tostring(weapon).."]"
		line.Parent=feed
		table.insert(entries,line)
		if #entries>4 then table.remove(entries,1):Destroy() end
		task.delay(5,function()
			local index=table.find(entries,line)
			if index then table.remove(entries,index) line:Destroy() end
		end)
	end)
	local watching
	local label=Instance.new("TextLabel")
	label.AnchorPoint=Vector2.new(0.5,1)
	label.Position=UDim2.new(0.5,0,0.94,0)
	label.Size=UDim2.new(0.7,0,0,30)
	label.BackgroundColor3=Color3.fromRGB(20,25,35)
	label.TextColor3=Color3.new(1,1,1)
	label.TextScaled=true
	label.Visible=false
	label.Parent=gui
	local function candidates()
		local list={}
		for _,p in Players:GetPlayers() do
			local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if p~=player and p.Team==player.Team and p:GetAttribute("StrikeInRound") and h and h.Health>0 then table.insert(list,p) end
		end
		table.sort(list,function(a,b) return a.UserId<b.UserId end)
		return list
	end
	local function cycle()
		local list=candidates()
		if #list==0 then watching=nil return end
		watching=list[(table.find(list,watching) or 0)%#list+1]
	end
	CAS:BindAction("StrikeSpectate",function(_,state)
		if state==Enum.UserInputState.Begin and label.Visible then cycle() end
		return Enum.ContextActionResult.Sink
	end,false,Enum.KeyCode.N)
	task.spawn(function()
		while gui.Parent do
			local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local camera=workspace.CurrentCamera
			local dead=not h or h.Health<=0 or not player:GetAttribute("StrikeInRound")
			local spectate=dead and RS:GetAttribute("StrikePhase")=="Live"
			label.Visible=spectate
			if spectate and camera then
				local list=candidates()
				if not table.find(list,watching) then watching=list[1] end
				if watching then
					player.CameraMode=Enum.CameraMode.Classic
					camera.CameraType=Enum.CameraType.Custom
					camera.CameraSubject=watching.Character:FindFirstChildOfClass("Humanoid")
					label.Text="SPECTATING "..watching.Name.." | N: berikutnya"
				else
					camera.CameraType=Enum.CameraType.Scriptable
					camera.CFrame=CFrame.lookAt(Vector3.new(0,15,69),Vector3.new(0,12,75))
					label.Text="Menunggu ronde berikutnya"
				end
			elseif camera and h and h.Health>0 then
				watching=nil
				camera.CameraType=Enum.CameraType.Custom
				camera.CameraSubject=h
				if not shopOpen and not settingsOpen then player.CameraMode=Enum.CameraMode.LockFirstPerson end
			end
			task.wait(0.25)
		end
	end)
end

-- Central HUD visibility and safe menu input.
do
	local hint=Instance.new("TextLabel")
	hint.AnchorPoint=Vector2.new(0.5,1)
	hint.Position=UDim2.new(0.5,0,1,-5)
	hint.Size=UDim2.new(0.9,0,0,20)
	hint.BackgroundTransparency=1
	hint.TextColor3=Color3.fromRGB(225,234,240)
	hint.TextStrokeTransparency=0.45
	hint.Font=Enum.Font.GothamMedium
	hint.TextScaled=true
	hint.Parent=gui
	local limit=Instance.new("UITextSizeConstraint")
	limit.MaxTextSize=13
	limit.Parent=hint
	local function style(label,max)
		label.BackgroundTransparency=0.12
		label.BorderSizePixel=0
		local existing=label:FindFirstChildOfClass("UITextSizeConstraint")
		if not existing then
			existing=Instance.new("UITextSizeConstraint")
			existing.Parent=label
		end
		existing.MaxTextSize=max
	end
	for _,v in {hp,ammo,balanceHud,agentHud,roundHud,teamHud,status,objectiveHud,locationHud} do style(v,18) end
	task.spawn(function()
		while gui.Parent do
			local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local active=h~=nil and h.Health>0 and player:GetAttribute("StrikeInRound")==true
			local phase=RS:GetAttribute("StrikePhase")
			local combat=phase=="Live" or phase=="Practice"
			local show=active and not shopOpen and not settingsOpen
			hp.Visible=show
			ammo.Visible=show
			balanceHud.Visible=show
			agentHud.Visible=show
			for _,line in crosshairParts do line.Visible=show and combat and not aimDot.Visible end
			if not show or not combat then hitmark.Visible=false end
			if shopOpen or settingsOpen then
				UIS.MouseBehavior=Enum.MouseBehavior.Default
				UIS.MouseIconEnabled=true
			end
			if phase=="Practice" then hint.Text="LATIHAN  |  Z/X/G/V: agent  •  Q: ability  •  1/2: senjata  •  R: reload"
			elseif phase=="Prep" then hint.Text=RS:GetAttribute("StrikeBuyOpen") and "B: toko  •  Z/X/G/V: pilih agent" or "Menyiapkan ronde..."
			elseif phase=="Live" then hint.Text="Q: ability  •  E: objective  •  R: reload  •  RMB: aim  •  1/2: senjata"
			else hint.Text="Menunggu ronde berikutnya" end
			hint.Text=hint.Text.."  •  C: slide  •  Shift: "..(sprintEnabled and "jalan" or "lari").."  •  M: settings"
			hint.Visible=not shopOpen and not settingsOpen and not UIS.TouchEnabled
			task.wait(0.12)
		end
	end)
end

-- Session-local mouse sensitivity settings; M opens the menu.
do
	local menu=Instance.new("Frame")
	menu.Name="SensitivitySettings"
	menu.AnchorPoint=Vector2.new(0.5,0.5)
	menu.Position=UDim2.fromScale(0.5,0.5)
	menu.Size=UDim2.fromScale(0.8,0.62)
	menu.BackgroundColor3=Color3.fromRGB(20,25,35)
	menu.ZIndex=40
	menu.Visible=false
	menu.Parent=gui
	local cap=Instance.new("UISizeConstraint")
	cap.MaxSize=Vector2.new(520,320)
	cap.Parent=menu
	local corner=Instance.new("UICorner")
	corner.CornerRadius=UDim.new(0,12)
	corner.Parent=menu
	local function item(text,x,y,w,h,button)
		local v=Instance.new(button and "TextButton" or "TextLabel")
		v.Position=UDim2.fromScale(x,y)
		v.Size=UDim2.fromScale(w,h)
		v.Text=text
		v.TextScaled=true
		v.Font=Enum.Font.GothamBold
		v.TextColor3=Color3.new(1,1,1)
		v.BackgroundColor3=Color3.fromRGB(43,55,69)
		v.BorderSizePixel=0
		v.ZIndex=41
		v.Parent=menu
		local lim=Instance.new("UITextSizeConstraint")
		lim.MaxTextSize=18
		lim.Parent=v
		return v
	end
	item("SENSITIVITY SETTINGS",0.06,0.04,0.88,0.15,false)
	local hip=item("",0.22,0.24,0.56,0.17,false)
	local ads=item("",0.22,0.46,0.56,0.17,false)
	local function refresh()
		hip.Text=string.format("Mouse  %.2fx",hipSensitivity)
		ads.Text=string.format("Scope  %.2fx",adsSensitivity)
	end
	for _,row in {{0.24,"hip"},{0.46,"ads"}} do
		for _,sign in {-1,1} do
			local b=item(sign<0 and "-" or "+",sign<0 and 0.06 or 0.80,row[1],0.14,0.17,true)
			b.Activated:Connect(function()
				if row[2]=="hip" then hipSensitivity=math.clamp(hipSensitivity+sign*0.05,0.1,3)
				else adsSensitivity=math.clamp(adsSensitivity+sign*0.05,0.1,3) end
				refresh()
			end)
		end
	end
	local reset=item("RESET",0.06,0.72,0.42,0.19,true)
	local close=item("TUTUP [M]",0.52,0.72,0.42,0.19,true)
	close.Modal=true
	local function setSettings(open)
		if open and shopOpen then return end
		settingsOpen=open
		menu.Visible=open
		held=false
		pendingFire=false
		aiming=false
		setSprint(false)
		if open then
			player.CameraMode=Enum.CameraMode.Classic
			UIS.MouseBehavior=Enum.MouseBehavior.Default
			UIS.MouseIconEnabled=true
		else
			local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h and h.Health>0 then player.CameraMode=Enum.CameraMode.LockFirstPerson end
			UIS.MouseIconEnabled=false
		end
	end
	reset.Activated:Connect(function() hipSensitivity=1 adsSensitivity=0.65 refresh() end)
	close.Activated:Connect(function() setSettings(false) end)
	CAS:BindAction("StrikeSettings",function(_,state)
		if state==Enum.UserInputState.Begin and not UIS:GetFocusedTextBox() then setSettings(not settingsOpen) end
		return Enum.ContextActionResult.Sink
	end,true,Enum.KeyCode.M)
	CAS:SetTitle("StrikeSettings","Settings")
	CAS:SetPosition("StrikeSettings",UDim2.new(0.05,0,0.05,0))
	player.CharacterAdded:Connect(function() setSettings(false) end)
	refresh()
end

-- Slide cooldown indicator; does not consume the ability cooldown.
do
	local label=Instance.new("TextLabel")
	label.AnchorPoint=Vector2.new(0,1)
	label.Position=UDim2.new(0.035,0,0.94,-49)
	label.Size=UDim2.new(0.27,0,0,28)
	label.BackgroundColor3=Color3.fromRGB(20,25,35)
	label.BackgroundTransparency=0.12
	label.TextColor3=Color3.fromRGB(145,235,215)
	label.Font=Enum.Font.GothamBold
	label.TextScaled=true
	label.Parent=gui
	local lim=Instance.new("UITextSizeConstraint")
	lim.MaxTextSize=15
	lim.Parent=label
	local corner=Instance.new("UICorner")
	corner.CornerRadius=UDim.new(0,8)
	corner.Parent=label
	task.spawn(function()
		while gui.Parent do
			local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local phase=RS:GetAttribute("StrikePhase")
			label.Visible=h~=nil and h.Health>0 and player:GetAttribute("StrikeInRound")==true and not shopOpen and not settingsOpen and (phase=="Live" or phase=="Practice")
			local remaining=math.max(0,(player:GetAttribute("StrikeSlideReady") or 0)-workspace:GetServerTimeNow())
			label.Text=player:GetAttribute("StrikeSliding") and "SLIDING" or (remaining>0 and string.format("SLIDE | %.1fs",remaining) or "SLIDE | C")
			task.wait(0.1)
		end
	end)
end
