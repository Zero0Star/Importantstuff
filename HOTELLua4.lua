if workspace:FindFirstChild("HardcoreFour") then
    return
end
local marker = Instance.new("BoolValue")
marker.Name = "HardcoreFour"
marker.Value = true
marker.Parent = workspace
local spawner = loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Entity%20Spawner/V2/Source.lua"))()
local entityBehaviors = {}

function entityBehaviors.WHATTHIS()
loadstring(game:HttpGet("https://github.com/Zero0Star/RipperNewSound/blob/master/AINEW.lua?raw=true"))()
end

function entityBehaviors.TheBoiledOne()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local latestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom")

local MODEL_ID = 114369907629692
local AMBIENT_ID = 137177653817621
local RANDOM_IDS = {119223589229162, 121719103873398, 87808103166511}
local HIT_ID = 87290118952161
local EXIT_ID = 73193010308245
local SPAWN_DISTANCE = 10
local HEIGHT_OFFSET = 2
local WAIT_BEFORE_MOVING = 3
local MOVE_DISTANCE = 45
local MOVE_DURATION = 0.8
local ATTACK_RANGE = 5
local LOOK_THRESHOLD = 0.75
local ROOM_CHANGES_TO_EXIT = 5
local FACE_YAW_OFFSET = math.rad(-90)

local function LoadCustomInstance(source)
    local success, result = pcall(function()
        return game:GetObjects("rbxassetid://" .. tostring(source))[1]
    end)

    if not success or not result then
        return nil
    end

    for _, object in ipairs(result:GetDescendants()) do
        if object:IsA("Script") or object:IsA("LocalScript") then
            object:Destroy()
        end
    end

    result.Parent = workspace
    return result
end

local entity = LoadCustomInstance(MODEL_ID)

if not entity then
    return
end

local primary
if entity:IsA("Model") then
    primary = entity:FindFirstChild("RootPart", true)
    if not (primary and primary:IsA("BasePart")) then
        primary = entity.PrimaryPart or entity:FindFirstChildWhichIsA("BasePart", true)
    end
    if primary then
        entity.PrimaryPart = primary
    end
elseif entity:IsA("BasePart") then
    primary = entity
end

if not primary then
    entity:Destroy()
    return
end

for _, object in ipairs(entity:GetDescendants()) do
    if object:IsA("BasePart") then
        object.Anchored = true
        object.CanCollide = false
    end
end

if entity:IsA("BasePart") then
    entity.Anchored = true
    entity.CanCollide = false
end

local function GetPlayerRoot()
    local character = player.Character
    return character and character:FindFirstChild("HumanoidRootPart") or nil
end

local function GetLivingHumanoid()
    if player:GetAttribute("Alive") == false then
        return nil
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 then
        return humanoid
    end
    return nil
end

local function FacePlayerAt(position, targetPosition)
    local lookPosition = Vector3.new(targetPosition.X, position.Y, targetPosition.Z)
    if (lookPosition - position).Magnitude > 0.01 then
        entity:PivotTo(CFrame.lookAt(position, lookPosition) * CFrame.Angles(0, FACE_YAW_OFFSET, 0))
    else
        entity:PivotTo(CFrame.new(position) * entity:GetPivot().Rotation)
    end
end

local root = GetPlayerRoot()
local startBasis = root and root.CFrame or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame) or CFrame.new()
local spawnPosition = (startBasis * CFrame.new(0, HEIGHT_OFFSET, SPAWN_DISTANCE)).Position
FacePlayerAt(spawnPosition, root and root.Position or startBasis.Position)

local savedFogStart = Lighting.FogStart
local savedFogEnd = Lighting.FogEnd
local savedFogColor = Lighting.FogColor
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local createdAtmosphere = false
local originalAtmosphere

if atmosphere then
    originalAtmosphere = {
        Density = atmosphere.Density,
        Haze = atmosphere.Haze,
        Color = atmosphere.Color,
        Decay = atmosphere.Decay,
        Glare = atmosphere.Glare,
        Offset = atmosphere.Offset
    }
else
    atmosphere = Instance.new("Atmosphere")
    atmosphere.Name = "ShadowEntityFog"
    atmosphere.Parent = Lighting
    createdAtmosphere = true
end

Lighting.FogStart = 0
Lighting.FogEnd = 5
Lighting.FogColor = Color3.fromRGB(55, 58, 64)
atmosphere.Density = 1
atmosphere.Haze = 10
atmosphere.Glare = 0
atmosphere.Offset = 0
atmosphere.Color = Color3.fromRGB(72, 76, 83)
atmosphere.Decay = Color3.fromRGB(25, 27, 31)

local fogBlur = Instance.new("DepthOfFieldEffect")
fogBlur.Name = "ShadowEntityDenseFog"
fogBlur.FocusDistance = 2
fogBlur.InFocusRadius = 1
fogBlur.NearIntensity = 0
fogBlur.FarIntensity = 1
fogBlur.Parent = Lighting

local fogRestored = false
local function RestoreFog()
    if fogRestored then
        return
    end

    fogRestored = true
    Lighting.FogStart = savedFogStart
    Lighting.FogEnd = savedFogEnd
    Lighting.FogColor = savedFogColor

    if fogBlur and fogBlur.Parent then
        fogBlur:Destroy()
    end

    if atmosphere then
        if createdAtmosphere then
            atmosphere:Destroy()
        elseif atmosphere.Parent and originalAtmosphere then
            for property, value in pairs(originalAtmosphere) do
                atmosphere[property] = value
            end
        end
    end
end

local active = true
local completed = false
local roomChanges = 0
local roomConnection
local heartbeatConnection
local activeSounds = {}

local function MakeSound(id, parent)
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://" .. tostring(id)
    sound.Volume = 1
    sound.Looped = false
    sound.Parent = parent or SoundService
    activeSounds[sound] = true
    return sound
end

local function InterruptibleWait(seconds)
    local elapsed = 0
    while active and elapsed < seconds do
        elapsed = elapsed + task.wait(math.min(0.1, seconds - elapsed))
    end
    return active
end

local function WaitUntilPlaybackEnds(sound, limit, shouldStop)
    local loadingStart = os.clock()
    while sound.Parent and not sound.IsLoaded and os.clock() - loadingStart < 6 do
        if shouldStop and not active then
            return
        end
        task.wait(0.1)
    end

    local startTime = os.clock()
    local duration = sound.TimeLength > 0 and sound.TimeLength + 1 or 8
    duration = math.min(duration, limit or 20)

    while sound.Parent and sound.IsPlaying and os.clock() - startTime < duration do
        if shouldStop and not active then
            return
        end
        task.wait(0.1)
    end
end

local function StopAllSounds()
    for sound in pairs(activeSounds) do
        activeSounds[sound] = nil
        if sound.Parent then
            sound:Stop()
            sound:Destroy()
        end
    end
end

local function PlayFinalSound(id)
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://" .. tostring(id)
    sound.Volume = 1
    sound.Looped = false
    sound.Parent = SoundService
    sound:Play()
    WaitUntilPlaybackEnds(sound, 20, false)
    sound:Stop()
    sound:Destroy()
end

local function Finish(id)
    if completed then
        return
    end

    completed = true
    active = false

    if roomConnection then
        roomConnection:Disconnect()
        roomConnection = nil
    end

    if heartbeatConnection then
        heartbeatConnection:Disconnect()
        heartbeatConnection = nil
    end

    StopAllSounds()
    RestoreFog()

    task.spawn(function()
        PlayFinalSound(id)
        if entity and entity.Parent then
            entity:Destroy()
        end
    end)
end

roomConnection = latestRoom.Changed:Connect(function()
    if not active then
        return
    end

    roomChanges = roomChanges + 1
    if roomChanges >= ROOM_CHANGES_TO_EXIT then
        Finish(EXIT_ID)
    end
end)

task.spawn(function()
    local ambient = MakeSound(AMBIENT_ID, SoundService)

    while active do
        ambient:Play()
        WaitUntilPlaybackEnds(ambient, 30, true)
        if not active then
            break
        end
        ambient:Stop()
        if not InterruptibleWait(1) then
            break
        end
    end

    activeSounds[ambient] = nil
    if ambient.Parent then
        ambient:Destroy()
    end
end)

task.spawn(function()
    local previousIndex

    while active do
        local index = math.random(1, #RANDOM_IDS)
        if index == previousIndex and #RANDOM_IDS > 1 then
            index = (index % #RANDOM_IDS) + 1
        end
        previousIndex = index

        local sound = MakeSound(RANDOM_IDS[index], SoundService)
        sound:Play()
        WaitUntilPlaybackEnds(sound, 30, true)
        activeSounds[sound] = nil
        if sound.Parent then
            sound:Stop()
            sound:Destroy()
        end

        if not InterruptibleWait(5) then
            break
        end
    end
end)

local function IsLookingAtEntity()
    local camera = workspace.CurrentCamera
    if not camera or not primary.Parent then
        return false
    end

    local from = camera.CFrame.Position
    local toEntity = primary.Position - from

    if toEntity.Magnitude <= 0.01 then
        return true
    end

    if camera.CFrame.LookVector:Dot(toEntity.Unit) < LOOK_THRESHOLD then
        return false
    end

    local _, visible = camera:WorldToViewportPoint(primary.Position)
    if not visible then
        return false
    end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local character = player.Character
    params.FilterDescendantsInstances = character and {character} or {}

    local result = workspace:Raycast(from, toEntity, params)
    return not result or result.Instance:IsDescendantOf(entity)
end

local function CanHitPlayer()
    local character = player.Character
    local targetRoot = GetPlayerRoot()
    local humanoid = GetLivingHumanoid()
    if not character or not targetRoot or not humanoid then
        return nil
    end

    local origin = primary.Position
    local difference = targetRoot.Position - origin
    local distance = difference.Magnitude

    if distance > ATTACK_RANGE or distance < 0.01 then
        return nil
    end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {entity}
    params.IgnoreWater = true

    local hit = workspace:Raycast(origin, difference.Unit * ATTACK_RANGE, params)
    if hit and hit.Instance:IsDescendantOf(character) then
        return humanoid
    end
    return nil
end

local unnoticedTime = 0
local movement

heartbeatConnection = RunService.Heartbeat:Connect(function(dt)
    if not active or not entity.Parent or not primary.Parent then
        return
    end

    local humanoid = GetLivingHumanoid()
    local targetRoot = GetPlayerRoot()

    if not humanoid or not targetRoot then
        unnoticedTime = 0
        movement = nil
        return
    end

    if IsLookingAtEntity() then
        unnoticedTime = 0
        movement = nil
    else
        if movement then
            movement.elapsed = movement.elapsed + dt
            local alpha = math.clamp(movement.elapsed / MOVE_DURATION, 0, 1)
            local eased = alpha * alpha * (3 - 2 * alpha)
            local position = movement.start:Lerp(movement.goal, eased)
            FacePlayerAt(position, targetRoot.Position)

            if alpha >= 1 then
                movement = nil
                unnoticedTime = 0
            end
        else
            unnoticedTime = unnoticedTime + dt
            if unnoticedTime >= WAIT_BEFORE_MOVING then
                unnoticedTime = 0
                local current = entity:GetPivot().Position
                local target = Vector3.new(targetRoot.Position.X, targetRoot.Position.Y + HEIGHT_OFFSET, targetRoot.Position.Z)
                local flatOffset = Vector3.new(target.X - current.X, 0, target.Z - current.Z)
                local travel = math.min(MOVE_DISTANCE, math.max(flatOffset.Magnitude - 1.5, 0))

                if travel > 0.01 then
                    local goal = current + flatOffset.Unit * travel
                    goal = Vector3.new(goal.X, target.Y, goal.Z)
                    movement = {start = current, goal = goal, elapsed = 0}
                    FacePlayerAt(current, targetRoot.Position)
                end
            end
        end
    end

    local hitHumanoid = CanHitPlayer()
    if hitHumanoid then
        hitHumanoid:TakeDamage(100)
        if hitHumanoid.Health <= 0 then
            player:SetAttribute("Alive", false)
        end
        Finish(HIT_ID)
    end
end)
end
function entityBehaviors.Baldi()
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local player = Players.LocalPlayer

while not player do
	task.wait()
	player = Players.LocalPlayer
end

local LatestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom")

local function GetLargestRoom()
	local rooms = workspace:FindFirstChild("CurrentRooms")
	if not rooms then return nil end

	local largest
	local max = -1

	for _, room in pairs(rooms:GetChildren()) do
		local id = tonumber(room.Name)
		if id and id > max then
			max = id
			largest = room
		end
	end

	return largest
end

local function GetDoorCFrame(room)
	local door = room and room:FindFirstChild("Door") and room.Door:FindFirstChild("Door")
	if door and door:IsA("BasePart") then
		return door.CFrame
	end
end

local function LoadBaldi()
	local success, model = pcall(function()
		return game:GetObjects("rbxassetid://84406407528761")[1]
	end)

	if not success or not model then
		return nil
	end

	for _, v in pairs(model:GetDescendants()) do
		if v:IsA("Script") or v:IsA("LocalScript") then
			v:Destroy()
		end
	end

	return model
end

local room = GetLargestRoom()
if not room then return end

local cf = GetDoorCFrame(room)
if not cf then return end

local baldi = LoadBaldi()
if not baldi then return end

baldi:PivotTo(cf)
baldi.Parent = workspace

local destroyed = false
local canStart = false
local triggered = false

local protectDelete = false
local megaSound = nil
local stopMathGame = nil

local function DestroyBaldi()
	if destroyed then return end
	destroyed = true

	if megaSound then
		megaSound:Stop()
		megaSound = nil
	end

	if stopMathGame then
		stopMathGame()
	end

	if baldi and baldi.Parent then
		baldi:Destroy()
	end
end

local roomChanges = 0

LatestRoom.Changed:Connect(function()
	roomChanges += 1

	if roomChanges == 1 then
		local s1 = Instance.new("Sound")
		s1.SoundId = "rbxassetid://17556446241"
		s1.Volume = 1
		s1.Parent = workspace
		s1:Play()

		s1.Ended:Connect(function()
			s1:Destroy()

			local s2 = Instance.new("Sound")
			s2.SoundId = "rbxassetid://100704961414689"
			s2.Volume = 1
			s2.Parent = workspace
			s2:Play()

			s2.Ended:Connect(function()
				s2:Destroy()
				canStart = true
			end)
		end)
	end

	if roomChanges >= 3 then
		if not protectDelete then
			DestroyBaldi()
		end
	end
end)

local function StartMathGame()
	local Main_Game = require(player.PlayerGui.MainUI.Initiator.Main_Game)

	math.randomseed(tick())

	local questionIndex = 1
	local answer = nil
	local currentQuestion = ""

	local active = false
	local gameFinished = false
	local wrongCount = 0

	local chatConnection

	stopMathGame = function()
		gameFinished = true
		active = false
		answer = nil
		currentQuestion = ""

		if chatConnection then
			chatConnection:Disconnect()
			chatConnection = nil
		end
	end

	local function createQuestion(level)

		local a,b,c,x,result

		if level == 1 then

			a = math.random(1,5)
			b = math.random(1,10)
			x = math.random(1,10)

			answer = a*x+b

			return "Given f(x)="..a.."x+"..b..", find f("..x..")"

		elseif level == 2 then

			a = math.random(2,8)
			b = math.random(1,10)
			x = math.random(1,10)

			result = a*x+b
			answer = x

			return "Given f(x)="..a.."x+"..b..", if f(x)="..result..", find x"

		elseif level == 3 then

			a = math.random(2,8)
			b = math.random(-10,10)
			x = math.random(1,10)

			local textB

			if b >= 0 then
				textB = "+"..b
			else
				textB = b
			end

			answer = a*x+b

			return "Given f(x)="..a.."x"..textB..", find f("..x..")"

		elseif level == 4 then

			a = math.random(1,5)
			b = math.random(-5,5)
			c = math.random(-10,10)
			x = math.random(1,8)

			answer = a*x*x+b*x+c

			return "Given f(x)="..a.."x²+"..b.."x+"..c..", find f("..x..")"

		elseif level == 5 then

			a = math.random(1,5)
			b = math.random(-5,5)
			c = math.random(-10,10)
			x = math.random(1,8)

			result = a*x*x+b*x+c
			answer = x

			return "Given f(x)="..a.."x²+"..b.."x+"..c..", if f(x)="..result..", find x"

		end

	end

	local function repeatQuestion()

		task.spawn(function()

			while active and not gameFinished do

				Main_Game.caption(
					"Question "..questionIndex..": "..currentQuestion,
					true
				)

				task.wait(5)

			end

		end)

	end

	local function nextQuestion()

		if questionIndex > 5 then

			gameFinished = true
			active = false
			answer = nil
			currentQuestion = ""

			Main_Game.caption(
				"Game Finished!",
				true
			)

			if chatConnection then
				chatConnection:Disconnect()
				chatConnection = nil
			end

			DestroyBaldi()

			return

		end

		currentQuestion = createQuestion(questionIndex)

		active = true

		Main_Game.caption(
			"Question "..questionIndex..": "..currentQuestion,
			true
		)

		repeatQuestion()

	end

	chatConnection = player.Chatted:Connect(function(message)

		if gameFinished then
			return
		end

		local num = tonumber(message)

		if not num then
			return
		end

		if num == answer then

			active = false

			Main_Game.caption(
				"Correct!",
				true
			)

			task.wait(1)

			questionIndex += 1

			nextQuestion()

		else

			wrongCount += 1

			Main_Game.caption(
				"Wrong!",
				true
			)

			if wrongCount >= 2 then

				gameFinished = true
				active = false
				answer = nil
				currentQuestion = ""

				Main_Game.caption(
					"Game Failed!",
					true
				)

				if chatConnection then
					chatConnection:Disconnect()
					chatConnection = nil
				end

				if megaSound then
					megaSound:Stop()
				end

				protectDelete = true

			end

		end

	end)

	nextQuestion()

end

RunService.Heartbeat:Connect(function()

	if destroyed or triggered or not canStart then
		return
	end

	if not baldi.Parent then
		return
	end


	local target =
		baldi.PrimaryPart
		or baldi:FindFirstChildWhichIsA("BasePart")


	if not target then
		return
	end


	for _,plr in ipairs(Players:GetPlayers()) do


		local character = plr.Character

		local humanoid =
			character and character:FindFirstChildOfClass("Humanoid")


		local root =
			character and character:FindFirstChild("HumanoidRootPart")
		if humanoid
		and humanoid.Health > 0
		and root then


			local distance =
				(root.Position - target.Position).Magnitude


			if distance <= 15 then


				triggered = true
				megaSound =
					baldi:FindFirstChild(
						"Baldi Mega Mix",
						true
					)


				if megaSound then
					megaSound:Play()
				end

				StartMathGame()


				break

			end

		end

	end

end)
end

function entityBehaviors.Baldi2()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local LatestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom")

local function StopMathGameAndMusic()

	for _,v in ipairs(workspace:GetDescendants()) do
		if v:IsA("Sound") then
			v:Stop()
		end
	end

	local gui = player:FindFirstChild("PlayerGui")
	if gui then
		local mainUI = gui:FindFirstChild("MainUI")
		if mainUI then
			local caption = mainUI:FindFirstChild("Caption", true)
			if caption and caption:IsA("TextLabel") then
				caption.Text = ""
			end
		end
	end

	pcall(function()
		for _,connection in ipairs(getconnections(player.Chatted)) do
			connection:Disable()
		end
	end)
end

StopMathGameAndMusic()

local baldi

for _,v in ipairs(workspace:GetDescendants()) do
	if v:IsA("Model") and v.Name == "Baldi" then
		baldi = v
		break
	end
end

if not baldi then
	return
end

local destroyed = false
local damageDone = false
local targetPlayer

local function DestroyBaldi()
	if destroyed then return end
	destroyed = true

	if baldi and baldi.Parent then
		baldi:Destroy()
	end
end

local baldiPart = baldi:FindFirstChild("baldi", true)
if not baldiPart then
	return
end

local attachment1 = baldiPart:FindFirstChild("Attachment1")
local attachment2 = baldiPart:FindFirstChild("Attachment2")

local baldi2Particle

if attachment1 then
	local old = attachment1:FindFirstChild("baldi")
	if old and old:IsA("ParticleEmitter") then
		old:Destroy()
	end
end

if attachment2 then
	baldi2Particle = attachment2:FindFirstChild("baldi2")
	if baldi2Particle and baldi2Particle:IsA("ParticleEmitter") then
		baldi2Particle.Enabled = true
	end
end

task.wait(5)

local root = baldi.PrimaryPart or baldi:FindFirstChildWhichIsA("BasePart")
if not root then return end

local nearest = math.huge

for _,plr in ipairs(Players:GetPlayers()) do
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")

	if hrp then
		local d = (root.Position - hrp.Position).Magnitude
		if d < nearest then
			nearest = d
			targetPlayer = plr
		end
	end
end

if not targetPlayer then return end

local function PlayMoveSound()

	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://1841427728"
	sound.Volume = 1
	sound.Parent = baldi
	sound:Play()

	if baldi2Particle then
		baldi2Particle.Texture = "rbxassetid://15951405914"

		task.delay(0.15,function()
			if baldi2Particle then
				baldi2Particle.Texture = "rbxassetid://15953172586"
			end
		end)
	end

	sound.Ended:Connect(function()
		sound:Destroy()
	end)
end

local function Damage()

	if damageDone then return end
	damageDone = true

	local humanoid = targetPlayer.Character and targetPlayer.Character:FindFirstChildOfClass("Humanoid")

	if humanoid then
		humanoid:TakeDamage(100)

		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://98207961689599"
		sound.Parent = workspace
		sound:Play()

		sound.Ended:Connect(function()
			sound:Destroy()
			DestroyBaldi()
		end)
	end
end

local function RayCheck()

	if damageDone then return end

	local hrp = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
	local root = baldi.PrimaryPart or baldi:FindFirstChildWhichIsA("BasePart")

	if not hrp or not root then return end

	local direction = hrp.Position - root.Position

	if direction.Magnitude <= 15 then
		Damage()
	end
end

local function WatchDeath(character)

	local hum = character:WaitForChild("Humanoid")

	hum.Died:Connect(function()
		DestroyBaldi()
	end)
end

if targetPlayer.Character then
	WatchDeath(targetPlayer.Character)
end

targetPlayer.CharacterAdded:Connect(function(character)
	if not destroyed then
		WatchDeath(character)
	end
end)

task.spawn(function()

	while not destroyed do

		task.wait(3)

		local hrp = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
		local root = baldi.PrimaryPart or baldi:FindFirstChildWhichIsA("BasePart")

		if hrp and root then

			local direction = Vector3.new(
				hrp.Position.X-root.Position.X,
				0,
				hrp.Position.Z-root.Position.Z
			)

			if direction.Magnitude > 0 then

				local pos = root.Position + direction.Unit * 20

				baldi:PivotTo(
					CFrame.new(pos.X,pos.Y-2,pos.Z)
				)

				PlayMoveSound()

			end
		end
	end
end)

local connection
connection = RunService.Heartbeat:Connect(function()

	if destroyed then
		connection:Disconnect()
		return
	end

	RayCheck()
end)

local roomCount = 0

LatestRoom.Changed:Connect(function()

	roomCount += 1

	if roomCount >= 20 then

		if connection then
			connection:Disconnect()
		end

		DestroyBaldi()

	end
end)

end


function entityBehaviors.SA90()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local PlayerGui = Player:WaitForChild("PlayerGui")
local MainUI = PlayerGui:WaitForChild("MainUI")
local Jumpscare = MainUI:WaitForChild("Jumpscare")
local A90Gui = Jumpscare:WaitForChild("Jumpscare_A90")
local MainGameFolder = MainUI.Initiator.Main_Game
local A90Module = MainGameFolder.RemoteListener.Modules.A90
local MainGame = require(MainGameFolder)
local CameraShaker = require(ReplicatedStorage:WaitForChild("CameraShaker"))
local RNG = Random.new()
if A90Gui:GetAttribute("CustomA90Running") then
	return
end
A90Gui:SetAttribute("CustomA90Running", true)
local Running = true
local StaticRunning = false
local Cleaned = false
local Moved = false
local Intensity = 0
local StartLookVector = MainGame.cam.CFrame.LookVector
local CameraShake = CameraShaker.new(
	Enum.RenderPriority.Camera.Value,
	function(shakeCFrame)
		if Camera then
			Camera.CFrame = Camera.CFrame * shakeCFrame
		end
	end
)
CameraShake:Start()
local function setDeathCause(cause)
	local gameStats = ReplicatedStorage:FindFirstChild("GameStats")

	if not gameStats then
		return
	end

	local playerStats = gameStats:FindFirstChild("Player_" .. Player.Name)

	if not playerStats then
		return
	end

	local total = playerStats:FindFirstChild("Total")

	if not total then
		return
	end

	local deathCause = total:FindFirstChild("DeathCause")

	if deathCause then
		deathCause.Value = cause
	end
end

local function cleanup()
	if Cleaned then
		return
	end

	Cleaned = true
	Running = false
	StaticRunning = false

	pcall(function()
		A90Module.Spawn:Stop()
	end)

	pcall(function()
		CameraShake:Stop()
	end)

	A90Gui:SetAttribute("CustomA90Running", false)
end

SoundService.Main.Volume = 0

A90Gui.Face.Image = "http://www.roblox.com/asset/?id=12635832722"
A90Gui.FaceAngry.Image = "http://www.roblox.com/asset/?id=12635955412"

pcall(function()
	A90Module.Spawn.SoundGroup = nil
	A90Module.Hit.SoundGroup = nil
end)

A90Module.Spawn:Play()

A90Gui.BackgroundTransparency = 1
A90Gui.Face.Visible = true
A90Gui.FaceAngry.Visible = false
A90Gui.Static.Visible = true
A90Gui.Static2.Visible = true
A90Gui.Static.ImageTransparency = 1
A90Gui.Static2.ImageTransparency = 1
A90Gui.Face.ImageColor3 = Color3.new(0, 0, 0)
A90Gui.Face.Rotation = RNG:NextNumber(-5, 5)

A90Gui.Face.Position = UDim2.new(
	RNG:NextNumber(10, 90) / 100,
	0,
	RNG:NextNumber(10, 90) / 100,
	0
)

A90Gui.Visible = true

task.wait(0.03)

A90Gui.Face.ImageColor3 = Color3.new(1, 1, 1)

task.wait(0.28)

A90Gui.BackgroundTransparency = 0
A90Gui.Face.Rotation = 0
A90Gui.Face.Position = UDim2.new(0.5, 0, 0.49, 0)

task.wait(0.03)

A90Gui.StopIcon.Visible = true
A90Gui.BackgroundColor3 = Color3.new(0, 0, 0)
A90Gui.BackgroundTransparency = 1
A90Gui.Static.ImageTransparency = 0.8
A90Gui.Static2.ImageTransparency = 0.8

task.delay(0.2, function()
	A90Gui.StopIcon.Visible = false

	while Running do
		task.wait(0.03)

		if not Running then
			break
		end

		Intensity += 15

		local effectIntensity = 100 + Intensity * 0.5
		local randomColor = math.random(0, 1)

		A90Gui.Static.Position = UDim2.new(
			math.random(0, 100) / 100,
			0,
			math.random(0, 100) / 100,
			0
		)

		A90Gui.Static.Rotation = math.random(0, 1) * 180

		A90Gui.Static2.Position = UDim2.new(
			math.random(0, 100) / 100,
			0,
			math.random(0, 100) / 100,
			0
		)

		A90Gui.Static2.Rotation = math.random(0, 1) * 180

		A90Gui.Face.Position = UDim2.new(
			0.5,
			0,
			0.49,
			math.random(-1, 1)
		)

		A90Gui.FaceAngry.Position = UDim2.new(
			0.5 + RNG:NextNumber(-effectIntensity, effectIntensity) / 50000,
			0,
			0.49 + RNG:NextNumber(-effectIntensity, effectIntensity) / 30000,
			math.random(-1, 1)
		)

		A90Gui.FaceAngry.Rotation =
			RNG:NextNumber(-1, 1) * (Intensity * 0.0015)

		A90Gui.FaceAngry.ImageColor3 =
			Color3.new(1, randomColor, randomColor)

		if not Moved then
			local currentCamera = MainGame.cam
			local humanoid = MainGame.hum

			if currentCamera and humanoid then
				local currentLookVector = currentCamera.CFrame.LookVector

				local cameraMoved =
					(StartLookVector - currentLookVector).Magnitude > 0.4

				local playerMoved =
					humanoid.MoveDirection.Magnitude > 0.4

				if cameraMoved or playerMoved then
					Moved = true
				end
			end
		end
	end
end)

task.wait(0.3)

A90Gui.BackgroundColor3 = Color3.new(0, 0, 0)
A90Gui.BackgroundTransparency = 0
A90Gui.Static.ImageTransparency = 0
A90Gui.Static2.ImageTransparency = 0.5

task.wait(0.03)

A90Gui.Face.ImageColor3 = Color3.new(1, 0, 0)

task.wait(0.03)

A90Gui.Visible = false

task.wait(0.08)

if Moved then
	A90Gui.Visible = true
	A90Module.Hit:Play()

	task.wait(0.03)

	A90Gui.Face.ImageColor3 = Color3.new(1, 1, 1)

	task.wait(0.03)

	A90Gui.BackgroundTransparency = 0
	A90Gui.Static.ImageTransparency = 0
	A90Gui.Static2.ImageTransparency = 0.5

	task.wait(0.067)

	A90Gui.FaceAngry.Size = UDim2.new(0.8, 0, 0.8, 0)
	A90Gui.FaceAngry.Rotation = 0
	A90Gui.FaceAngry.ImageTransparency = 0
	A90Gui.FaceAngry.ImageColor3 = Color3.new(1, 0, 0)
	A90Gui.FaceAngry.Visible = true

	task.wait(0.067)

	A90Gui.FaceAngry.ImageColor3 = Color3.new(1, 1, 1)
	A90Gui.Face.Visible = false

	task.wait(0.75)

	Running = false

	task.wait()

	local Character = Player.Character
	local Humanoid =
		Character
		and Character:FindFirstChildOfClass("Humanoid")

	if Humanoid and Humanoid.Health > 0 then
		local Damage = 70
		local WillDie = Humanoid.Health <= Damage

		if WillDie then
			setDeathCause("A-90")
		end

		Humanoid:TakeDamage(Damage)
	end

	task.wait(0.1)

	A90Gui.FaceAngry.Visible = false
	A90Gui.BackgroundColor3 = Color3.new(1, 1, 1)
	A90Gui.Static.ImageTransparency = 1
	A90Gui.Static2.ImageTransparency = 1

	task.wait(0.067)

	A90Gui.BackgroundColor3 = Color3.new(1, 0, 0)

	task.wait(0.067)

	A90Gui.BackgroundColor3 = Color3.new(0, 0, 0)

	task.wait(0.067)

	CameraShake:ShakeOnce(25, 8, 0, 4)

	task.wait(0.03)

	A90Module.Spawn:Stop()

	A90Gui.BackgroundTransparency = 1
	A90Gui.Static.ImageTransparency = 0.5
	A90Gui.Static2.ImageTransparency = 0.5

	TweenService:Create(
		A90Gui.Static,
		TweenInfo.new(
			20,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),
		{
			ImageTransparency = 1
		}
	):Play()

	TweenService:Create(
		A90Gui.Static2,
		TweenInfo.new(
			5,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),
		{
			ImageTransparency = 1
		}
	):Play()

	local FaceSize = RNG:NextNumber(2, 3)

	A90Gui.FaceAngry.Rotation = RNG:NextNumber(-3, 3)
	A90Gui.FaceAngry.Visible = true
	A90Gui.FaceAngry.ImageColor3 = Color3.new(1, 0, 0)
	A90Gui.FaceAngry.Size = UDim2.new(FaceSize, 0, FaceSize, 0)

	TweenService:Create(
		A90Gui.FaceAngry,
		TweenInfo.new(
			5,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),
		{
			ImageTransparency = 1
		}
	):Play()

	SoundService.Main.Volume = 0

	local Equalizer =
		SoundService.Main:FindFirstChild("EqualizerSoundEffect")

	if Equalizer then
		Equalizer.Enabled = true
		Equalizer.HighGain = -50
		Equalizer.LowGain = 10
		Equalizer.MidGain = -50

		TweenService:Create(
			Equalizer,
			TweenInfo.new(
				15,
				Enum.EasingStyle.Quint,
				Enum.EasingDirection.InOut
			),
			{
				LowGain = 0,
				HighGain = 0,
				MidGain = 0
			}
		):Play()
	end

	TweenService:Create(
		SoundService.Main,
		TweenInfo.new(
			5,
			Enum.EasingStyle.Quint,
			Enum.EasingDirection.Out
		),
		{
			Volume = 1
		}
	):Play()

	StaticRunning = true

	task.spawn(function()
		while StaticRunning do
			task.wait()

			if not StaticRunning then
				break
			end

			local MaxPosition = 100.1

			A90Gui.Static.Position = UDim2.new(
				RNG:NextNumber(0, MaxPosition) / 100,
				0,
				RNG:NextNumber(0, MaxPosition) / 100,
				0
			)

			A90Gui.Static.Rotation = math.random(0, 1) * 180

			A90Gui.Static2.Position = UDim2.new(
				RNG:NextNumber(0, MaxPosition) / 100,
				0,
				RNG:NextNumber(0, MaxPosition) / 100,
				0
			)

			A90Gui.Static2.Rotation = math.random(0, 1) * 180
		end
	end)

	task.wait(20)

	StaticRunning = false
	A90Gui.Visible = false
	A90Gui.BackgroundTransparency = 0
	A90Gui.Static.ImageTransparency = 1
	A90Gui.Static2.ImageTransparency = 1

	cleanup()
else
	Running = false
	A90Module.Spawn:Stop()
	A90Gui.BackgroundTransparency = 1
	A90Gui.Visible = false
	CameraShake:ShakeOnce(5, 10, 0.1, 1)
	SoundService.Main.Volume = 1
	task.wait(1.2)
	cleanup()
end
end

function entityBehaviors.WH1T3()
local entity = spawner.Create({Entity = {Name = "WH1T3",
Asset = "91653443213214",HeightOffset = 5},Lights = {Flicker = {Enabled = false,Duration = 10},Shatter = false,Repair = false},Earthquake = {Enabled = false},CameraShake = {Enabled = false,Range = 200,Values = {1.5, 20, 0.1, 1}},
Movement = {Speed = 800,Delay = 5,Reversed = false},Rebounding = {Enabled = true,Type = "ambush",Min = 4,Max = 4,Delay = math.random(10, 30) / 10},Damage = {Enabled = true,Range = 100,Amount = 125},Crucifixion = {
Enabled = true,Range = 100,Resist = false,Break = true},Death = {Type = "Guiding",Hints = {"你死于WH1T3", "听取周围的声音", "观察它的规律", "反复进柜子躲避它"},Cause = "WH1T3"}})
entity:SetCallback("OnRebounding", function(startOfRebound)
	local entityModel = entity.Model
	local main = entityModel:WaitForChild("Main")
	local attachment = main:WaitForChild("Attachment")
	local AttachmentSwitch = main:WaitForChild("AttachmentSwitch")
	local sounds = {
		footsteps = main:WaitForChild("Footsteps"),
		playSound = main:WaitForChild("PlaySound"),
		switch = main:WaitForChild("Switch"),
		switchBack = main:WaitForChild("SwitchBack")
	}
	for _, c in attachment:GetChildren() do
		c.Enabled = (not startOfRebound)
	end
	for _, c in AttachmentSwitch:GetChildren() do
		c.Enabled = startOfRebound
	end
	if startOfRebound == true then
		sounds.footsteps.PlaybackSpeed = 0.35
		sounds.playSound.PlaybackSpeed = 0.25
		sounds.switch:Play()
	else
		sounds.footsteps.PlaybackSpeed = 0.25
		sounds.playSound.PlaybackSpeed = 0.16
		sounds.switchBack:Play()
	end
end)
entity:Run()
end

function entityBehaviors.TUMA()
local function Damage(Amount)
    local Players = game:GetService("Players")
    local Player = Players.LocalPlayer
    local Character = Player.Character or Player.CharacterAdded:Wait()
    local Humanoid = Character:WaitForChild("Humanoid")
    local DamageAmount = (Amount / 100) * Humanoid.MaxHealth
    local NewHealth = Humanoid.Health - DamageAmount
    if NewHealth <= 0 then
        Player:SetAttribute("Alive", false)
        replicatesignal(Player.Kill)
    else
        Humanoid.Health = NewHealth
    end
end

local function LoadCustomInstance(source)
    local model
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    return model
end

local function MainExecution()
    local player = game.Players.LocalPlayer
    local character = player.Character
    if not character then
        character = player.CharacterAdded:Wait()
    end
    local humanoid = character:FindFirstChildWhichIsA("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end
    local chasingEntity = LoadCustomInstance(86163085571492)
    if not chasingEntity then
        return
    end
    task.spawn(function()
        wait(30)
        if chasingEntity and chasingEntity.Parent then
            chasingEntity:Destroy()
        end
    end)
    local entityPart
    if chasingEntity:IsA("Model") then
        if chasingEntity.PrimaryPart then
            entityPart = chasingEntity.PrimaryPart
        else
            entityPart = chasingEntity:FindFirstChildWhichIsA("BasePart")
        end
    else
        entityPart = chasingEntity:FindFirstChildWhichIsA("BasePart")
    end
    if not entityPart then
        chasingEntity:Destroy()
        return
    end
    local humanoidRootPart = character:WaitForChild("HumanoidRootPart")
    entityPart.CFrame = humanoidRootPart.CFrame * CFrame.new(0, 0, 40)
    local function ColorEnvironment()
        local player = game.Players.LocalPlayer
        local character = player.Character
        local function IsMonsterPart(part)
            if part:IsA("Model") and (part:GetAttribute("Monster") or part.Name:find("Monster") or part.Name:find("Entity")) then
                return true
            end
            local ancestor = part.Parent
            while ancestor do
                if ancestor:IsA("Model") and (ancestor:GetAttribute("Monster") or ancestor.Name:find("Monster") or ancestor.Name:find("Entity")) then
                    return true
                end
                ancestor = ancestor.Parent
            end
            return false
        end
        for transparency = 0, 0.8, 0.1 do
            for _, part in pairs(workspace:GetDescendants()) do
                if part:IsA("BasePart") then
                    local isPlayerPart = character and (part:IsDescendantOf(character) or part.Name == "HumanoidRootPart")
                    local isMonster = IsMonsterPart(part)
                    local isSpawnLocation = part:IsA("SpawnLocation") or (part.Parent and part.Parent:IsA("SpawnLocation"))
                    local isChasingEntity = part:IsDescendantOf(chasingEntity)
                    if not isPlayerPart and not isMonster and not isChasingEntity and not part:IsA("Terrain") and not isSpawnLocation then
                        task.spawn(function()
                            local originalColor = part.Color
                            local originalMaterial = part.Material
                            for i = 0, 1, 0.1 do
                                if part and part.Parent then
                                    part.Color = originalColor:Lerp(Color3.fromRGB(255, 105, 180), i)
                                    part.Material = Enum.Material.Neon
                                    part.Transparency = transparency
                                    wait(0.05)
                                end
                            end
                        end)
                    end
                end
            end
            wait(0.5)
        end
    end
    local function TriggerSimpleJumpscare()
        local jumpscareGui = Instance.new("ScreenGui")
        jumpscareGui.Name = "SimpleJumpscare"
        jumpscareGui.Parent = player:WaitForChild("PlayerGui")
        jumpscareGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        local jumpscareImage = Instance.new("ImageLabel")
        jumpscareImage.Name = "JumpscareImage"
        jumpscareImage.Parent = jumpscareGui
        jumpscareImage.BackgroundTransparency = 1
        jumpscareImage.Position = UDim2.new(0.5, 0, 0.5, 0)
        jumpscareImage.AnchorPoint = Vector2.new(0.5, 0.5)
        jumpscareImage.Size = UDim2.new(0.01, 0, 0.01, 0)
        jumpscareImage.Image = "rbxassetid://2142657118"
        jumpscareImage.ImageColor3 = Color3.fromRGB(203, 73, 208)
        jumpscareImage.ImageTransparency = 1
        local killSound = Instance.new("Sound")
        killSound.SoundId = "rbxassetid://139300381946118"
        killSound.Volume = 3
        killSound.Parent = workspace
        local tweenService = game:GetService("TweenService")
        local function ExecuteJumpscareSequence()
            tweenService:Create(jumpscareImage, TweenInfo.new(0.5), {
                ImageTransparency = 0
            }):Play()
            tweenService:Create(jumpscareImage, TweenInfo.new(0.5), {
                Size = UDim2.new(0.8, 0, 0.8, 0),
                Position = UDim2.new(0.5, 0, 0.5, 0)
            }):Play()
            killSound:Play()
            spawn(function()
                wait(0.3)
                local char = player.Character
                if char then
                    local hum = char:FindFirstChildWhichIsA("Humanoid")
                    if hum then
                        hum:TakeDamage(100)
                        if game.ReplicatedStorage.GameStats["Player_" .. player.Name] then
                            game.ReplicatedStorage.GameStats["Player_" .. player.Name].Total.DeathCause.Value = "Threat"
                        end
                        firesignal(game.ReplicatedStorage.RemotesFolder.DeathHint.OnClientEvent, {
                            "你死于Threat...",
                            "威胁如影随形...",
                            "在它看见你之前躲起来..."
                        }, "Blue")
                    end
                end
            end)
            wait(0.5)
            tweenService:Create(jumpscareImage, TweenInfo.new(1), {
                ImageTransparency = 1
            }):Play()
            wait(1)
            killSound:Destroy()
            jumpscareGui:Destroy()
        end
        ExecuteJumpscareSequence()
    end
    local function StartRaycastDamage()
        while true do
            local char = player.Character
            if char then
                local hum = char:FindFirstChildWhichIsA("Humanoid")
                if hum and hum.Health > 0 then
                    local rayOrigin = Vector3.new(
                        math.random(-50, 50),
                        math.random(5, 20),
                        math.random(-50, 50)
                    )
                    local rayDirection = (char.HumanoidRootPart.Position - rayOrigin).Unit * 10
                    local raycastResult = workspace:Raycast(rayOrigin, rayDirection)
                    if raycastResult and raycastResult.Instance:IsDescendantOf(char) then
                        Damage(100)
                        TriggerSimpleJumpscare()
                        if chasingEntity and chasingEntity.Parent then
                            chasingEntity:Destroy()
                        end
                        break
                    end
                end
            end
            wait(0.5)
        end
    end
    local function SetupCollisionDetection()
        if entityPart then
            entityPart.Touched:Connect(function(hit)
                local hitCharacter = hit:FindFirstAncestorWhichIsA("Model")
                if hitCharacter and hitCharacter == character then
                    if not character:GetAttribute("Hiding") then
                        Damage(100)
                        TriggerSimpleJumpscare()
                        if chasingEntity and chasingEntity.Parent then
                            chasingEntity:Destroy()
                        end
                    end
                end
            end)
        end
    end
    local function StartChasing()
        local RunService = game:GetService("RunService")
        local chasingSpeed = 11
        local isChasing = true
        local detectionInterval = 0.5
        local lastDetectionTime = 0
        local chaseConnection
        chaseConnection = RunService.RenderStepped:Connect(function(deltaTime)
            if not isChasing or not chasingEntity or not chasingEntity.Parent then
                if chaseConnection then
                    chaseConnection:Disconnect()
                end
                return
            end
            local currentCharacter = player.Character
            if not currentCharacter then
                if chasingEntity and chasingEntity.Parent then
                    chasingEntity:Destroy()
                end
                isChasing = false
                if chaseConnection then
                    chaseConnection:Disconnect()
                end
                return
            end
            local currentHumanoid = currentCharacter:FindFirstChildWhichIsA("Humanoid")
            if not currentHumanoid or currentHumanoid.Health <= 0 then
                if chasingEntity and chasingEntity.Parent then
                    chasingEntity:Destroy()
                end
                isChasing = false
                if chaseConnection then
                    chaseConnection:Disconnect()
                end
                return
            end
            local target = currentCharacter.HumanoidRootPart
            if not target then
                return
            end
            local direction = (target.Position - entityPart.Position).Unit
            local moveVector = direction * chasingSpeed * deltaTime
            entityPart.Position = entityPart.Position + moveVector
            entityPart.CFrame = CFrame.lookAt(entityPart.Position, target.Position)
            local currentTime = tick()
            if currentTime - lastDetectionTime >= detectionInterval then
                lastDetectionTime = currentTime
                local rayOrigin = entityPart.Position
                local rayDirection = (target.Position - rayOrigin).Unit * 10
                local ray = Ray.new(rayOrigin, rayDirection)
                local hit = workspace:FindPartOnRay(ray, chasingEntity)
                if hit and hit:IsDescendantOf(currentCharacter) and not currentCharacter:GetAttribute("Hiding") then
                    isChasing = false
                    Damage(100)
                    TriggerSimpleJumpscare()
                    if chasingEntity and chasingEntity.Parent then
                        chasingEntity:Destroy()
                    end
                    if chaseConnection then
                        chaseConnection:Disconnect()
                    end
                end
            end
            local distance = (entityPart.Position - target.Position).Magnitude
            if distance < 2 then
                isChasing = false
                Damage(100)
                TriggerSimpleJumpscare()
                if chasingEntity and chasingEntity.Parent then
                    chasingEntity:Destroy()
                end
                if chaseConnection then
                    chaseConnection:Disconnect()
                end
            end
        end)
        return chaseConnection
    end
    local function Cleanup()
        if chasingEntity and chasingEntity.Parent then
            chasingEntity:Destroy()
        end
    end
    game:GetService("Players").PlayerRemoving:Connect(function(leavingPlayer)
        if leavingPlayer == player then
            Cleanup()
        end
    end)
    humanoid.Died:Connect(function()
        Cleanup()
    end)
    SetupCollisionDetection()
    StartChasing()
    task.spawn(StartRaycastDamage)
    task.spawn(function()
        ColorEnvironment()
    end)
end
MainExecution()
end
function entityBehaviors.OSAB()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Camera = workspace.CurrentCamera

local function isPlayerLookingAtEntity(entity)
    local player = Players.LocalPlayer
    local character = player.Character
    if not character then return false end

    local head = character:FindFirstChild("Head")
    if not head then return false end

    local entityPosition
    if entity:IsA("Model") then
        local primary = entity.PrimaryPart or entity:FindFirstChildWhichIsA("BasePart")
        if not primary then return false end
        entityPosition = primary.Position
    else
        entityPosition = entity.Position
    end

    local cameraDirection = Camera.CFrame.LookVector
    local toEntity = (entityPosition - head.Position).Unit

    local dot = cameraDirection:Dot(toEntity)
    return dot > 0.7
end

local damageConnection

local function setParticleTransparency(model, value)
    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("ParticleEmitter") then
            obj.Transparency = NumberSequence.new(value)
        end
    end
end

local function fadeParticles(model, fromValue, toValue, duration)
    local emitters = {}

    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("ParticleEmitter") then
            table.insert(emitters, obj)
            obj.Transparency = NumberSequence.new(fromValue)
        end
    end

    local startTime = tick()

    while tick() - startTime < duration do
        local alpha = (tick() - startTime) / duration
        local value = fromValue + (toValue - fromValue) * alpha

        for _, emitter in ipairs(emitters) do
            emitter.Transparency = NumberSequence.new(value)
        end

        RunService.Heartbeat:Wait()
    end

    for _, emitter in ipairs(emitters) do
        emitter.Transparency = NumberSequence.new(toValue)
    end
end

local function startDamageLoop(entity)
    if damageConnection then
        damageConnection:Disconnect()
    end

    local lastDamageTime = 0

    damageConnection = RunService.Heartbeat:Connect(function(deltaTime)
        if not entity or not entity.Parent then
            damageConnection:Disconnect()
            return
        end

        if not isPlayerLookingAtEntity(entity) then
            lastDamageTime = lastDamageTime + deltaTime

            if lastDamageTime >= 0.5 then
                lastDamageTime = 0

                local Player = Players.LocalPlayer
                local Character = Player.Character or Player.CharacterAdded:Wait()
                local Humanoid = Character:WaitForChild("Humanoid")

                local NewHealth = Humanoid.Health - 10
                Humanoid.Health = NewHealth

                if NewHealth <= 0 then
                    Player:SetAttribute("Alive", false)

                    if game.ReplicatedStorage:FindFirstChild("Kill") then
                        game.ReplicatedStorage.Kill:FireServer(Player)
                    end
                end
            end
        end
    end)
end

function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local function LoadCustomInstance(source)
    local model

    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)

        if success and result then
            model = result
        end
    end

    if model then
        model.Parent = workspace

        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end

    return model
end

local function fadeOutAndDestroy(model)
    fadeParticles(model, 0, 1, 1)

    if model then
        model:Destroy()
    end
end

local s = LoadCustomInstance(124110962492998)

if not s then
    return
end

if s:IsA("Model") then
    if s.PrimaryPart then
        s:SetPrimaryPartCFrame(GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(5, 0.8, -15))
    else
        local primary = s:FindFirstChildWhichIsA("BasePart")

        if primary then
            s.PrimaryPart = primary
            s:SetPrimaryPartCFrame(GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(5, 0.8, -15))
        end
    end
else
    local entity = s:FindFirstChildWhichIsA("BasePart")

    if entity then
        entity.CFrame = GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(5, 0.8, -15)

        if entity:FindFirstChild("Part") then
            entity.Part.CFrame = entity.CFrame
        end
    end
end

local Obsession = s:FindFirstChild("Obsession")

if not Obsession and s.Name == "Obsession" then
    Obsession = s
end

setParticleTransparency(s, 1)

fadeParticles(s, 1, 0, 1)

startDamageLoop(s)

game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()

if damageConnection then
    damageConnection:Disconnect()
end

fadeOutAndDestroy(s)
end
function entityBehaviors.Hunger()
function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local function LoadCustomInstance(source)
    local model
    
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    
    return model
end

local s = LoadCustomInstance(138426557790457)
if not s then
    return
end

if s:IsA("Model") then
    if s.PrimaryPart then
        s:SetPrimaryPartCFrame(GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 0.8, -25))
    else
        local primary = s:FindFirstChildWhichIsA("BasePart")
        if primary then
            s.PrimaryPart = primary
            s:SetPrimaryPartCFrame(GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 0.8, -25))
        end
    end
else
    local entity = s:FindFirstChildWhichIsA("BasePart")
    if entity then
        entity.CFrame = GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 0.8, -25)
        if entity:FindFirstChild("Part") then
            entity.Part.CFrame = entity.CFrame
        end
    end
end
local hunger = s:FindFirstChild("Hunger")
if not hunger and s.Name == "Hunger" then
    hunger = s
end

if hunger then
    local rushNew = hunger:FindFirstChild("RushNew")
    if rushNew then
        local attachment = rushNew:FindFirstChild("Attachment")
        if attachment then
            local particle = attachment:FindFirstChild("ParticleEmitter")
            if particle and particle:IsA("ParticleEmitter") then
                particle.Transparency = NumberSequence.new(1)
                wait(12)
                local startTime = tick()
                local fadeDuration = 5
                while tick() - startTime < fadeDuration do
                    local elapsed = tick() - startTime
                    local transparency = math.clamp(1 - (elapsed / fadeDuration), 0, 1)
                    particle.Transparency = NumberSequence.new(transparency)
                    game:GetService("RunService").Heartbeat:Wait()
                end
                particle.Transparency = NumberSequence.new(0)
                require(game.Players.LocalPlayer.PlayerGui.MainUI.Initiator.Main_Game).caption("I have no strength to run.. I am very hungry", true)
                game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()
                s:Destroy()
            end
        end
    end
end
end

function entityBehaviors.kITTY()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local function LoadCustomInstance(source)
    local model
    
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    
    return model
end

local function isPlayerLookingAtModel(model)
    local player = Players.LocalPlayer
    local character = player.Character
    if not character then return false end
    
    local head = character:FindFirstChild("Head")
    if not head then return false end
    
    local camera = Workspace.CurrentCamera
    if not camera then return false end
    
    local modelPosition
    if model:IsA("Model") then
        if model.PrimaryPart then
            modelPosition = model.PrimaryPart.Position
        else
            local primary = model:FindFirstChildWhichIsA("BasePart")
            if primary then
                modelPosition = primary.Position
            else
                return false
            end
        end
    else
        modelPosition = model.Position
    end
    
    local cameraCFrame = camera.CFrame
    local cameraDirection = cameraCFrame.LookVector
    local toModel = (modelPosition - cameraCFrame.Position).Unit
    
    local dot = cameraDirection:Dot(toModel)
    return dot > 0.9
end

local function raycastToPlayer(model, maxDistance)
    local player = Players.LocalPlayer
    local character = player.Character
    if not character then return false end
    
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    if not humanoidRootPart then return false end
    
    local modelPosition
    if model:IsA("Model") then
        if model.PrimaryPart then
            modelPosition = model.PrimaryPart.Position
        else
            local primary = model:FindFirstChildWhichIsA("BasePart")
            if primary then
                modelPosition = primary.Position
            else
                return false
            end
        end
    else
        modelPosition = model.Position
    end
    
    local direction = (humanoidRootPart.Position - modelPosition)
    local distance = direction.Magnitude
    
    if distance <= maxDistance then
        local raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
        raycastParams.FilterDescendantsInstances = {model}
        raycastParams.IgnoreWater = true
        
        local raycastResult = Workspace:Raycast(
            modelPosition,
            direction.Unit * maxDistance,
            raycastParams
        )
        
        if raycastResult then
            local hitPart = raycastResult.Instance
            if hitPart and hitPart:IsDescendantOf(character) then
                return true
            end
        end
    end
    
    return false
end

local function updateParticleVisibility(model, isVisible)
    if not model then return end
    
    local ObsessionNew = model:FindFirstChild("ObsessionNew")
    if not ObsessionNew then
        ObsessionNew = model:FindFirstChild("Obsession")
    end
    
    if ObsessionNew then
        local attachment = ObsessionNew:FindFirstChildOfClass("Attachment")
        if attachment then
            local particleEmitter = attachment:FindFirstChildOfClass("ParticleEmitter")
            if particleEmitter then
                particleEmitter.Transparency = NumberSequence.new(isVisible and 1 or 0)
            end
        end
    end
end

local currentRoom = GetRoom()
if not currentRoom then
    return
end

local assetsFolder = currentRoom:FindFirstChild("Assets")
if not assetsFolder then
    return
end

local pillars = {}
for _, child in ipairs(assetsFolder:GetChildren()) do
    if child.Name == "Pillar" and child:IsA("Model") then
        table.insert(pillars, child)
    end
end

if #pillars == 0 then
    return
end

local randomPillar = pillars[math.random(1, #pillars)]

local s = LoadCustomInstance(88484943740859)
if not s then
    return
end

local Kitty = s:FindFirstChild("Kitty")
if not Kitty and s.Name == "Kitty" then
    Kitty = s
end

if randomPillar.PrimaryPart then
    if s:IsA("Model") then
        if s.PrimaryPart then
            s:SetPrimaryPartCFrame(randomPillar.PrimaryPart.CFrame + Vector3.new(5, 0, 0))
        else
            local primary = s:FindFirstChildWhichIsA("BasePart")
            if primary then
                s.PrimaryPart = primary
                s:SetPrimaryPartCFrame(randomPillar.PrimaryPart.CFrame + Vector3.new(5, 0, 0))
            end
        end
    else
        local entity = s:FindFirstChildWhichIsA("BasePart")
        if entity then
            entity.CFrame = randomPillar.PrimaryPart.CFrame + Vector3.new(5, 0, 0)
            if entity:FindFirstChild("Part") then
                entity.Part.CFrame = entity.CFrame
            end
        end
    end
else
    local pillarBasePart = randomPillar:FindFirstChildWhichIsA("BasePart")
    if pillarBasePart then
        if s:IsA("Model") then
            if s.PrimaryPart then
                s:SetPrimaryPartCFrame(pillarBasePart.CFrame + Vector3.new(2, 0, 0))
            else
                local primary = s:FindFirstChildWhichIsA("BasePart")
                if primary then
                    s.PrimaryPart = primary
                    s:SetPrimaryPartCFrame(pillarBasePart.CFrame + Vector3.new(2, 0, 0))
                end
            end
        else
            local entity = s:FindFirstChildWhichIsA("BasePart")
            if entity then
                entity.CFrame = pillarBasePart.CFrame + Vector3.new(2, 0, 0)
                if entity:FindFirstChild("Part") then
                    entity.Part.CFrame = entity.CFrame
                end
            end
        end
    end
end

local canHide = false
local hasHidden = false
local spawnTime = tick()

local raycastConnection
raycastConnection = RunService.Heartbeat:Connect(function()
    if not s or not s.Parent then
        raycastConnection:Disconnect()
        return
    end
    
    if not canHide then
        if tick() - spawnTime >= 5 then
            canHide = true
        else
            return
        end
    end
    
    if hasHidden then
        return
    end
    
    local inRange = raycastToPlayer(s, 12)
    local isLooking = isPlayerLookingAtModel(s)
    
    if inRange or isLooking then
        updateParticleVisibility(s, true)
        hasHidden = true
    end
end)

game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()
if raycastConnection then
    raycastConnection:Disconnect()
end
s:Destroy()
end

function entityBehaviors.Hunger()
function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local function LoadCustomInstance(source)
    local model
    
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    
    return model
end

local s = LoadCustomInstance(138426557790457)
if not s then
    return
end

if s:IsA("Model") then
    if s.PrimaryPart then
        s:SetPrimaryPartCFrame(GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 0.8, -25))
    else
        local primary = s:FindFirstChildWhichIsA("BasePart")
        if primary then
            s.PrimaryPart = primary
            s:SetPrimaryPartCFrame(GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 0.8, -25))
        end
    end
else
    local entity = s:FindFirstChildWhichIsA("BasePart")
    if entity then
        entity.CFrame = GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 0.8, -25)
        if entity:FindFirstChild("Part") then
            entity.Part.CFrame = entity.CFrame
        end
    end
end
local hunger = s:FindFirstChild("Hunger")
if not hunger and s.Name == "Hunger" then
    hunger = s
end

if hunger then
    local rushNew = hunger:FindFirstChild("RushNew")
    if rushNew then
        local attachment = rushNew:FindFirstChild("Attachment")
        if attachment then
            local particle = attachment:FindFirstChild("ParticleEmitter")
            if particle and particle:IsA("ParticleEmitter") then
                particle.Transparency = NumberSequence.new(1)
                wait(12)
                local startTime = tick()
                local fadeDuration = 5
                while tick() - startTime < fadeDuration do
                    local elapsed = tick() - startTime
                    local transparency = math.clamp(1 - (elapsed / fadeDuration), 0, 1)
                    particle.Transparency = NumberSequence.new(transparency)
                    game:GetService("RunService").Heartbeat:Wait()
                end
                particle.Transparency = NumberSequence.new(0)
                require(game.Players.LocalPlayer.PlayerGui.MainUI.Initiator.Main_Game).caption("I have no strength to run.. I am very hungry", true)
                game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()
                s:Destroy()
            end
        end
    end
end
end

function entityBehaviors.HIMS()
local entity = spawner.Create({Entity = {Name = "Him",
Asset = "86311109309225",HeightOffset = 0},Lights = {Flicker = {Enabled = false,Duration = 10},Shatter = false,Repair = false},Earthquake = {Enabled = false},CameraShake = {Enabled = false,Range = 200,Values = {1.5, 20, 0.1, 1}},
Movement = {Speed = 300,Delay = 5,Reversed = false},Rebounding = {Enabled = true,Type = "ambush",Min = 4,Max = 4,Delay = math.random(5, 30) / 10},Damage = {Enabled = true,Range = 100,Amount = 125},Crucifixion = {
Enabled = true,Range = 100,Resist = false,Break = true},Death = {Type = "Guiding",Hints = {"你死于Him", "竭力的嘶吼声预告着它要到来", "观察它的规律", "反复进柜子躲避它"},Cause = "Him"}})
entity:SetCallback("OnRebounding", function(startOfRebound)
	local entityModel = entity.Model
	local main = entityModel:WaitForChild("Main")
	local attachment = main:WaitForChild("Attachment")
	local AttachmentSwitch = main:WaitForChild("AttachmentSwitch")
	local sounds = {
		footsteps = main:WaitForChild("Footsteps"),
		playSound = main:WaitForChild("PlaySound"),
		switch = main:WaitForChild("Switch"),
		switchBack = main:WaitForChild("SwitchBack")
	}
	for _, c in attachment:GetChildren() do
		c.Enabled = (not startOfRebound)
	end
	for _, c in AttachmentSwitch:GetChildren() do
		c.Enabled = startOfRebound
	end
	if startOfRebound == true then
		sounds.footsteps.PlaybackSpeed = 0.35
		sounds.playSound.PlaybackSpeed = 0.25
		sounds.switch:Play()
	else
		sounds.footsteps.PlaybackSpeed = 0.25
		sounds.playSound.PlaybackSpeed = 0.16
		sounds.switchBack:Play()
	end
end)
entity:Run()
end

function entityBehaviors.bkeyes()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Camera = workspace.CurrentCamera

local function isPlayerLookingAtEntity(entity)
    local player = Players.LocalPlayer
    local character = player.Character
    if not character then return false end

    local head = character:FindFirstChild("Head")
    if not head then return false end

    local entityPosition

    if entity:IsA("Model") then
        local primary = entity.PrimaryPart or entity:FindFirstChildWhichIsA("BasePart")
        if not primary then return false end
        entityPosition = primary.Position
    else
        entityPosition = entity.Position
    end

    local cameraDirection = Camera.CFrame.LookVector
    local toEntity = (entityPosition - head.Position).Unit

    local dot = cameraDirection:Dot(toEntity)
    return dot > 0.7
end

local function setParticleTransparency(model, value)
    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("ParticleEmitter") then
            obj.Transparency = NumberSequence.new(value)
        end
    end
end

local function fadeParticles(model, fromValue, toValue, duration)
    local emitters = {}

    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("ParticleEmitter") then
            table.insert(emitters, obj)
        end
    end

    local startTime = tick()

    while tick() - startTime < duration do
        local alpha = (tick() - startTime) / duration
        local value = fromValue + (toValue - fromValue) * alpha

        for _, emitter in ipairs(emitters) do
            emitter.Transparency = NumberSequence.new(value)
        end

        RunService.Heartbeat:Wait()
    end

    for _, emitter in ipairs(emitters) do
        emitter.Transparency = NumberSequence.new(toValue)
    end
end

local damageConnection

local function startDamageLoop(entity)
    if damageConnection then
        damageConnection:Disconnect()
    end

    local lastDamageTime = 0

    damageConnection = RunService.Heartbeat:Connect(function(deltaTime)
        if not entity or not entity.Parent then
            damageConnection:Disconnect()
            return
        end

        if isPlayerLookingAtEntity(entity) then
            lastDamageTime = lastDamageTime + deltaTime

            if lastDamageTime >= 0.05 then
                lastDamageTime = 0

                local Player = Players.LocalPlayer
                local Character = Player.Character or Player.CharacterAdded:Wait()
                local Humanoid = Character:WaitForChild("Humanoid")

                if Humanoid.Health > 0 then
                    local NewHealth = Humanoid.Health - 5

                    if NewHealth <= 0 then
                        Humanoid.Health = 0
                        Player:SetAttribute("Alive", false)

                        if game.ReplicatedStorage:FindFirstChild("Kill") then
                            game.ReplicatedStorage.Kill:FireServer(Player)
                        end
                    else
                        Humanoid.Health = NewHealth
                    end
                end
            end
        end
    end)
end

function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local function LoadCustomInstance(source)
    local model

    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)

        if success and result then
            model = result
        end
    end

    if model then
        model.Parent = workspace

        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end

    return model
end

local s = LoadCustomInstance(130034778193642)

if not s then
    return
end

local targetPart
local currentRoom = GetRoom()

if currentRoom then
    local doorModel = currentRoom:FindFirstChild("Door")

    if doorModel then
        targetPart = doorModel:FindFirstChild("Door")
    end
end

local targetCFrame

if targetPart and targetPart:IsA("BasePart") then
    targetCFrame = targetPart.CFrame
else
    targetCFrame = GetRoom():WaitForChild("RoomEntrance").CFrame
end

if s:IsA("Model") then
    if s.PrimaryPart then
        s:SetPrimaryPartCFrame(targetCFrame * CFrame.new(0, 0, 5))
    else
        local primary = s:FindFirstChildWhichIsA("BasePart")

        if primary then
            s.PrimaryPart = primary
            s:SetPrimaryPartCFrame(targetCFrame * CFrame.new(0, 0, 5))
        end
    end
else
    local entity = s:FindFirstChildWhichIsA("BasePart")

    if entity then
        entity.CFrame = targetCFrame * CFrame.new(0, 0, 5)

        if entity:FindFirstChild("Part") then
            entity.Part.CFrame = entity.CFrame
        end
    end
end

local Brokeneyes = s:FindFirstChild("Broken eyes")

if not Brokeneyes and s.Name == "Broken eyes" then
    Brokeneyes = s
end

setParticleTransparency(s, 1)

fadeParticles(s, 1, 0, 2)

startDamageLoop(s)

game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()

if damageConnection then
    damageConnection:Disconnect()
end

fadeParticles(s, 0, 1, 2)

s:Destroy()
end

function entityBehaviors.dread()
function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(tostring(game.ReplicatedStorage.GameData.LatestRoom.Value))
end

local function LoadCustomInstance(source)
    local model
    
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    
    return model
end

local function Damage(Amount)
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")

    local Player = Players.LocalPlayer
    local Character = Player.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")

    if not Humanoid or Humanoid.Health <= 0 or Character:GetAttribute("Hiding") then
        return false
    end

    local DamageAmount = (Amount / 100) * Humanoid.MaxHealth
    local OldHealth = Humanoid.Health

    if OldHealth <= DamageAmount then
        local GameStats = ReplicatedStorage:FindFirstChild("GameStats")
        local PlayerStats = GameStats and GameStats:FindFirstChild("Player_" .. Player.Name)
        local Total = PlayerStats and PlayerStats:FindFirstChild("Total")
        local DeathCause = Total and Total:FindFirstChild("DeathCause")

        if DeathCause then
            DeathCause.Value = "ClockDread"
        end
    end

    Humanoid.Health = math.max(0, OldHealth - DamageAmount)
    return true
end

local s = LoadCustomInstance(128969616828176)
if not s then
    return
end

if s:IsA("Model") then
    if s.PrimaryPart then
        s:SetPrimaryPartCFrame(GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, -3.6, -25))
    else
        local primary = s:FindFirstChildWhichIsA("BasePart")
        if primary then
            s.PrimaryPart = primary
            s:SetPrimaryPartCFrame(GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, -3.6, -25))
        end
    end
else
    local entity = s:FindFirstChildWhichIsA("BasePart")
    if entity then
        entity.CFrame = GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, -3.6, -25)
        if entity:FindFirstChild("Part") then
            entity.Part.CFrame = entity.CFrame
        end
    end
end

local sound1 = Instance.new("Sound")
sound1.SoundId = "rbxassetid://139804031181000"
sound1.Parent = workspace
sound1.Looped = false
sound1.Volume = 1
local soundCount = math.random(3, 10)

for i = 1, soundCount do
    sound1:Play()
    sound1.Ended:Wait()
end
sound1:Destroy()

local sound2 = Instance.new("Sound")
sound2.SoundId = "rbxassetid://137004686137325"
sound2.Parent = workspace
sound2.Looped = false
sound2.Volume = 1
sound2.PlaybackSpeed = 0.8
sound2:Play()

local player = game.Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Parent = player:WaitForChild("PlayerGui")
local image = Instance.new("ImageLabel")
image.Image = "rbxassetid://100734201255797"
image.BackgroundTransparency = 1
image.Size = UDim2.new(1, 0, 1, 0)
image.Position = UDim2.new(0.5, 0, 0.5, 0)
image.AnchorPoint = Vector2.new(0.5, 0.5)
image.Parent = gui
image.ZIndex = 999
image.ScaleType = Enum.ScaleType.Fit
image.BackgroundTransparency = 1
image.ImageTransparency = 1
image.ImageColor3 = Color3.fromRGB(255, 255, 255)

local blur = Instance.new("BlurEffect")
blur.Size = 2
blur.Parent = game:GetService("Lighting")

for i = 0, 1, 0.05 do
    image.ImageTransparency = 1 - (i * 0.1)
    local offsetX = (math.random() - 0.5) * 2
    local offsetY = (math.random() - 0.5) * 2
    image.Position = UDim2.new(0.5, offsetX, 0.5, offsetY)
    wait(0.05)
end

image.ImageTransparency = 0.9
image.Position = UDim2.new(0.5, 0, 0.5, 0)
local hasTriggered = false
local startStay = tick()
while tick() - startStay < 2 do
    local offsetX = (math.random() - 0.5) * 2
    local offsetY = (math.random() - 0.5) * 2
    image.Position = UDim2.new(0.5, offsetX, 0.5, offsetY)
    local character = player.Character
    if character then
        local humanoid = character:FindFirstChildWhichIsA("Humanoid")
        if humanoid and humanoid.Health > 0 then
            local isHiding = character:GetAttribute("Hiding")
            if not isHiding and not hasTriggered then
                hasTriggered = Damage(100)
            end
        end
    end

    wait(0.05)
end

for i = 1, 0, -0.05 do
    image.ImageTransparency = 0.9 + (1 - i) * 0.1

    local offsetX = (math.random() - 1) * 2
    local offsetY = (math.random() - 1) * 2
    image.Position = UDim2.new(0.5, offsetX, 0.5, offsetY)

    wait(0.05)
end

image:Destroy()
gui:Destroy()
blur:Destroy()

sound2:Destroy()

task.wait(20)

if s and s.Parent then
    s:Destroy()
end

end

function entityBehaviors.DEPTH1()
local TweenService = game:GetService("TweenService")
local targetColor = Color3.fromRGB(21, 0, 255)
local fadeDuration = 1

local fadeInfo = TweenInfo.new(
    fadeDuration,
    Enum.EasingStyle.Linear,
    Enum.EasingDirection.Out
)

local function createFadeTween(object)
    if object:IsA("BasePart") or object:IsA("Light") then
        local tween = TweenService:Create(object, fadeInfo, {Color = targetColor})
        tween:Play()
        return tween
    end
    return nil
end

local function modifyObjectsWithTween()
    local allTweens = {}
    for _, room in pairs(workspace.CurrentRooms:GetChildren()) do
        if room:IsA("Model") then
            local assets = room:FindFirstChild("Assets")
            if assets then
                for _, chandelier in pairs(assets:GetChildren()) do
                    if chandelier:IsA("Model") and chandelier.Name == "Chandelier" then
                        local lightFixture = chandelier:FindFirstChild("LightFixture")
                        if lightFixture then
                            local pointLight = lightFixture:FindFirstChild("PointLight")
                            if pointLight and pointLight:IsA("PointLight") then
                                table.insert(allTweens, createFadeTween(pointLight))
                            end
                            
                            local spotLight = lightFixture:FindFirstChild("SpotLight")
                            if spotLight and spotLight:IsA("SpotLight") then
                                table.insert(allTweens, createFadeTween(spotLight))
                            end
                            
                            local neon = lightFixture:FindFirstChild("Neon")
                            if neon and neon:IsA("BasePart") then
                                table.insert(allTweens, createFadeTween(neon))
                            end
                        end
                    end
                end
                local lightFixtures = assets:FindFirstChild("Light_Fixtures")
                if lightFixtures then
                    for _, lightStand in pairs(lightFixtures:GetChildren()) do
                        if lightStand:IsA("Model") and lightStand.Name == "LightStand" then
                            local lightFixture = lightStand:FindFirstChild("LightFixture")
                            if lightFixture then
                                local pointLight = lightFixture:FindFirstChild("PointLight")
                                if pointLight and pointLight:IsA("PointLight") then
                                    table.insert(allTweens, createFadeTween(pointLight))
                                end
                                
                                local neon = lightFixture:FindFirstChild("Neon")
                                if neon and neon:IsA("BasePart") then
                                    table.insert(allTweens, createFadeTween(neon))
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end
coroutine.wrap(function()
    modifyObjectsWithTween()
end)()
local entity = spawner.Create({Entity = {Name = "Depth",Asset = "93356386746722",HeightOffset = 1},Lights = {Flicker = {Enabled = false,Duration = 10},Shatter = false,Repair = false},Earthquake = {Enabled = false},CameraShake = {Enabled = true,
Range = 100,Values = {10, 30, 0.1, 1}},Movement = {Speed = 180,Delay = 2,Reversed = false},Rebounding = {Enabled = true,Type = "ambush",Min = 4,Max = 4,Delay = math.random(10, 30) / 10},
Damage = {Enabled = true,Range = 99,Amount = 125},Crucifixion = {Enabled = true,Range = 100,Resist = false,Break = true},Death = {
Type = "Guiding",Hints = {"你死于Depth", "当灯光变蓝时他会出现", "他会上锁当前房间的门", "所以务必尽快离开!"},Cause = "Depth"}})
entity:SetCallback("OnRebounding", function(startOfRebound)
local entityModel = entity.Model
	local main = entityModel:WaitForChild("Main")
	local attachment = main:WaitForChild("Attachment")
	local AttachmentSwitch = main:WaitForChild("AttachmentSwitch")
	local sounds = {
		footsteps = main:WaitForChild("Footsteps"),
		playSound = main:WaitForChild("PlaySound"),
		switch = main:WaitForChild("Switch"),
		switchBack = main:WaitForChild("SwitchBack")
	}
	for _, c in attachment:GetChildren() do
		c.Enabled = (not startOfRebound)
	end
	for _, c in AttachmentSwitch:GetChildren() do
		c.Enabled = startOfRebound
	end
	if startOfRebound == true then
		sounds.footsteps.PlaybackSpeed = 0.35
		sounds.playSound.PlaybackSpeed = 0.25
		sounds.switch:Play()
	else
		sounds.footsteps.PlaybackSpeed = 0.25
		sounds.playSound.PlaybackSpeed = 0.16
		sounds.switchBack:Play()
	end
end)
entity:Run()
end

function entityBehaviors.coomon()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Player = Players.LocalPlayer

local OldEntity = workspace:FindFirstChild("Common Sence")

if OldEntity then
	pcall(function()
		OldEntity:Destroy()
	end)
end

local function setDeathCause(cause)
	local gameStats = ReplicatedStorage:FindFirstChild("GameStats")

	if not gameStats then
		return
	end

	local playerStats = gameStats:FindFirstChild("Player_" .. Player.Name)

	if not playerStats then
		return
	end

	local total = playerStats:FindFirstChild("Total")

	if not total then
		return
	end

	local deathCause = total:FindFirstChild("DeathCause")

	if deathCause then
		deathCause.Value = cause
	end
end

local success, models = pcall(function()
	return game:GetObjects(
		"rbxassetid://112572076699068"
	)
end)

if not success
	or not models
	or not models[1]
then
	return
end

local figureModel = models[1]

figureModel.Name = "Common Sence"
figureModel.Parent = workspace

local EntityRunning = true
local IsAttacking = false

local function destroyEntity()
	if not EntityRunning then
		return
	end

	EntityRunning = false

	if figureModel then
		pcall(function()
			figureModel:Destroy()
		end)
	end
end

local CurrentRooms =
	workspace:FindFirstChild("CurrentRooms")

if not CurrentRooms then
	destroyEntity()
	return
end

local room50 =
	CurrentRooms:FindFirstChild("50")

if not room50 then
	destroyEntity()
	return
end

local startModel =
	room50:FindFirstChild(
		"Door",
		true
	)

if not startModel then
	destroyEntity()
	return
end

local startPart =
	startModel:FindFirstChild("Hidden")

if not startPart
	or not startPart:IsA("BasePart")
then
	destroyEntity()
	return
end

local FigureSetup =
	room50:FindFirstChild("FigureSetup")

if not FigureSetup then
	destroyEntity()
	return
end

local FigureNodesFolder =
	FigureSetup:FindFirstChild("FigureNodes")

if not FigureNodesFolder then
	destroyEntity()
	return
end

local allWaypoints = {}

for _, waypoint in ipairs(
	FigureNodesFolder:GetChildren()
) do
	if waypoint:IsA("BasePart") then
		table.insert(
			allWaypoints,
			waypoint
		)
	end
end

if #allWaypoints == 0 then
	destroyEntity()
	return
end

if not figureModel.PrimaryPart then
	for _, object in ipairs(
		figureModel:GetDescendants()
	) do
		if object:IsA("BasePart") then
			figureModel.PrimaryPart = object
			break
		end
	end
end

if not figureModel.PrimaryPart then
	destroyEntity()
	return
end

local HEIGHT_OFFSET = 3

local startPosition =
	Vector3.new(
		startPart.Position.X,
		startPart.Position.Y + HEIGHT_OFFSET,
		startPart.Position.Z
	)

figureModel:PivotTo(
	CFrame.new(startPosition)
)

local LatestRoom =
	ReplicatedStorage
		:WaitForChild("GameData")
		:WaitForChild("LatestRoom")

local StartingRoomValue =
	LatestRoom.Value

task.spawn(function()
	while EntityRunning do
		LatestRoom.Changed:Wait()

		if not EntityRunning then
			break
		end

		if LatestRoom.Value ~= StartingRoomValue then
			destroyEntity()
			break
		end
	end
end)

local function entityAlive()
	return
		EntityRunning
		and figureModel
		and figureModel.Parent
		and figureModel.PrimaryPart
end

local function moveToPosition(
	targetPosition,
	speed
)
	if not entityAlive() then
		return false
	end

	local currentPivot =
		figureModel:GetPivot()

	local startPos =
		currentPivot.Position

	local endPos =
		Vector3.new(
			targetPosition.X,
			targetPosition.Y + HEIGHT_OFFSET,
			targetPosition.Z
		)

	local distance =
		(endPos - startPos).Magnitude

	if distance <= 0.01 then
		figureModel:PivotTo(
			CFrame.new(endPos)
		)

		return true
	end

	local duration =
		distance / speed

	local elapsed = 0
	local updateAccumulator = 0

	while elapsed < duration do
		if not entityAlive() then
			return false
		end

		local deltaTime =
			RunService.Heartbeat:Wait()

		elapsed += deltaTime
		updateAccumulator += deltaTime

		if updateAccumulator >= 1 / 30
			or elapsed >= duration
		then
			updateAccumulator = 0

			local progress =
				math.clamp(
					elapsed / duration,
					0,
					1
				)

			local currentPos =
				startPos:Lerp(
					endPos,
					progress
				)

			figureModel:PivotTo(
				CFrame.new(currentPos)
			)
		end
	end

	if entityAlive() then
		figureModel:PivotTo(
			CFrame.new(endPos)
		)

		return true
	end

	return false
end

local function getNearestWaypoint(
	currentPos,
	remainingWaypoints
)
	local nearest = nil
	local nearestDistance = math.huge

	for _, waypoint in ipairs(
		remainingWaypoints
	) do
		if waypoint
			and waypoint.Parent
		then
			local waypointPosition =
				Vector3.new(
					waypoint.Position.X,
					waypoint.Position.Y + HEIGHT_OFFSET,
					waypoint.Position.Z
				)

			local distance =
				(
					waypointPosition
					- currentPos
				).Magnitude

			if distance < nearestDistance then
				nearestDistance = distance
				nearest = waypoint
			end
		end
	end

	return nearest
end

local function setupAttackDetection()
	local ATTACK_RANGE = 10
	local ATTACK_COOLDOWN = 0.5
	local DAMAGE = 70

	task.spawn(function()
		while entityAlive() do
			task.wait(
				ATTACK_COOLDOWN
			)

			if not entityAlive() then
				break
			end

			local Character =
				Player.Character

			if not Character then
				continue
			end

			local Humanoid =
				Character
					:FindFirstChildOfClass(
						"Humanoid"
					)

			local RootPart =
				Character
					:FindFirstChild(
						"HumanoidRootPart"
					)

			if not Humanoid
				or not RootPart
				or Humanoid.Health <= 0
			then
				continue
			end

			if IsAttacking then
				continue
			end

			local EntityRoot =
				figureModel.PrimaryPart

			if not EntityRoot then
				break
			end

			local entityPosition =
				EntityRoot.Position

			local playerPosition =
				RootPart.Position

			local offset =
				playerPosition
				- entityPosition

			local distance =
				offset.Magnitude

			if distance > ATTACK_RANGE then
				continue
			end

			if distance <= 0.05 then
				IsAttacking = true

				local WillDie =
					Humanoid.Health <= DAMAGE

				if WillDie then
					setDeathCause(
						"Common Sence"
					)
				end

				Humanoid:TakeDamage(DAMAGE)

				task.wait(1)

				IsAttacking = false

				continue
			end

			local raycastParams =
				RaycastParams.new()

			raycastParams.FilterType =
				Enum.RaycastFilterType.Exclude

			raycastParams.FilterDescendantsInstances =
				{
					figureModel
				}

			raycastParams.IgnoreWater = true

			local result =
				workspace:Raycast(
					entityPosition,
					offset,
					raycastParams
				)

			if result
				and result.Instance
				and result.Instance:IsDescendantOf(
					Character
				)
			then
				IsAttacking = true

				local WillDie =
					Humanoid.Health <= DAMAGE

				if WillDie then
					setDeathCause(
						"Common Sence"
					)
				end

				Humanoid:TakeDamage(
					DAMAGE
				)

				task.wait(1)

				IsAttacking = false
			end
		end
	end)
end

local function moveThroughWaypoints()
	if not entityAlive() then
		return
	end

	local remainingWaypoints = {}

	for _, waypoint in ipairs(
		allWaypoints
	) do
		table.insert(
			remainingWaypoints,
			waypoint
		)
	end

	local visitedWaypoints = {}

	local currentPos =
		figureModel.PrimaryPart.Position

	while #remainingWaypoints > 0
		and entityAlive()
	do
		local nearest =
			getNearestWaypoint(
				currentPos,
				remainingWaypoints
			)

		if not nearest then
			break
		end

		local moved =
			moveToPosition(
				nearest.Position,
				14
			)

		if not moved
			or not entityAlive()
		then
			break
		end

		currentPos =
			figureModel.PrimaryPart.Position

		table.insert(
			visitedWaypoints,
			nearest
		)

		for index, waypoint in ipairs(
			remainingWaypoints
		) do
			if waypoint == nearest then
				table.remove(
					remainingWaypoints,
					index
				)

				break
			end
		end
	end

	for index =
		#visitedWaypoints - 1,
		1,
		-1
	do
		if not entityAlive() then
			break
		end

		local waypoint =
			visitedWaypoints[index]

		local moved =
			moveToPosition(
				waypoint.Position,
				14
			)

		if not moved then
			break
		end
	end

	for index =
		2,
		#visitedWaypoints
	do
		if not entityAlive() then
			break
		end

		local waypoint =
			visitedWaypoints[index]

		local moved =
			moveToPosition(
				waypoint.Position,
				14
			)

		if not moved then
			break
		end
	end
end

setupAttackDetection()
moveThroughWaypoints()
end

function entityBehaviors.MOVERS()
local MainUI = game:GetObjects("rbxassetid://95819908379371")[1]
MainUI.Parent = game.Players.LocalPlayer.PlayerGui
local plr = game.Players.LocalPlayer
local arg1 = game.Workspace.CurrentCamera
local Jumpscare_Mover = MainUI.Jumpscare.Jumpscare_A90
Jumpscare_Mover.BackgroundTransparency = 1
Jumpscare_Mover.Face.Visible = true
Jumpscare_Mover.FaceAngry.Visible = false
Jumpscare_Mover.Static.Visible = true
Jumpscare_Mover.Static2.Visible = true
Jumpscare_Mover.Static.ImageTransparency = 1
Jumpscare_Mover.Static2.ImageTransparency = 1
Jumpscare_Mover.Face.Image = "rbxassetid://119177305867863"
Jumpscare_Mover.FaceAngry.Image = "rbxassetid://77341058717266"

Jumpscare_Mover.Face.ImageColor3 = Color3.new(0, 0, 0)
Jumpscare_Mover.Face.Position = UDim2.new(0.5, 0, 0.5, 0)
Jumpscare_Mover.Visible = true

Jumpscare_Mover.BackgroundColor3 = Color3.new(0, 0, 0)
Jumpscare_Mover.Static.ImageColor3 = Color3.new(0, 0, 0)
Jumpscare_Mover.Static2.ImageColor3 = Color3.new(0, 0, 0)

local spawnSound = Instance.new("Sound")
spawnSound.SoundId = "rbxassetid://138085276131551"
spawnSound.Volume = 8
spawnSound.Parent = Jumpscare_Mover
spawnSound:Play()

local jumpscareSound = Instance.new("Sound")
jumpscareSound.SoundId = "rbxassetid://139300381946118"
jumpscareSound.Volume = 8
jumpscareSound.Parent = Jumpscare_Mover

local fadeTime = 5
local fadeSteps = 50
local fadeInterval = fadeTime / fadeSteps

for i = 0, 1, 1/fadeSteps do
    Jumpscare_Mover.Face.ImageTransparency = 1 - i
    Jumpscare_Mover.Static.ImageTransparency = 1 - i
    Jumpscare_Mover.Static2.ImageTransparency = 1 - i
    Jumpscare_Mover.BackgroundTransparency = 1 - i
    task.wait(fadeInterval)
end

Jumpscare_Mover.Face.ImageTransparency = 0
Jumpscare_Mover.Static.ImageTransparency = 0.8
Jumpscare_Mover.Static2.ImageTransparency = 0.8
Jumpscare_Mover.BackgroundTransparency = 0
Jumpscare_Mover.Face.ImageColor3 = Color3.new(1, 1, 1)

local isMoving = false
local wasMoving = false
local LookVector = arg1.CFrame.LookVector
local isActive = true
local stopCheckTime = 0
local lastMoveTime = 0
local damageApplied = false

local function setDeathCause(deathCause)
    local replicatedStorage = game:GetService("ReplicatedStorage")
    local gameStats = replicatedStorage:FindFirstChild("GameStats")
    local playerStats = gameStats and gameStats:FindFirstChild("Player_" .. plr.Name)
    local total = playerStats and playerStats:FindFirstChild("Total")
    local value = total and total:FindFirstChild("DeathCause")
    if value then
        value.Value = deathCause
    end
end

local function applyDamage()
    if damageApplied then return end
    damageApplied = true

    local character = plr.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end

    local damage = 99
    if humanoid.Health <= damage then
        setDeathCause("Mover")
    end

    humanoid:TakeDamage(damage)
end

task.delay(0.2, function()
    while isActive do
        task.wait(0.03333333333333333)

        if not isActive or not Jumpscare_Mover.Parent then
            break
        end

        local character = plr.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then
            isActive = false
            break
        end

        Jumpscare_Mover.Static.Position = UDim2.new(math.random(0, 100) / 100, 0, math.random(0, 100) / 100, 0)
        Jumpscare_Mover.Static.Rotation = math.random(0, 1) * 180
        Jumpscare_Mover.Static2.Position = UDim2.new(math.random(0, 100) / 100, 0, math.random(0, 100) / 100, 0)
        Jumpscare_Mover.Static2.Rotation = math.random(0, 1) * 180
        Jumpscare_Mover.Face.Position = UDim2.new(0.5, 0, 0.49, math.random(-1, 1))
        Jumpscare_Mover.FaceAngry.Position = UDim2.new(0.5 + math.random(-100, 100) / 50000, 0, 0.49 + math.random(-100, 100) / 30000, math.random(-1, 1))
        local randint = math.random(0, 1)
        Jumpscare_Mover.FaceAngry.ImageColor3 = Color3.new(1, randint, randint)

        local currentMoving = false
        if 0.4 < (LookVector - arg1.CFrame.LookVector).Magnitude then
            currentMoving = true
        end
        if 0.4 < humanoid.MoveDirection.Magnitude then
            currentMoving = true
        end

        if currentMoving then
            isMoving = true
            wasMoving = true
            lastMoveTime = tick()
        else
            if wasMoving then
                isActive = false
                Jumpscare_Mover.Face.Image = "rbxassetid://77341058717266"
                jumpscareSound:Play()

                task.wait(0.03333333333333333)
                Jumpscare_Mover.Face.ImageColor3 = Color3.new(1, 0, 0)
                Jumpscare_Mover.Static.ImageTransparency = 0
                Jumpscare_Mover.Static2.ImageTransparency = 0.5

                task.wait(0.06666666666666667)
                Jumpscare_Mover.FaceAngry.ImageColor3 = Color3.new(1, 0, 0)
                Jumpscare_Mover.FaceAngry.Visible = true

                task.wait(0.06666666666666667)
                Jumpscare_Mover.FaceAngry.ImageColor3 = Color3.new(1, 1, 1)
                Jumpscare_Mover.Face.Visible = false
                Jumpscare_Mover.FaceAngry.Size = UDim2.new(0.8, 0, 0.8, 0)

                task.wait(0.75)
                applyDamage()

                task.wait(0.1)
                Jumpscare_Mover.FaceAngry.Visible = false
                Jumpscare_Mover.BackgroundColor3 = Color3.new(1, 1, 1)
                Jumpscare_Mover.Static.ImageTransparency = 1
                Jumpscare_Mover.Static2.ImageTransparency = 1

                task.wait(0.06666666666666667)
                Jumpscare_Mover.BackgroundColor3 = Color3.new(1, 0, 0)

                task.wait(0.06666666666666667)
                Jumpscare_Mover.BackgroundColor3 = Color3.new(0, 0, 0)

                task.wait(0.06666666666666667)
                break
            end
        end

        LookVector = arg1.CFrame.LookVector
    end
end)

task.wait(5)

if isActive then
    if not wasMoving then
        Jumpscare_Mover.Face.Image = "rbxassetid://77341058717266"
        jumpscareSound:Play()

        task.wait(0.03333333333333333)
        Jumpscare_Mover.Face.ImageColor3 = Color3.new(1, 0, 0)
        Jumpscare_Mover.Static.ImageTransparency = 0
        Jumpscare_Mover.Static2.ImageTransparency = 0.5

        task.wait(0.06666666666666667)
        Jumpscare_Mover.FaceAngry.ImageColor3 = Color3.new(1, 0, 0)
        Jumpscare_Mover.FaceAngry.Visible = true

        task.wait(0.06666666666666667)
        Jumpscare_Mover.FaceAngry.ImageColor3 = Color3.new(1, 1, 1)
        Jumpscare_Mover.Face.Visible = false
        Jumpscare_Mover.FaceAngry.Size = UDim2.new(0.8, 0, 0.8, 0)

        task.wait(0.75)
        applyDamage()

        task.wait(0.1)
        Jumpscare_Mover.FaceAngry.Visible = false
        Jumpscare_Mover.BackgroundColor3 = Color3.new(1, 1, 1)
        Jumpscare_Mover.Static.ImageTransparency = 1
        Jumpscare_Mover.Static2.ImageTransparency = 1

        task.wait(0.06666666666666667)
        Jumpscare_Mover.BackgroundColor3 = Color3.new(1, 0, 0)

        task.wait(0.06666666666666667)
        Jumpscare_Mover.BackgroundColor3 = Color3.new(0, 0, 0)

        task.wait(0.06666666666666667)
    else
        spawnSound:Stop()
        Jumpscare_Mover.BackgroundTransparency = 1
        Jumpscare_Mover.Face.ImageTransparency = 1
        Jumpscare_Mover.Static.ImageTransparency = 1
        Jumpscare_Mover.Static2.ImageTransparency = 1
    end
end

isActive = false
Jumpscare_Mover.Visible = false
task.wait(2)
MainUI:Destroy()

end
function entityBehaviors.SMILEWH()
function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local function LoadCustomInstance(source)
    local model
    
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    
    return model
end

local function Damage(Amount)
    local Players = game:GetService("Players")

    local Player = Players.LocalPlayer
    local Character = Player.Character or Player.CharacterAdded:Wait()
    local Humanoid = Character:WaitForChild("Humanoid")
    
    local DamageAmount = (Amount / 100) * Humanoid.MaxHealth
    local NewHealth = Humanoid.Health - DamageAmount
    
    if NewHealth <= 0 then
        Player:SetAttribute("Alive", false)
        replicatesignal(Player.Kill)
    else
        Humanoid.Health = NewHealth
    end
end

local s = LoadCustomInstance(139610986522701)
if not s then
    return
end

local targetCFrame
local isModel = s:IsA("Model")
local entityPart

if isModel then
    local room = GetRoom()
    if not room then
        return
    end
    
    local roomEntrance = room:WaitForChild("RoomEntrance")
    targetCFrame = roomEntrance.CFrame * CFrame.new(0, 0, -25)
    local roomBaseY = roomEntrance.Position.Y
    
    if s.PrimaryPart then
        s:SetPrimaryPartCFrame(targetCFrame + Vector3.new(0, 15, 0))
    else
        local primary = s:FindFirstChildWhichIsA("BasePart")
        if primary then
            s.PrimaryPart = primary
            s:SetPrimaryPartCFrame(targetCFrame + Vector3.new(0, 15, 0))
        end
    end
    entityPart = s.PrimaryPart
else
    entityPart = s:FindFirstChildWhichIsA("BasePart")
    if entityPart then
        local room = GetRoom()
        if not room then
            return
        end
        
        local roomEntrance = room:WaitForChild("RoomEntrance")
        targetCFrame = roomEntrance.CFrame * CFrame.new(0, 0, -25)
        local roomBaseY = roomEntrance.Position.Y
        
        entityPart.CFrame = targetCFrame + Vector3.new(0, 15, 0)
        if entityPart:FindFirstChild("Part") then
            entityPart.Part.CFrame = entityPart.CFrame
        end
    end
end

if not targetCFrame or not entityPart then
    return
end

local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://139637448871564"
sound.Volume = 1
sound.Parent = workspace
sound:Play()

local countdownEnded = false
local roomChanged = false
local startY = targetCFrame.Y + 15
local targetY = targetCFrame.Y + 3
local dropDuration = 3
local dropStartTime = tick()

spawn(function()
    while not roomChanged do
        local elapsedTime = tick() - dropStartTime
        local progress = math.min(elapsedTime / dropDuration, 1)
        local currentY = startY + (targetY - startY) * (progress * progress * (3 - 2 * progress))
        
        if isModel and s.PrimaryPart then
            local pos = targetCFrame.Position
            s:SetPrimaryPartCFrame(CFrame.new(pos.X, currentY, pos.Z))
        elseif entityPart then
            local pos = targetCFrame.Position
            entityPart.CFrame = CFrame.new(pos.X, currentY, pos.Z)
        end
        
        if progress >= 1 then
            break
        end
        
        game:GetService("RunService").Heartbeat:Wait()
    end
end)

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CountdownGui"
screenGui.Parent = playerGui
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true

local textLabel = Instance.new("TextLabel")
textLabel.Size = UDim2.new(1, 0, 0.1, 0)
textLabel.Position = UDim2.new(0, 0, 0.1, 0)
textLabel.BackgroundTransparency = 1
textLabel.TextColor3 = Color3.new(1, 0.2, 0.2)
textLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
textLabel.TextStrokeTransparency = 0
textLabel.TextScaled = true
textLabel.Text = "20"
textLabel.Parent = screenGui

local fontSuccess, customFont = pcall(function()
    return Font.fromId(12187372382)
end)

if fontSuccess and customFont then
    textLabel.FontFace = customFont
else
    textLabel.Font = Enum.Font.GothamBlack
end

local countdownTask
countdownTask = spawn(function()
    for i = 20, 1, -1 do
        if roomChanged then
            break
        end
        textLabel.Text = tostring(i)
        local progress = (20 - i) / 20
        textLabel.TextColor3 = Color3.new(1, 1 - progress * 0.8, 1 - progress * 0.8)
        wait(1)
    end
    if not roomChanged then
        countdownEnded = true
        textLabel.Text = "0"
        textLabel.TextColor3 = Color3.new(1, 0, 0)
        wait(0.5)
    end
    if screenGui and screenGui.Parent then
        screenGui:Destroy()
    end
end)

local roomChangeCount = 0
local connection
connection = game.ReplicatedStorage.GameData.LatestRoom.Changed:Connect(function()
    roomChangeCount = roomChangeCount + 1
    if roomChangeCount == 3 then
        roomChanged = true
        if connection then 
            connection:Disconnect() 
        end
        if s and s.Parent then
            s:Destroy()
        end
        if sound then
            sound:Stop()
            sound:Destroy()
        end
        if countdownTask then
            coroutine.close(countdownTask)
        end
        if screenGui and screenGui.Parent then
            screenGui:Destroy()
        end
    end
end)

spawn(function()
    wait(20.5)
    if not roomChanged and countdownEnded then
        replicatesignal(player.Kill)
    end
end)
end

function entityBehaviors.SMILEWH2()
function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local function LoadCustomInstance(source)
    local model
    
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    
    return model
end

local function Damage(Amount)
    local Players = game:GetService("Players")

    local Player = Players.LocalPlayer
    local Character = Player.Character or Player.CharacterAdded:Wait()
    local Humanoid = Character:WaitForChild("Humanoid")
    
    local DamageAmount = (Amount / 100) * Humanoid.MaxHealth
    local NewHealth = Humanoid.Health - DamageAmount
    
    if NewHealth <= 0 then
        Player:SetAttribute("Alive", false)
        replicatesignal(Player.Kill)
    else
        Humanoid.Health = NewHealth
    end
end

local s = LoadCustomInstance(139610986522701)
if not s then
    return
end

local targetCFrame
local isModel = s:IsA("Model")
local entityPart

if isModel then
    local room = GetRoom()
    if not room then
        return
    end
    
    local roomEntrance = room:WaitForChild("RoomEntrance")
    targetCFrame = roomEntrance.CFrame * CFrame.new(0, 0, -25)
    local roomBaseY = roomEntrance.Position.Y
    
    if s.PrimaryPart then
        s:SetPrimaryPartCFrame(targetCFrame + Vector3.new(0, 15, 0))
    else
        local primary = s:FindFirstChildWhichIsA("BasePart")
        if primary then
            s.PrimaryPart = primary
            s:SetPrimaryPartCFrame(targetCFrame + Vector3.new(0, 15, 0))
        end
    end
    entityPart = s.PrimaryPart
else
    entityPart = s:FindFirstChildWhichIsA("BasePart")
    if entityPart then
        local room = GetRoom()
        if not room then
            return
        end
        
        local roomEntrance = room:WaitForChild("RoomEntrance")
        targetCFrame = roomEntrance.CFrame * CFrame.new(0, 0, -25)
        local roomBaseY = roomEntrance.Position.Y
        
        entityPart.CFrame = targetCFrame + Vector3.new(0, 15, 0)
        if entityPart:FindFirstChild("Part") then
            entityPart.Part.CFrame = entityPart.CFrame
        end
    end
end

if not targetCFrame or not entityPart then
    return
end

local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://139637448871564"
sound.Volume = 1
sound.Parent = workspace
sound:Play()

local countdownEnded = false
local roomChanged = false
local startY = targetCFrame.Y + 15
local targetY = targetCFrame.Y + 3
local dropDuration = 3
local dropStartTime = tick()

spawn(function()
    while not roomChanged do
        local elapsedTime = tick() - dropStartTime
        local progress = math.min(elapsedTime / dropDuration, 1)
        local currentY = startY + (targetY - startY) * (progress * progress * (3 - 2 * progress))
        
        if isModel and s.PrimaryPart then
            local pos = targetCFrame.Position
            s:SetPrimaryPartCFrame(CFrame.new(pos.X, currentY, pos.Z))
        elseif entityPart then
            local pos = targetCFrame.Position
            entityPart.CFrame = CFrame.new(pos.X, currentY, pos.Z)
        end
        
        if progress >= 1 then
            break
        end
        
        game:GetService("RunService").Heartbeat:Wait()
    end
end)

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CountdownGui"
screenGui.Parent = playerGui
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true

local textLabel = Instance.new("TextLabel")
textLabel.Size = UDim2.new(1, 0, 0.1, 0)
textLabel.Position = UDim2.new(0, 0, 0.1, 0)
textLabel.BackgroundTransparency = 1
textLabel.TextColor3 = Color3.new(1, 0.2, 0.2)
textLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
textLabel.TextStrokeTransparency = 0
textLabel.TextScaled = true
textLabel.Text = "20"
textLabel.Parent = screenGui

local fontSuccess, customFont = pcall(function()
    return Font.fromId(12187372382)
end)

if fontSuccess and customFont then
    textLabel.FontFace = customFont
else
    textLabel.Font = Enum.Font.GothamBlack
end

local countdownTask
countdownTask = spawn(function()
    for i = 20, 1, -1 do
        if roomChanged then
            break
        end
        textLabel.Text = tostring(i)
        local progress = (20 - i) / 20
        textLabel.TextColor3 = Color3.new(1, 1 - progress * 0.8, 1 - progress * 0.8)
        wait(1)
    end
    if not roomChanged then
        countdownEnded = true
        textLabel.Text = "0"
        textLabel.TextColor3 = Color3.new(1, 0, 0)
        wait(0.5)
    end
    if screenGui and screenGui.Parent then
        screenGui:Destroy()
    end
end)

local roomChangeCount = 0
local connection
connection = game.ReplicatedStorage.GameData.LatestRoom.Changed:Connect(function()
    roomChangeCount = roomChangeCount + 1
    if roomChangeCount == 1 then
        roomChanged = true
        if connection then 
            connection:Disconnect() 
        end
        if s and s.Parent then
            s:Destroy()
        end
        if sound then
            sound:Stop()
            sound:Destroy()
        end
        if countdownTask then
            coroutine.close(countdownTask)
        end
        if screenGui and screenGui.Parent then
            screenGui:Destroy()
        end
    end
end)
end

spawn(function()
    wait(20.5)
    if not roomChanged and countdownEnded then
        replicatesignal(player.Kill)
    end
end)

function entityBehaviors.munci1()
local entity = spawner.Create({Entity = {Name = "Angry Munci",Asset = "74683697319835",HeightOffset = 1},Lights = {Flicker = {Enabled = false,Duration = 10},Shatter = false,Repair = false},Earthquake = {Enabled = false},CameraShake = {Enabled = true,
Range = 100,Values = {10, 30, 0.1, 1}},Movement = {Speed = 1000,Delay = 5,Reversed = false},Rebounding = {Enabled = false,Type = "ambush",Min = 4,Max = 4,Delay = math.random(10, 30) / 10},
Damage = {Enabled = true,Range = 99,Amount = 125},Crucifixion = {Enabled = true,Range = 100,Resist = false,Break = true},Death = {
Type = "Guiding",Hints = {"你死于angry munci", "在细小的环境内听到他说话的声音...", "他的速度非常快", "注意仔细辨别!"},Cause = "Angry Munci"}})
entity:SetCallback("OnRebounding", function(startOfRebound)
local entityModel = entity.Model
	local main = entityModel:WaitForChild("Main")
	local attachment = main:WaitForChild("Attachment")
	local AttachmentSwitch = main:WaitForChild("AttachmentSwitch")
	local sounds = {
		footsteps = main:WaitForChild("Footsteps"),
		playSound = main:WaitForChild("PlaySound"),
		switch = main:WaitForChild("Switch"),
		switchBack = main:WaitForChild("SwitchBack")
	}
	for _, c in attachment:GetChildren() do
		c.Enabled = (not startOfRebound)
	end
	for _, c in AttachmentSwitch:GetChildren() do
		c.Enabled = startOfRebound
	end
	if startOfRebound == true then
		sounds.footsteps.PlaybackSpeed = 0.35
		sounds.playSound.PlaybackSpeed = 0.25
		sounds.switch:Play()
	else
		sounds.footsteps.PlaybackSpeed = 0.25
		sounds.playSound.PlaybackSpeed = 0.16
		sounds.switchBack:Play()
	end
end)
entity:Run()
end

function entityBehaviors.FLU()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function Damage(Amount)
    local Player = Players.LocalPlayer
    local Character = Player.Character
    if not Character then
        return
    end
    
    local Humanoid = Character:FindFirstChild("Humanoid")
    if not Humanoid then
        return
    end
    
    local NewHealth = Humanoid.Health - Amount
    
    if NewHealth <= 0 then
        Player:SetAttribute("Alive", false)
        if game.ReplicatedStorage:FindFirstChild("Kill") then
            game.ReplicatedStorage.Kill:FireServer(Player)
        end
    else
        Humanoid.Health = NewHealth
    end
end

local function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local function LoadCustomInstance(source)
    local model
    
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    
    return model
end

local currentRoom = GetRoom()
if not currentRoom then
    return
end

local s = LoadCustomInstance(138743339338089)
if not s then
    return
end

local modelPosition
if s:IsA("Model") then
    if s.PrimaryPart then
        s:SetPrimaryPartCFrame(currentRoom:WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 0, -40))
        modelPosition = s.PrimaryPart.Position
    else
        local primary = s:FindFirstChildWhichIsA("BasePart")
        if primary then
            s.PrimaryPart = primary
            s:SetPrimaryPartCFrame(currentRoom:WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 0, -40))
            modelPosition = primary.Position
        end
    end
else
    s.CFrame = currentRoom:WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 0, -40)
    modelPosition = s.Position
end

local lastCheckTime = 0
local damageLoop = RunService.Heartbeat:Connect(function(deltaTime)
    if not s or not s.Parent then
        damageLoop:Disconnect()
        return
    end
    
    lastCheckTime = lastCheckTime + deltaTime
    if lastCheckTime < 1 then
        return
    end
    lastCheckTime = 0
    
    local player = Players.LocalPlayer
    local character = player.Character
    if not character then
        return
    end
    
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    if not humanoidRootPart then
        return
    end
    
    local distance = (humanoidRootPart.Position - modelPosition).Magnitude
    if distance > 18 then
        return
    end
    
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    raycastParams.FilterDescendantsInstances = {s}
    raycastParams.IgnoreWater = true
    
    local raycastResult = workspace:Raycast(
        modelPosition,
        (humanoidRootPart.Position - modelPosition).Unit * 18,
        raycastParams
    )
    
    if raycastResult then
        local hitPart = raycastResult.Instance
        if hitPart and hitPart:IsDescendantOf(character) then
            local Humanoid = character:FindFirstChild("Humanoid")
            if not Humanoid or Humanoid.Health <= 0 then
                return
            end
            
            local NewHealth = Humanoid.Health - 15
            Humanoid.Health = NewHealth
            
            if NewHealth <= 0 then
                player:SetAttribute("Alive", false)
                if game.ReplicatedStorage:FindFirstChild("Kill") then
                    game.ReplicatedStorage.Kill:FireServer(player)
                end
            end
        end
    end
end)

game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()
damageLoop:Disconnect()
s:Destroy()
end

function entityBehaviors.CLCR()
local modelID = 79114665134948
local targetName = "Repentance_Skinned"
local loadedModel = nil
local targetModel = nil
local anchorPart = nil
local connections = {}
local isFollowing = false
local fadeStartTime = nil
local isFading = false
local isProcessing = false
local processedModels = {}

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local cachedModel
local function preloadModel()
    if cachedModel and cachedModel.Parent then
        cachedModel:Destroy()
        cachedModel = nil
    end
    
    local success, result = pcall(function()
        return game:GetObjects("rbxassetid://" .. tostring(modelID))
    end)
    
    if not success or not result or not result[1] then
        return nil
    end
    
    cachedModel = result[1]
    cachedModel.Name = "Preloaded_VFX_Model"
    cachedModel.Parent = ReplicatedStorage
    
    for _, part in ipairs(cachedModel:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Anchored = true
            part.CanCollide = false
            part.CanTouch = false
            part.CanQuery = false
            part.Massless = true
        end
    end
    
    return cachedModel
end

local function getModelFromCache()
    if not cachedModel or not cachedModel.Parent then
        return nil
    end
    
    local modelClone = cachedModel:Clone()
    modelClone.Parent = workspace
    modelClone.Name = "Follow_Model"
    
    return modelClone
end

local function createAnchorAtEntity()
    if not targetModel or not targetModel.Parent then 
        return nil 
    end
    
    local entity = targetModel:FindFirstChild("Entity")
    if not entity then
        return nil
    end
    
    local anchor = Instance.new("Part")
    anchor.Name = "Entity_Anchor"
    anchor.Size = Vector3.new(0.001, 0.001, 0.001)
    anchor.Transparency = 1
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanTouch = false
    anchor.CanQuery = false
    anchor.Massless = true
    anchor.CFrame = entity.CFrame + Vector3.new(0, 1.4, 0)
    anchor.Parent = workspace
    
    return anchor
end

local function deleteTargetParts()
    if not targetModel or not targetModel.Parent then return end
    
    local crucifix = targetModel:FindFirstChild("Crucifix")
    if crucifix then
        crucifix:Destroy()
    end
end

local function playAudioOnce()
    if not cachedModel or not cachedModel.Parent then
        return
    end
    
    local sciFiSound
    local crucifixSound
    
    for _, descendant in ipairs(cachedModel:GetDescendants()) do
        if descendant:IsA("Sound") then
            if descendant.Name == "Hello Neighbor Scifi Sound Effect" then
                sciFiSound = descendant
            elseif descendant.Name == "doors crucifix" then
                crucifixSound = descendant
            end
        end
    end
    
    if sciFiSound then
        local sound1 = sciFiSound:Clone()
        sound1.Parent = workspace
        sound1:Play()
        
        sound1.Ended:Connect(function()
            if sound1 and sound1.Parent then
                sound1:Destroy()
            end
        end)
    end
    
    if crucifixSound then
        local sound2 = crucifixSound:Clone()
        sound2.Parent = workspace
        sound2:Play()
        
        sound2.Ended:Connect(function()
            if sound2 and sound2.Parent then
                sound2:Destroy()
            end
        end)
    end
end

local function loadModel()
    if loadedModel and loadedModel.Parent then
        loadedModel:Destroy()
        loadedModel = nil
    end
    
    local model = getModelFromCache()
    
    if model then
        playAudioOnce()
    end
    
    return model
end

local function fadeOutModel()
    if not loadedModel or not loadedModel.Parent then return end
    
    isFading = true
    local fadeDuration = 2
    local startTime = tick()
    
    while loadedModel and loadedModel.Parent and tick() - startTime < fadeDuration do
        local progress = (tick() - startTime) / fadeDuration
        
        for _, part in ipairs(loadedModel:GetDescendants()) do
            if part:IsA("BasePart") then
                part.Transparency = progress
            elseif part:IsA("ParticleEmitter") then
                part.Rate = part.Rate * (1 - progress)
            elseif part:IsA("Beam") then
                part.Transparency = NumberSequence.new(progress)
            end
        end
        
        RunService.Heartbeat:Wait()
    end
    
    if loadedModel and loadedModel.Parent then
        loadedModel:Destroy()
        loadedModel = nil
    end
    
    isFading = false
    isProcessing = false
    
    if anchorPart and anchorPart.Parent then
        anchorPart:Destroy()
        anchorPart = nil
    end
    
    for _, conn in pairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    connections = {}
    
    delay(0.5, function()
        if cachedModel and cachedModel.Parent then
            cachedModel:Destroy()
            cachedModel = nil
        end
    end)
end

local function followTarget()
    if not anchorPart or not anchorPart.Parent or not loadedModel or not loadedModel.Parent then
        isFollowing = false
        return
    end
    
    isFollowing = true
    loadedModel:PivotTo(anchorPart.CFrame)
    fadeStartTime = tick()
    
    while isFollowing and anchorPart and anchorPart.Parent and loadedModel and loadedModel.Parent do
        RunService.Heartbeat:Wait()
        
        loadedModel:PivotTo(anchorPart.CFrame)
        
        if not isFading and tick() - fadeStartTime >= 8 then
            fadeOutModel()
        end
    end
end

local function processTarget()
    if isProcessing or processedModels[targetModel] then
        return
    end
    
    local entity = targetModel:FindFirstChild("Entity")
    if not entity then
        return
    end
    
    processedModels[targetModel] = true
    isProcessing = true
    isFollowing = false
    isFading = false
    fadeStartTime = nil
    
    for _, conn in pairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    connections = {}
    
    if loadedModel and loadedModel.Parent then
        loadedModel:Destroy()
        loadedModel = nil
    end
    
    if anchorPart and anchorPart.Parent then
        anchorPart:Destroy()
        anchorPart = nil
    end
    
    if not targetModel or not targetModel.Parent or not targetModel:IsA("Model") then
        processedModels[targetModel] = nil
        isProcessing = false
        return
    end
    deleteTargetParts()
    anchorPart = createAnchorAtEntity()
    if not anchorPart then
        processedModels[targetModel] = nil
        isProcessing = false
        return
    end
    loadedModel = loadModel()
    if not loadedModel then
        anchorPart:Destroy()
        anchorPart = nil
        processedModels[targetModel] = nil
        isProcessing = false
        return
    end
    local conn1 = targetModel.AncestryChanged:Connect(function(_, parent)
        if not parent then
            isFollowing = false
            if loadedModel and loadedModel.Parent then
                loadedModel:Destroy()
                loadedModel = nil
            end
            if anchorPart and anchorPart.Parent then
                anchorPart:Destroy()
                anchorPart = nil
            end
        end
    end)
    local conn2 = loadedModel.AncestryChanged:Connect(function(_, parent)
        if not parent then
            isFollowing = false
            loadedModel = nil
        end
    end)
    local conn3 = anchorPart.AncestryChanged:Connect(function(_, parent)
        if not parent then
            isFollowing = false
            anchorPart = nil
        end
    end)
    table.insert(connections, conn1)
    table.insert(connections, conn2)
    table.insert(connections, conn3)
    coroutine.wrap(followTarget)()
end
workspace.DescendantAdded:Connect(function(descendant)
    if descendant.Name == "Entity" then
        local model = descendant.Parent
        if model and model.Name == targetName and model:IsA("Model") and not processedModels[model] and not isProcessing then
            wait(0.1)
            targetModel = model
            processTarget()
        end
    end
    if descendant.Name == targetName and descendant:IsA("Model") and not processedModels[descendant] and not isProcessing then
        wait(0.2)
        local entity = descendant:FindFirstChild("Entity")
        if entity then
            targetModel = descendant
            processTarget()
        end
    end
end)
local preloadSuccess = pcall(preloadModel)
if not preloadSuccess or not cachedModel then
    return
end
wait(2)
end

function entityBehaviors.Muffler1()
function GetRoom()
    return workspace.CurrentRooms:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local function LoadCustomInstance(source)
    local model
    
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    
    return model
end

local s = LoadCustomInstance(113018476110287)
if not s then
    return
end

local targetCFrame
local isModel = s:IsA("Model")
local entityPart

if isModel then
    local room = GetRoom()
    if not room then
        return
    end
    
    local roomEntrance = room:WaitForChild("RoomEntrance")
    targetCFrame = roomEntrance.CFrame * CFrame.new(0, -13, -25)
    local roomBaseY = roomEntrance.Position.Y
    
    if s.PrimaryPart then
        s:SetPrimaryPartCFrame(targetCFrame + Vector3.new(0, 15, 0))
    else
        local primary = s:FindFirstChildWhichIsA("BasePart")
        if primary then
            s.PrimaryPart = primary
            s:SetPrimaryPartCFrame(targetCFrame + Vector3.new(0, 15, 0))
        end
    end
    entityPart = s.PrimaryPart
else
    entityPart = s:FindFirstChildWhichIsA("BasePart")
    if entityPart then
        local room = GetRoom()
        if not room then
            return
        end
        
        local roomEntrance = room:WaitForChild("RoomEntrance")
        targetCFrame = roomEntrance.CFrame * CFrame.new(0, -13, -25)
        local roomBaseY = roomEntrance.Position.Y
        
        entityPart.CFrame = targetCFrame + Vector3.new(0, 15, 0)
        if entityPart:FindFirstChild("Part") then
            entityPart.Part.CFrame = entityPart.CFrame
        end
    end
end

if not targetCFrame or not entityPart then
    return
end

local countdownEnded = false
local roomChanged = false
local startY = targetCFrame.Y + 15
local targetY = targetCFrame.Y + 3
local dropDuration = 3
local dropStartTime = tick()

spawn(function()
    while not roomChanged do
        local elapsedTime = tick() - dropStartTime
        local progress = math.min(elapsedTime / dropDuration, 1)
        local currentY = startY + (targetY - startY) * (progress * progress * (3 - 2 * progress))
        
        if isModel and s.PrimaryPart then
            local pos = targetCFrame.Position
            s:SetPrimaryPartCFrame(CFrame.new(pos.X, currentY, pos.Z))
        elseif entityPart then
            local pos = targetCFrame.Position
            entityPart.CFrame = CFrame.new(pos.X, currentY, pos.Z)
        end
        
        if progress >= 1 then
            break
        end
        
        game:GetService("RunService").Heartbeat:Wait()
    end
end)

end
function entityBehaviors.SHOOPFY()
local Following_ENEMY = workspace:FindFirstChild("Following_ENEMY")
if Following_ENEMY and Following_ENEMY:IsA("Model") then
    local Following_ENEMYPos = Following_ENEMY.PrimaryPart and Following_ENEMY.PrimaryPart.Position or Following_ENEMY:GetPivot().Position
    Following_ENEMY:Destroy()
    
    local model
    pcall(function()
        model = game:GetObjects("rbxassetid://102643619785276")[1]
    end)
    
    if model and model:IsA("Model") then
        model.Parent = workspace
        model:PivotTo(CFrame.new(Following_ENEMYPos + Vector3.new(0, 4.3, 0)))
        
        local explosionCameraShaker = require(game.ReplicatedStorage.CameraShaker)
        local explosionCam = workspace.CurrentCamera
        local explosionCamShake = explosionCameraShaker.new(Enum.RenderPriority.Camera.Value, function(shakeCf)
            explosionCam.CFrame = explosionCam.CFrame * shakeCf
        end)
        explosionCamShake:Start()
        explosionCamShake:ShakeOnce(10, 100, 0.1, 8, 10, 1)
        
        task.wait(7)
        require(game.Players.LocalPlayer.PlayerGui.MainUI.Initiator.Main_Game).caption("你不该呆在这里",true)
        local beams = {}
        local emitters = {}
        local meshes = {}
        
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Beam") then
                table.insert(beams, obj)
            elseif obj:IsA("ParticleEmitter") then
                table.insert(emitters, obj)
            elseif obj:IsA("MeshPart") then
                table.insert(meshes, obj)
            end
        end
        
        local startTime = tick()
        local duration = 1
        
        while tick() - startTime < duration do
            local elapsed = tick() - startTime
            local alpha = elapsed / duration
            
            for _, beam in ipairs(beams) do
                beam.Transparency = NumberSequence.new(alpha)
            end
            
            for _, emitter in ipairs(emitters) do
                emitter.Transparency = NumberSequence.new(alpha)
            end
            
            for _, mesh in ipairs(meshes) do
                mesh.Transparency = alpha
            end
            
            task.wait()
        end
        
        for _, beam in ipairs(beams) do
            beam.Transparency = NumberSequence.new(1)
        end
        
        for _, emitter in ipairs(emitters) do
            emitter.Transparency = NumberSequence.new(1)
        end
        
        for _, mesh in ipairs(meshes) do
            mesh.Transparency = 1
        end
        
        task.wait(0.5)
        model:Destroy()
    end
end
end
function entityBehaviors.JEFFXZ()
local workspace = game:GetService("Workspace")
local jeff = workspace:FindFirstChild("JeffTheKiller")
if not jeff then
    return
end
local jeffPart
if jeff:IsA("Model") and jeff.PrimaryPart then
    jeffPart = jeff.PrimaryPart
elseif jeff:IsA("BasePart") then
    jeffPart = jeff
else

    for _, descendant in ipairs(jeff:GetDescendants()) do
        if descendant:IsA("BasePart") then
            jeffPart = descendant
            break
        end
    end
end

if not jeffPart then

    return
end
jeffPart.Anchored = true
jeffPart.CanCollide = false
local rotationSpeed = 20 
local rotationAxis = Vector3.new(1, 1, 0)  
local RunService = game:GetService("RunService")

local function rotateJeff()
    local rotationPerFrame = rotationSpeed * math.pi / 180

    local rotationCFrame = CFrame.Angles(0, rotationPerFrame, 0)
    jeffPart.CFrame = jeffPart.CFrame * rotationCFrame
end
local connection
connection = RunService.Heartbeat:Connect(function(deltaTime)
    rotateJeff()
end)
local function stopRotation()
    if connection then
        connection:Disconnect()
        connection = nil
    end
end
end


function entityBehaviors.JEFFZR()
local workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local jeff = workspace:FindFirstChild("JeffTheKiller")
if not jeff then
    return
end
local jeffPart
if jeff:IsA("Model") and jeff.PrimaryPart then
    jeffPart = jeff.PrimaryPart
elseif jeff:IsA("BasePart") then
    jeffPart = jeff
else
    for _, descendant in ipairs(jeff:GetDescendants()) do
        if descendant:IsA("BasePart") then
            jeffPart = descendant
            break
        end
    end
end
if not jeffPart then

    return
end
jeffPart.Anchored = false
jeffPart.CanCollide = true
local chaseSpeed = 25
local detectionRange = 200 
local stoppingDistance = 3  
local chaseUpdateInterval = 0.1
local currentTarget = nil
local lastChaseTime = 0
local function findNearestPlayer()
    local nearestPlayer = nil
    local nearestDistance = detectionRange
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if character and character:FindFirstChild("HumanoidRootPart") then
            local distance = (character.HumanoidRootPart.Position - jeffPart.Position).Magnitude
            if distance < nearestDistance then
                nearestDistance = distance
                nearestPlayer = player
            end
        end
    end
    
    return nearestPlayer, nearestDistance
end
local function moveToTarget(targetPosition)
    local direction = (targetPosition - jeffPart.Position).Unit
    local newPosition = jeffPart.Position + (direction * chaseSpeed * chaseUpdateInterval)

    jeffPart.CFrame = CFrame.new(newPosition) * jeffPart.CFrame.Rotation

    local lookAtCFrame = CFrame.new(jeffPart.Position, Vector3.new(targetPosition.X, jeffPart.Position.Y, targetPosition.Z))
    jeffPart.CFrame = CFrame.new(jeffPart.Position) * lookAtCFrame.Rotation
end
local connection
connection = RunService.Heartbeat:Connect(function(deltaTime)
    lastChaseTime = lastChaseTime + deltaTime
    
    if lastChaseTime >= chaseUpdateInterval then
        lastChaseTime = 0

        local targetPlayer, distance = findNearestPlayer()
        
        if targetPlayer and targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart") then
            currentTarget = targetPlayer
            local targetPosition = targetPlayer.Character.HumanoidRootPart.Position

            if distance > stoppingDistance then

                moveToTarget(targetPosition)
            else

            end
        else
            currentTarget = nil
        end
    end
end)
local function onPlayerDied(player)
    if currentTarget == player then
        currentTarget = nil
    end
end
for _, player in ipairs(Players:GetPlayers()) do
    player.CharacterAdded:Connect(function(character)
        local humanoid = character:WaitForChild("Humanoid", 5)
        if humanoid then
            humanoid.Died:Connect(function()
                onPlayerDied(player)
            end)
        end
    end)
    if player.Character then
        local humanoid = player.Character:FindFirstChild("Humanoid")
        if humanoid then
            humanoid.Died:Connect(function()
                onPlayerDied(player)
            end)
        end
    end
end
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character)
        local humanoid = character:WaitForChild("Humanoid", 5)
        if humanoid then
            humanoid.Died:Connect(function()
                onPlayerDied(player)
            end)
        end
    end)
end)
local function stopChase()
    if connection then
        connection:Disconnect()
        connection = nil
    end
    currentTarget = nil
    jeffPart.Anchored = true
end
local chaseController = {
    stop = stopChase,
    setSpeed = function(newSpeed)
        chaseSpeed = newSpeed
    end,
    setRange = function(newRange)
        detectionRange = newRange
    end,
    getStatus = function()
        return {
            isChasing = currentTarget ~= nil,
            target = currentTarget and currentTarget.Name or "无",
            speed = chaseSpeed,
            range = detectionRange
        }
    end
}
end

function entityBehaviors.TOUSHI()
    local Workspace = game:GetService("Workspace")
    local CurrentRooms = Workspace:WaitForChild("CurrentRooms")

    if not _G.KeyDoorHighlightState then
        _G.KeyDoorHighlightState = {
            isEnabled = false,
            highlights = {},
            connections = {},
            currentRoomCount = 0
        }
    end
    
    local state = _G.KeyDoorHighlightState

    local function findKeyParts(model)
        if not model or not model:IsA("Model") then
            return {}
        end
        
        local keyParts = {}
        
        for _, child in pairs(model:GetDescendants()) do
            if child:IsA("BasePart") and child.Transparency < 1 then
                table.insert(keyParts, child)
            end
        end
        
        return keyParts
    end

    local function findDoorPart(door)
        if not door then return nil end
        
        if door:IsA("BasePart") then
            return door
        end
        
        if door:IsA("Model") then
            if door.PrimaryPart and door.PrimaryPart:IsA("BasePart") then
                return door.PrimaryPart
            end
            
            for _, child in pairs(door:GetDescendants()) do
                if child:IsA("BasePart") and child.Transparency < 1 then
                    return child
                end
            end
        end
        
        return nil
    end

    local function createHighlight(target, name)
        if not target or not target:IsA("BasePart") then
            return nil
        end

        if target:FindFirstChild(name .. "Highlight") then
            return target:FindFirstChild(name .. "Highlight")
        end
        
        local highlight = Instance.new("Highlight")
        highlight.Name = name .. "Highlight"
        highlight.FillColor = Color3.fromRGB(0, 255, 0)
        highlight.OutlineColor = Color3.fromRGB(0, 200, 0)
        highlight.FillTransparency = 0.7
        highlight.OutlineTransparency = 0.3
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Adornee = target
        highlight.Parent = target
        
        state.highlights[highlight] = true
        return highlight
    end

    local function scanAndHighlightAll()
        for _, room in pairs(CurrentRooms:GetChildren()) do
            if room:IsA("Model") then

                local assets = room:FindFirstChild("Assets")
                if assets then
                    local keyObtain = assets:FindFirstChild("KeyObtain")
                    if keyObtain then
                        local keyParts = findKeyParts(keyObtain)
                        for _, part in ipairs(keyParts) do
                            createHighlight(part, "Key")
                        end
                    end
                end

                local door = room:FindFirstChild("Door")
                if door then
                    local doorPart = findDoorPart(door)
                    if doorPart then
                        createHighlight(doorPart, "Door")
                    end
                end
            end
        end
    end

    local function startMonitoring()

        local roomAddedConnection = CurrentRooms.ChildAdded:Connect(function(room)
            if state.isEnabled and room:IsA("Model") then
                task.wait(0.3)

                local assets = room:FindFirstChild("Assets")
                if assets then
                    local keyObtain = assets:FindFirstChild("KeyObtain")
                    if keyObtain then
                        local keyParts = findKeyParts(keyObtain)
                        for _, part in ipairs(keyParts) do
                            createHighlight(part, "Key")
                        end
                    end
                end

                local door = room:FindFirstChild("Door")
                if door then
                    local doorPart = findDoorPart(door)
                    if doorPart then
                        createHighlight(doorPart, "Door")
                    end
                end
            end
        end)
        
        table.insert(state.connections, roomAddedConnection)

        for _, room in pairs(CurrentRooms:GetChildren()) do
            if room:IsA("Model") then

                local assetsConnection
                assetsConnection = room:GetPropertyChangedSignal("Assets"):Connect(function()
                    if state.isEnabled and room:FindFirstChild("Assets") then
                        local assets = room.Assets
                        task.wait(0.1)
                        
                        local keyObtain = assets:FindFirstChild("KeyObtain")
                        if keyObtain then
                            task.wait(0.1)
                            local keyParts = findKeyParts(keyObtain)
                            for _, part in ipairs(keyParts) do
                                createHighlight(part, "Key")
                            end
                        end
                    end
                end)
                
                table.insert(state.connections, assetsConnection)

                local doorConnection
                doorConnection = room:GetPropertyChangedSignal("Door"):Connect(function()
                    if state.isEnabled and room:FindFirstChild("Door") then
                        local door = room.Door
                        local doorPart = findDoorPart(door)
                        if doorPart then
                            createHighlight(doorPart, "Door")
                        end
                    end
                end)
                
                table.insert(state.connections, doorConnection)
            end
        end
    end

    local function cleanupAll()
        for highlight, _ in pairs(state.highlights) do
            if highlight and highlight.Parent then
                highlight:Destroy()
            end
        end
        state.highlights = {}

        for _, connection in ipairs(state.connections) do
            if connection and typeof(connection) == "RBXScriptConnection" then
                connection:Disconnect()
            end
        end
        state.connections = {}
        
        state.isEnabled = false
        state.currentRoomCount = 0
    end

    if state.isEnabled then
        cleanupAll()
    else
        state.isEnabled = true
        scanAndHighlightAll()
        startMonitoring()
    end
end

function entityBehaviors.MO()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local latestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom")

local MODEL_ID = 120103250808971
local AMBIENT_ID = 17735373972
local RANDOM_IDS = {17735373972, 17735373972, 17735373972}
local HIT_ID = 87290118952161
local EXIT_ID = 73193010308245
local SPAWN_DISTANCE = 10
local HEIGHT_OFFSET = 2
local WAIT_BEFORE_MOVING = 3
local MOVE_DISTANCE = 45
local MOVE_DURATION = 0.8
local ATTACK_RANGE = 5
local LOOK_THRESHOLD = 0.75
local ROOM_CHANGES_TO_EXIT = 5
local FACE_YAW_OFFSET = math.rad(-90)

local function LoadCustomInstance(source)
    local success, result = pcall(function()
        return game:GetObjects("rbxassetid://" .. tostring(source))[1]
    end)

    if not success or not result then
        return nil
    end

    for _, object in ipairs(result:GetDescendants()) do
        if object:IsA("Script") or object:IsA("LocalScript") then
            object:Destroy()
        end
    end

    result.Parent = workspace
    return result
end

local entity = LoadCustomInstance(MODEL_ID)

if not entity then
    return
end

local primary
if entity:IsA("Model") then
    primary = entity:FindFirstChild("RootPart", true)
    if not (primary and primary:IsA("BasePart")) then
        primary = entity.PrimaryPart or entity:FindFirstChildWhichIsA("BasePart", true)
    end
    if primary then
        entity.PrimaryPart = primary
    end
elseif entity:IsA("BasePart") then
    primary = entity
end

if not primary then
    entity:Destroy()
    return
end

for _, object in ipairs(entity:GetDescendants()) do
    if object:IsA("BasePart") then
        object.Anchored = true
        object.CanCollide = false
    end
end

if entity:IsA("BasePart") then
    entity.Anchored = true
    entity.CanCollide = false
end

local function GetPlayerRoot()
    local character = player.Character
    return character and character:FindFirstChild("HumanoidRootPart") or nil
end

local function GetLivingHumanoid()
    if player:GetAttribute("Alive") == false then
        return nil
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 then
        return humanoid
    end
    return nil
end

local function FacePlayerAt(position, targetPosition)
    local lookPosition = Vector3.new(targetPosition.X, position.Y, targetPosition.Z)
    if (lookPosition - position).Magnitude > 0.01 then
        entity:PivotTo(CFrame.lookAt(position, lookPosition) * CFrame.Angles(0, FACE_YAW_OFFSET, 0))
    else
        entity:PivotTo(CFrame.new(position) * entity:GetPivot().Rotation)
    end
end

local root = GetPlayerRoot()
local startBasis = root and root.CFrame or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame) or CFrame.new()
local spawnPosition = (startBasis * CFrame.new(0, HEIGHT_OFFSET, SPAWN_DISTANCE)).Position
FacePlayerAt(spawnPosition, root and root.Position or startBasis.Position)

local savedFogStart = Lighting.FogStart
local savedFogEnd = Lighting.FogEnd
local savedFogColor = Lighting.FogColor
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local createdAtmosphere = false
local originalAtmosphere

if atmosphere then
    originalAtmosphere = {
        Density = atmosphere.Density,
        Haze = atmosphere.Haze,
        Color = atmosphere.Color,
        Decay = atmosphere.Decay,
        Glare = atmosphere.Glare,
        Offset = atmosphere.Offset
    }
else
    atmosphere = Instance.new("Atmosphere")
    atmosphere.Name = "ShadowEntityFog"
    atmosphere.Parent = Lighting
    createdAtmosphere = true
end

Lighting.FogStart = 0
Lighting.FogEnd = 5
Lighting.FogColor = Color3.fromRGB(55, 58, 64)
atmosphere.Density = 1
atmosphere.Haze = 10
atmosphere.Glare = 0
atmosphere.Offset = 0
atmosphere.Color = Color3.fromRGB(72, 76, 83)
atmosphere.Decay = Color3.fromRGB(25, 27, 31)

local fogBlur = Instance.new("DepthOfFieldEffect")
fogBlur.Name = "ShadowEntityDenseFog"
fogBlur.FocusDistance = 2
fogBlur.InFocusRadius = 1
fogBlur.NearIntensity = 0
fogBlur.FarIntensity = 1
fogBlur.Parent = Lighting

local fogRestored = false
local function RestoreFog()
    if fogRestored then
        return
    end

    fogRestored = true
    Lighting.FogStart = savedFogStart
    Lighting.FogEnd = savedFogEnd
    Lighting.FogColor = savedFogColor

    if fogBlur and fogBlur.Parent then
        fogBlur:Destroy()
    end

    if atmosphere then
        if createdAtmosphere then
            atmosphere:Destroy()
        elseif atmosphere.Parent and originalAtmosphere then
            for property, value in pairs(originalAtmosphere) do
                atmosphere[property] = value
            end
        end
    end
end

local active = true
local completed = false
local roomChanges = 0
local roomConnection
local heartbeatConnection
local activeSounds = {}

local function MakeSound(id, parent)
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://" .. tostring(id)
    sound.Volume = 1
    sound.Looped = false
    sound.Parent = parent or SoundService
    activeSounds[sound] = true
    return sound
end

local function InterruptibleWait(seconds)
    local elapsed = 0
    while active and elapsed < seconds do
        elapsed = elapsed + task.wait(math.min(0.1, seconds - elapsed))
    end
    return active
end

local function WaitUntilPlaybackEnds(sound, limit, shouldStop)
    local loadingStart = os.clock()
    while sound.Parent and not sound.IsLoaded and os.clock() - loadingStart < 6 do
        if shouldStop and not active then
            return
        end
        task.wait(0.1)
    end

    local startTime = os.clock()
    local duration = sound.TimeLength > 0 and sound.TimeLength + 1 or 8
    duration = math.min(duration, limit or 20)

    while sound.Parent and sound.IsPlaying and os.clock() - startTime < duration do
        if shouldStop and not active then
            return
        end
        task.wait(0.1)
    end
end

local function StopAllSounds()
    for sound in pairs(activeSounds) do
        activeSounds[sound] = nil
        if sound.Parent then
            sound:Stop()
            sound:Destroy()
        end
    end
end

local function PlayFinalSound(id)
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://" .. tostring(id)
    sound.Volume = 1
    sound.Looped = false
    sound.Parent = SoundService
    sound:Play()
    WaitUntilPlaybackEnds(sound, 20, false)
    sound:Stop()
    sound:Destroy()
end

local function Finish(id)
    if completed then
        return
    end

    completed = true
    active = false

    if roomConnection then
        roomConnection:Disconnect()
        roomConnection = nil
    end

    if heartbeatConnection then
        heartbeatConnection:Disconnect()
        heartbeatConnection = nil
    end

    StopAllSounds()
    RestoreFog()

    task.spawn(function()
        PlayFinalSound(id)
        if entity and entity.Parent then
            entity:Destroy()
        end
    end)
end

roomConnection = latestRoom.Changed:Connect(function()
    if not active then
        return
    end

    roomChanges = roomChanges + 1
    if roomChanges >= ROOM_CHANGES_TO_EXIT then
        Finish(EXIT_ID)
    end
end)

task.spawn(function()
    local ambient = MakeSound(AMBIENT_ID, SoundService)

    while active do
        ambient:Play()
        WaitUntilPlaybackEnds(ambient, 30, true)
        if not active then
            break
        end
        ambient:Stop()
        if not InterruptibleWait(1) then
            break
        end
    end

    activeSounds[ambient] = nil
    if ambient.Parent then
        ambient:Destroy()
    end
end)

task.spawn(function()
    local previousIndex

    while active do
        local index = math.random(1, #RANDOM_IDS)
        if index == previousIndex and #RANDOM_IDS > 1 then
            index = (index % #RANDOM_IDS) + 1
        end
        previousIndex = index

        local sound = MakeSound(RANDOM_IDS[index], SoundService)
        sound:Play()
        WaitUntilPlaybackEnds(sound, 30, true)
        activeSounds[sound] = nil
        if sound.Parent then
            sound:Stop()
            sound:Destroy()
        end

        if not InterruptibleWait(5) then
            break
        end
    end
end)

local function IsLookingAtEntity()
    local camera = workspace.CurrentCamera
    if not camera or not primary.Parent then
        return false
    end

    local from = camera.CFrame.Position
    local toEntity = primary.Position - from

    if toEntity.Magnitude <= 0.01 then
        return true
    end

    if camera.CFrame.LookVector:Dot(toEntity.Unit) < LOOK_THRESHOLD then
        return false
    end

    local _, visible = camera:WorldToViewportPoint(primary.Position)
    if not visible then
        return false
    end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local character = player.Character
    params.FilterDescendantsInstances = character and {character} or {}

    local result = workspace:Raycast(from, toEntity, params)
    return not result or result.Instance:IsDescendantOf(entity)
end

local function CanHitPlayer()
    local character = player.Character
    local targetRoot = GetPlayerRoot()
    local humanoid = GetLivingHumanoid()
    if not character or not targetRoot or not humanoid then
        return nil
    end

    local origin = primary.Position
    local difference = targetRoot.Position - origin
    local distance = difference.Magnitude

    if distance > ATTACK_RANGE or distance < 0.01 then
        return nil
    end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {entity}
    params.IgnoreWater = true

    local hit = workspace:Raycast(origin, difference.Unit * ATTACK_RANGE, params)
    if hit and hit.Instance:IsDescendantOf(character) then
        return humanoid
    end
    return nil
end

local unnoticedTime = 0
local movement

heartbeatConnection = RunService.Heartbeat:Connect(function(dt)
    if not active or not entity.Parent or not primary.Parent then
        return
    end

    local humanoid = GetLivingHumanoid()
    local targetRoot = GetPlayerRoot()

    if not humanoid or not targetRoot then
        unnoticedTime = 0
        movement = nil
        return
    end

    if IsLookingAtEntity() then
        unnoticedTime = 0
        movement = nil
    else
        if movement then
            movement.elapsed = movement.elapsed + dt
            local alpha = math.clamp(movement.elapsed / MOVE_DURATION, 0, 1)
            local eased = alpha * alpha * (3 - 2 * alpha)
            local position = movement.start:Lerp(movement.goal, eased)
            FacePlayerAt(position, targetRoot.Position)

            if alpha >= 1 then
                movement = nil
                unnoticedTime = 0
            end
        else
            unnoticedTime = unnoticedTime + dt
            if unnoticedTime >= WAIT_BEFORE_MOVING then
                unnoticedTime = 0
                local current = entity:GetPivot().Position
                local target = Vector3.new(targetRoot.Position.X, targetRoot.Position.Y + HEIGHT_OFFSET, targetRoot.Position.Z)
                local flatOffset = Vector3.new(target.X - current.X, 0, target.Z - current.Z)
                local travel = math.min(MOVE_DISTANCE, math.max(flatOffset.Magnitude - 1.5, 0))

                if travel > 0.01 then
                    local goal = current + flatOffset.Unit * travel
                    goal = Vector3.new(goal.X, target.Y, goal.Z)
                    movement = {start = current, goal = goal, elapsed = 0}
                    FacePlayerAt(current, targetRoot.Position)
                end
            end
        end
    end

    local hitHumanoid = CanHitPlayer()
    if hitHumanoid then
        hitHumanoid:TakeDamage(100)
        if hitHumanoid.Health <= 0 then
            player:SetAttribute("Alive", false)
        end
        Finish(HIT_ID)
    end
end)
end

function entityBehaviors.MT()
local damageCooldown = false

local function Damage1(Amount)
    if damageCooldown then
        return
    end

    damageCooldown = true

    local Players = game:GetService("Players")
    local Player = Players.LocalPlayer
    local Character = Player.Character or Player.CharacterAdded:Wait()
    local Humanoid = Character:WaitForChild("Humanoid")
    local DamageAmount = (Amount / 100) * Humanoid.MaxHealth
    local NewHealth = Humanoid.Health - DamageAmount
    if NewHealth <= 0 then
        local gameStats = game.ReplicatedStorage:FindFirstChild("GameStats")
        local playerStats = gameStats and gameStats:FindFirstChild("Player_" .. Player.Name)
        local total = playerStats and playerStats:FindFirstChild("Total")
        local deathCause = total and total:FindFirstChild("DeathCause")
        if deathCause then
            deathCause.Value = "MultiMonster"
        end
        Player:SetAttribute("Alive", false)
        replicatesignal(Player.Kill)
    else
        Humanoid.Health = NewHealth
    end

    task.delay(2, function()
        damageCooldown = false
    end)
end

local function LoadCustomInstance1(source)
    local model
    if tonumber(source) then
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(source))[1]
        end)
        if success and result then
            model = result
        end
    end
    if model then
        model.Parent = workspace
        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                obj:Destroy()
            end
        end
    end
    return model
end

local function MainExecution1()
    local player = game.Players.LocalPlayer
    local character = player.Character
    if not character then
        character = player.CharacterAdded:Wait()
    end
    local humanoid = character:FindFirstChildWhichIsA("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end
    local chasingEntity = LoadCustomInstance1(90750780922717)
    if not chasingEntity then
        return
    end
    task.spawn(function()
        wait(30)
        if chasingEntity and chasingEntity.Parent then
            chasingEntity:Destroy()
        end
    end)
    local entityPart
    if chasingEntity:IsA("Model") then
        if chasingEntity.PrimaryPart then
            entityPart = chasingEntity.PrimaryPart
        else
            entityPart = chasingEntity:FindFirstChildWhichIsA("BasePart")
        end
    else
        entityPart = chasingEntity:FindFirstChildWhichIsA("BasePart")
    end
    if not entityPart then
        chasingEntity:Destroy()
        return
    end
    local humanoidRootPart = character:WaitForChild("HumanoidRootPart")
    entityPart.CFrame = humanoidRootPart.CFrame * CFrame.new(0, 0, 40)
    local function StartRaycastDamage1()
        while true do
            local char = player.Character
            if char then
                local hum = char:FindFirstChildWhichIsA("Humanoid")
                if hum and hum.Health > 0 then
                    local rayOrigin = Vector3.new(
                        math.random(-50, 50),
                        math.random(5, 20),
                        math.random(-50, 50)
                    )
                    local rayDirection = (char.HumanoidRootPart.Position - rayOrigin).Unit * 10
                    local raycastResult = workspace:Raycast(rayOrigin, rayDirection)
                    if raycastResult and raycastResult.Instance:IsDescendantOf(char) then
                        Damage1(90)
                        if chasingEntity and chasingEntity.Parent then
                            chasingEntity:Destroy()
                        end
                        break
                    end
                end
            end
            wait(0.5)
        end
    end
    local function SetupCollisionDetection1()
        if entityPart then
            entityPart.Touched:Connect(function(hit)
                local hitCharacter = hit:FindFirstAncestorWhichIsA("Model")
                if hitCharacter and hitCharacter == character then
                    if not character:GetAttribute("Hiding") then
                        Damage1(90)
                        if chasingEntity and chasingEntity.Parent then
                            chasingEntity:Destroy()
                        end
                    end
                end
            end)
        end
    end
    local function StartChasing1()
        local RunService = game:GetService("RunService")
        local chasingSpeed = 11
        local isChasing = true
        local detectionInterval = 0.5
        local lastDetectionTime = 0
        local chaseConnection
        chaseConnection = RunService.RenderStepped:Connect(function(deltaTime)
            if not isChasing or not chasingEntity or not chasingEntity.Parent then
                if chaseConnection then
                    chaseConnection:Disconnect()
                end
                return
            end
            local currentCharacter = player.Character
            if not currentCharacter then
                if chasingEntity and chasingEntity.Parent then
                    chasingEntity:Destroy()
                end
                isChasing = false
                if chaseConnection then
                    chaseConnection:Disconnect()
                end
                return
            end
            local currentHumanoid = currentCharacter:FindFirstChildWhichIsA("Humanoid")
            if not currentHumanoid or currentHumanoid.Health <= 0 then
                if chasingEntity and chasingEntity.Parent then
                    chasingEntity:Destroy()
                end
                isChasing = false
                if chaseConnection then
                    chaseConnection:Disconnect()
                end
                return
            end
            local target = currentCharacter.HumanoidRootPart
            if not target then
                return
            end
            local direction = (target.Position - entityPart.Position).Unit
            local moveVector = direction * chasingSpeed * deltaTime
            entityPart.Position = entityPart.Position + moveVector
            entityPart.CFrame = CFrame.lookAt(entityPart.Position, target.Position)
            local currentTime = tick()
            if currentTime - lastDetectionTime >= detectionInterval then
                lastDetectionTime = currentTime
                local rayOrigin = entityPart.Position
                local rayDirection = (target.Position - rayOrigin).Unit * 10
                local ray = Ray.new(rayOrigin, rayDirection)
                local hit = workspace:FindPartOnRay(ray, chasingEntity)
                if hit and hit:IsDescendantOf(currentCharacter) and not currentCharacter:GetAttribute("Hiding") then
                    isChasing = false
                    Damage1(90)
                    if chasingEntity and chasingEntity.Parent then
                        chasingEntity:Destroy()
                    end
                    if chaseConnection then
                        chaseConnection:Disconnect()
                    end
                end
            end
            local distance = (entityPart.Position - target.Position).Magnitude
            if distance < 2 then
                isChasing = false
                Damage1(90)
                if chasingEntity and chasingEntity.Parent then
                    chasingEntity:Destroy()
                end
                if chaseConnection then
                    chaseConnection:Disconnect()
                end
            end
        end)
        return chaseConnection
    end
    local function Cleanup1()
        if chasingEntity and chasingEntity.Parent then
            chasingEntity:Destroy()
        end
    end
    game:GetService("Players").PlayerRemoving:Connect(function(leavingPlayer)
        if leavingPlayer == player then
            Cleanup1()
        end
    end)
    humanoid.Died:Connect(function()
        Cleanup1()
    end)
    SetupCollisionDetection1()
    StartChasing1()
    task.spawn(StartRaycastDamage1)
end
MainExecution1()
end

function entityBehaviors.MD()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local env = type(getgenv) == "function" and getgenv() or _G
env.DeerLastError = nil
env.DeerStatus = "Starting"
env.DeerLoadDetails = {}
env.DeerMimicHere = true

local function note(message)
    env.DeerLoadDetails[#env.DeerLoadDetails + 1] = tostring(message)
end

local function fail(message)
    env.DeerLastError = tostring(message)
    env.DeerStatus = "Failed"
    env.DeerMimicHere = false
    env.IsAllRoomsFlickering = false
    if player then
        task.spawn(function()
            pcall(function()
                game:GetService("StarterGui"):SetCore("SendNotification", {
                    Title = "Deer startup error",
                    Text = env.DeerLastError,
                    Duration = 10,
                })
            end)
        end)
    end
end

if not player then fail("LocalPlayer not found."); return end

env.DeerStatus = "Waiting for CurrentRooms"
local currentRooms = workspace:WaitForChild("CurrentRooms", 15)
if not currentRooms then fail("Workspace.CurrentRooms not found."); return end

local damage = not env.God

local function __GetHardCoreSound(soundName)
    local folder = workspace:FindFirstChild("HardCoreSound")
    local template = folder and folder:FindFirstChild(soundName)
    if template and template:IsA("Sound") then return template:Clone() end
    note("HardCoreSound." .. soundName .. " not found.")
    return Instance.new("Sound")
end

local ASSETS = {
    Model = {
        URLs = {
            "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Multimonster%20(1).rbxm",
            "https://raw.githubusercontent.com/lynguyen26031993-design/-u/refs/heads/main/Multimonster%20(1).rbxm",
        },
        Files = {
            "Deer_Multimonster.txt",
            "Cease_Multimonster.txt",
            "Multimonster (1).rbxm",
            "Cease_Multimonster.rbxm",
            "Cease_Multimonster.rbxmx",
            "Deer_Multimonster_retry.txt",
            "Deer_Multimonster.rbxm",
            "Deer_Multimonster.rbxmx",
        },
        Names = {"Multimonster", "Multimonster (1)", "A60ButDeer"},
        DownloadFile = "Deer_Multimonster",
        ModelOnly = true,
    },
    SoundBox = {
        URLs = {
            "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Place_6839171747_Part_SoundBox_1789752252.txt",
            "https://raw.githubusercontent.com/lynguyen26031993-design/-u/refs/heads/main/Place_6839171747_Part_SoundBox_1789752252.txt",
        },
        Files = {
            "Deer_SoundBox.txt",
            "SoundBox.txt",
            "Deer_SoundBox_retry.txt",
            "Deer_SoundBox.rbxm",
            "Deer_SoundBox.rbxmx",
        },
        Names = {"SoundBox"},
        DownloadFile = "Deer_SoundBox",
        ModelOnly = false,
    },
}

local function getBasePart(object)
    if not object then return nil end
    if object:IsA("BasePart") then return object end
    if object:IsA("Model") and object.PrimaryPart then return object.PrimaryPart end
    return object:FindFirstChildWhichIsA("BasePart", true)
end

local function validAsset(object, spec)
    if not object then return false end
    if object:IsA("Model") then return getBasePart(object) ~= nil end
    return not spec.ModelOnly and object:IsA("BasePart")
end

local function visualPart(model)
    local multi = model:FindFirstChild("Multi", true)
    return getBasePart(multi) or getBasePart(model)
end

local function readAsset(filename, spec)
    local assetLoader = type(getcustomasset) == "function" and getcustomasset or getsynasset
    if type(assetLoader) ~= "function" then
        note("getcustomasset/getsynasset unavailable.")
        return nil
    end
    local ok, objects = pcall(function()
        return game:GetObjects(assetLoader(filename))
    end)
    if not ok then
        note(filename .. ": " .. tostring(objects))
        return nil
    end
    if type(objects) ~= "table" then
        note(filename .. ": GetObjects returned no objects.")
        return nil
    end
    local selected
    for _, object in ipairs(objects) do
        if validAsset(object, spec) then
            selected = object
            break
        end
        for _, descendant in ipairs(object:GetDescendants()) do
            if validAsset(descendant, spec) then selected = descendant; break end
        end
        if selected then break end
    end
    if selected then selected.Parent = nil end
    for _, object in ipairs(objects) do
        if object ~= selected then object:Destroy() end
    end
    if not selected then note(filename .. ": no compatible instance.") end
    return selected
end

local function loadAsset(spec)
    if type(isfile) == "function" then
        for _, filename in ipairs(spec.Files) do
            local ok, found = pcall(isfile, filename)
            if ok and found then
                local object = readAsset(filename, spec)
                if object then return object end
            end
        end
    end
    for _, name in ipairs(spec.Names) do
        local stored = ReplicatedStorage:FindFirstChild(name, true)
        if validAsset(stored, spec) then return stored:Clone() end
    end
    if type(writefile) ~= "function" then
        note("writefile unavailable: " .. spec.DownloadFile)
        return nil
    end
    if type(getcustomasset) ~= "function" and type(getsynasset) ~= "function" then
        note("Custom asset loader unavailable: " .. spec.DownloadFile)
        return nil
    end
    for _, url in ipairs(spec.URLs) do
        local ok, data = pcall(function() return game:HttpGet(url) end)
        if ok and type(data) == "string" and #data > 0 then
            local header = data:sub(1, 256):lower()
            if not header:find("<!doctype html", 1, true)
                and not header:find("<html", 1, true)
                and not header:find("version https://git-lfs.github.com/spec", 1, true)
                and not header:match("^%s*404") then
                local xml = header:find("<roblox", 1, true) and not header:find("<roblox!", 1, true)
                local extension = xml and ".rbxmx" or ".rbxm"
                local filenames = {
                    spec.DownloadFile .. ".txt",
                    spec.DownloadFile .. "_retry.txt",
                    spec.DownloadFile .. extension,
                }
                for _, filename in ipairs(filenames) do
                    local written, err = pcall(writefile, filename, data)
                    if written then
                        local asset = readAsset(filename, spec)
                        if asset then return asset end
                    else
                        note(filename .. ": " .. tostring(err))
                    end
                end
            else
                note(spec.DownloadFile .. ": response is not a model.")
            end
        else
            note(spec.DownloadFile .. ": " .. tostring(data))
        end
    end
    return nil
end

local function getRoomNodes(room, height)
    local nodes = {}
    local entrance = room:FindFirstChild("RoomEntrance")
    local exit = room:FindFirstChild("RoomExit")
    if entrance and entrance:IsA("BasePart") then
        nodes[#nodes + 1] = {Number = 0, Frame = entrance.CFrame + Vector3.new(0, height, 0)}
    end
    local folder = room:FindFirstChild("PathfindNodes")
    if folder then
        for _, node in ipairs(folder:GetChildren()) do
            if node:IsA("BasePart") and tonumber(node.Name) then
                nodes[#nodes + 1] = {Number = tonumber(node.Name), Part = node, Frame = node.CFrame + Vector3.new(0, 3 + height, 0)}
            end
        end
    end
    if exit and exit:IsA("BasePart") then
        nodes[#nodes + 1] = {Number = #nodes + 1, Frame = exit.CFrame + Vector3.new(0, height, 0)}
    end
    table.sort(nodes, function(a, b) return a.Number < b.Number end)
    return nodes
end

local function collectPath(config)
    local rooms = {}
    for _, room in ipairs(currentRooms:GetChildren()) do
        if tonumber(room.Name) then rooms[#rooms + 1] = room end
    end
    table.sort(rooms, function(a, b) return tonumber(a.Name) < tonumber(b.Name) end)
    local path = {}
    if #rooms == 0 then return path end
    local minimum = tonumber(rooms[1].Name) + 2
    local function append(room)
        for _, node in ipairs(getRoomNodes(room, config.Entity.HeightOffset)) do
            path[#path + 1] = node
        end
    end
    for _, room in ipairs(rooms) do
        if tonumber(room.Name) >= minimum then append(room) end
    end
    if #path == 0 then
        note("No route from lowest room + 2; using available room nodes.")
        for _, room in ipairs(rooms) do append(room) end
    end
    return path
end

local function moveTo(entity, destination)
    local model = entity.Model
    while entity:IsAlive() do
        local _, step = RunService.Stepped:Wait()
        if not entity:IsAlive() then return false end
        if not model:GetAttribute("Paused") then
            local pivot = model:GetPivot()
            local difference = destination.Position - pivot.Position
            local distance = difference.Magnitude
            if distance <= 0.1 then return true end
            model:PivotTo(pivot + difference.Unit * math.min(distance, step * entity.Config.Movement.Speed))
        end
    end
    return false
end

local function traverse(entity, path, reversed)
    local first = reversed and #path or 1
    local last = reversed and 1 or #path
    local step = reversed and -1 or 1
    for i = first, last, step do
        local node = path[i]
        local frame = node.Frame
        if node.Part and node.Part.Parent then
            frame = node.Part.CFrame + Vector3.new(0, 3 + entity.Config.Entity.HeightOffset, 0)
        end
        if not moveTo(entity, frame) then return false end
    end
    return true
end

local function hasLineOfSight(model, character, origin, destination)
    local direction = destination - origin
    if direction.Magnitude < 0.001 then return true end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignored = {character, model}
    for _, spot in ipairs(CollectionService:GetTagged("HidingSpot")) do
        ignored[#ignored + 1] = spot
    end
    params.FilterDescendantsInstances = ignored
    return workspace:Raycast(origin, direction, params) == nil
end

local function roomAtPoint(position)
    local parts = {}
    for _, room in ipairs(currentRooms:GetChildren()) do
        local base = room:FindFirstChild(room.Name)
        if base and base:IsA("BasePart") then parts[#parts + 1] = base end
    end
    if #parts == 0 then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = parts
    pcall(function() params.CollisionGroup = "BaseCheck" end)
    local hit = workspace:Raycast(position, Vector3.new(0, -100, 0), params)
    return hit and hit.Instance.Parent
end

local function damagePlayer(entity, humanoid)
    if humanoid.Health <= 0 then return end
    if tick() - entity.LastRespawn <= (player:GetAttribute("SpawnProtection") or 5) then return end
    local newHealth = math.clamp(humanoid.Health - entity.Config.Damage.Amount, 0, humanoid.MaxHealth)
    humanoid.Health = newHealth
    task.spawn(entity.RunCallback, entity, "OnDamagePlayer", newHealth)
    if newHealth <= 0 then
        local stats = ReplicatedStorage:FindFirstChild("GameStats")
        local targetStats = stats and stats:FindFirstChild("Player_" .. player.Name)
        local total = targetStats and targetStats:FindFirstChild("Total")
        local cause = total and total:FindFirstChild("DeathCause")
        if cause then cause.Value = entity.Config.Death.Cause end
    end
end

local function monitor(entity)
    local model = entity.Model
    local cfg = entity.Config.Damage
    while entity:IsAlive() do
        task.wait()
        if not entity:IsAlive() then return end
        if not model:GetAttribute("Paused") then
            local origin = model:GetPivot().Position
            local room = roomAtPoint(origin)
            local roomIndex = room and tonumber(room.Name)
            if roomIndex and roomIndex >= 0 and roomIndex ~= model:GetAttribute("LastEnteredRoom") then
                model:SetAttribute("LastEnteredRoom", roomIndex)
                local history = model:FindFirstChild("RoomsEntered")
                if history then history:SetAttribute(room.Name, true) end
            end
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local root = character and (character.PrimaryPart or character:FindFirstChildWhichIsA("BasePart", true))
            if cfg.Enabled and cfg.Range > 0 and humanoid and humanoid.Health > 0 and root
                and (not character:GetAttribute("Hiding") or cfg.IgnoreHiding)
                and model:GetAttribute("Damage") and not model:GetAttribute("BeingBanished")
                and (root.Position - origin).Magnitude <= cfg.Range
                and hasLineOfSight(model, character, origin, root.Position) then
                model:SetAttribute("Damage", false)
                damagePlayer(entity, humanoid)
            end
        end
    end
end

local Spawner = {}

function Spawner:Create(config)
    local model = config.Entity.Asset
    if not validAsset(model, ASSETS.Model) then return nil end
    local root = getBasePart(model)
    root.Anchored = true
    model.PrimaryPart = root
    model.Name = config.Entity.Name
    config.Movement.Speed = config.Movement.Speed * 65 / 100
    for name, value in pairs({
        Running = false, CustomEntity = true, Paused = false, BeingBanished = false,
        Despawning = false, Damage = true, LastEnteredRoom = -1,
    }) do
        model:SetAttribute(name, value)
    end
    local history = Instance.new("Configuration")
    history.Name = "RoomsEntered"
    history.Parent = model

    player:SetAttribute("SpawnProtection", 5)
    local entity = {Model = model, Config = config, Callbacks = {}, LastRespawn = tick() - 5}
    local respawn = player.CharacterAdded:Connect(function()
        entity.LastRespawn = tick()
    end)

    function entity:SetCallback(name, callback)
        self.Callbacks[name] = callback
    end

    function entity:RunCallback(name, ...)
        local callback = self.Callbacks[name]
        if callback then
            local ok, err = pcall(callback, ...)
            if not ok then
                env.DeerLastError = name .. ": " .. tostring(err)
                note(env.DeerLastError)
            end
        end
    end

    function entity:IsAlive()
        return model.Parent ~= nil
    end

    function entity:Despawn()
        if self.Cleaned then return end
        self.Cleaned = true
        model:SetAttribute("Despawning", true)
        self:RunCallback("OnDespawning")
        respawn:Disconnect()
        if model.Parent then model:Destroy() end
        if env.DeerStatus ~= "Failed" then env.DeerStatus = "Finished" end
    end

    function entity:Run()
        if model:GetAttribute("Running") then return end
        model:SetAttribute("Running", true)
        env.DeerStatus = "Finding spawn room"
        local startRoom, spawnPoint
        local deadline = os.clock() + 10
        repeat
            for _, room in ipairs(currentRooms:GetChildren()) do
                local point = room:FindFirstChild("RoomEntrance")
                if point and point:IsA("BasePart") then
                    startRoom, spawnPoint = room, point
                    break
                end
            end
            if not spawnPoint then task.wait(0.25) end
        until spawnPoint or os.clock() >= deadline
        if not spawnPoint then
            fail("RoomEntrance not found.")
            respawn:Disconnect()
            model:Destroy()
            return
        end

        model:PivotTo(spawnPoint.CFrame + Vector3.new(0, config.Entity.HeightOffset, 0))
        model.Parent = workspace
        env.DeerStatus = "Spawned in room " .. startRoom.Name
        task.spawn(self.RunCallback, self, "OnSpawned")
        task.wait(config.Movement.Delay)
        if not self:IsAlive() then self:Despawn(); return end
        env.DeerStatus = "Moving"
        task.spawn(self.RunCallback, self, "OnStartMoving")

        task.spawn(function()
            local ok, err = pcall(monitor, self)
            if not ok then note("Damage monitor: " .. tostring(err)) end
        end)
        task.spawn(function()
            local ok, err = pcall(function()
                local path = collectPath(config)
                if #path == 0 then
                    fail("No valid Deer path nodes.")
                    return
                end
                if not traverse(self, path, false) then return end
                if config.Rebounding.Enabled then
                    local count = math.random(config.Rebounding.Min, config.Rebounding.Max)
                    for rebound = 1, count do
                        task.wait(config.Rebounding.Delay)
                        if not self:IsAlive() then return end
                        model:SetAttribute("Damage", true)
                        task.spawn(self.RunCallback, self, "OnRebounding", true)
                        if not traverse(self, path, true) then return end
                        task.spawn(self.RunCallback, self, "OnRebounding", false)
                        if rebound < count then
                            task.wait(config.Rebounding.Delay)
                            path = collectPath(config)
                            model:SetAttribute("Damage", true)
                            task.spawn(self.RunCallback, self, "OnRebounding", true)
                            if not traverse(self, path, false) then return end
                            task.spawn(self.RunCallback, self, "OnRebounding", false)
                        end
                    end
                end
            end)
            if not ok then fail("Movement: " .. tostring(err)) end
            self:Despawn()
        end)
    end
    return entity
end

if not env._internal_vynixu_entity_spawner then
    env._internal_vynixu_entity_spawner = true
    workspace.DescendantRemoving:Connect(function(instance)
        if instance.Name == "PathfindNodes" then
            local rooms = currentRooms:GetChildren()
            local latest = rooms[#rooms]
            if latest then
                local clone = instance:Clone()
                if clone then clone.Parent = latest end
            end
        end
    end)
end

local function startDeer()
    env.DeerStatus = "Loading Deer model"
    local deerModel = loadAsset(ASSETS.Model)
    if not deerModel then
        local details = env.DeerLoadDetails
        fail("Could not load Deer model. " .. (details[#details] or "No compatible model."))
        return
    end

		local gitSoundTemp2 = __GetHardCoreSound("DeerCall")

local blaSound = Instance.new("Sound")
		blaSound.SoundId = gitSoundTemp2.SoundId
		blaSound.PlaybackSpeed = 1
		blaSound.Looped = false
		blaSound.TimePosition = 5
		blaSound.Volume = 1
		blaSound.RollOffMaxDistance = 50

local flickerConnection
if not env.CeaseToDeer then
    local modules = ReplicatedStorage:FindFirstChild("ModulesClient")
    local moduleScript = modules and modules:FindFirstChild("Module_Events")
    local ok, Module_Events = false, nil
    if moduleScript then ok, Module_Events = pcall(require, moduleScript) end
    if ok and Module_Events and type(Module_Events.flicker) == "function" then
        env.IsAllRoomsFlickering = true
        local function FlickerRoomLoop(room)
            task.spawn(function()
                while env.IsAllRoomsFlickering and room.Parent do
                    if room:IsA("Model") then Module_Events.flicker(room, 1) end
                    task.wait(1)
                end
            end)
        end
        for _, room in ipairs(currentRooms:GetChildren()) do
            if room:IsA("Model") then FlickerRoomLoop(room) end
        end
        flickerConnection = currentRooms.ChildAdded:Connect(function(room)
            if room:IsA("Model") and env.IsAllRoomsFlickering then
                task.wait(0.5)
                if env.IsAllRoomsFlickering then FlickerRoomLoop(room) end
            end
        end)
    else
        note("Module_Events.flicker unavailable.")
    end
end

local entity = Spawner:Create({
	Entity = {
		Name = "A60ButDeer",
		Asset = deerModel,
		HeightOffset = 0
	},
	Movement = {
		Speed = 33,
		Delay = 0,
		Reversed = false
	},
	Rebounding = {
		Enabled = true,
		Type = "Ambush",
		Min = 1,
		Max = 1,
		Delay = 0
	},
	Damage = {
		Enabled = damage,
		Range = 15,
		Amount = 125,
        IgnoreHiding = false
	},
	Death = {
		Cause = "Multi Monster"
	}
})

if not entity then
    fail("Could not create Deer entity.")
    deerModel:Destroy()
    return
end

entity:SetCallback("OnSpawned", function()

	local Model = entity.Model
	local partneeded = visualPart(Model)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local TargetPart

if Model:IsA("BasePart") then
	TargetPart = Model
else
	TargetPart = Model:FindFirstChildWhichIsA(
		"BasePart",
		true
	)
end

if not TargetPart then
	return
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "CensorBoxGui"
Gui.IgnoreGuiInset = true
Gui.ResetOnSpawn = false
Gui.Parent = LPlayer:WaitForChild("PlayerGui")

local CensorBox = Instance.new("Frame")
CensorBox.Name = "CensorBox"
CensorBox.AnchorPoint = Vector2.new(0.5, 0.5)
CensorBox.BackgroundColor3 = Color3.new(0, 0, 0)
CensorBox.BorderSizePixel = 0
CensorBox.Visible = true
CensorBox.Parent = Gui

local BaseDistance = 25
local BaseSize = 100

local CensorConnection

CensorConnection = RunService.RenderStepped:Connect(function()

	if not Model
		or not Model.Parent
		or not TargetPart
		or not TargetPart.Parent
		or not Camera
		or not Camera.Parent then

		CensorConnection:Disconnect()
		CensorConnection = nil

		return
	end

	local ScreenPosition =
		Camera:WorldToViewportPoint(
			TargetPart.Position
		)

	if ScreenPosition.Z <= 0 then
		CensorBox.Visible = false
		return
	end

	CensorBox.Visible = true

	CensorBox.Position = UDim2.fromOffset(
		ScreenPosition.X,
		ScreenPosition.Y
	)

	local Distance =
		(Camera.CFrame.Position - TargetPart.Position).Magnitude

	local Scale =
		BaseDistance / math.max(Distance, 0.1)

	Scale = math.clamp(
		Scale,
		0.15,
		3
	)

	local Size = BaseSize * Scale

	CensorBox.Size = UDim2.fromOffset(
		Size,
		Size
	)
end)

task.spawn(function()

	while Model
		and Model.Parent
		and TargetPart
		and TargetPart.Parent do

		task.wait(0.1)

		if not Model
			or not Model.Parent
			or not TargetPart
			or not TargetPart.Parent then

			break
		end

		local Offset = Vector3.new(
			math.random(-400, 400) / 100,
			math.random(-400, 400) / 100,
			math.random(-400, 400) / 100
		)

		if Offset.Magnitude > 4 then
			Offset = Offset.Unit * 4
		end

		local RandomWorldPosition =
			TargetPart.Position + Offset

		local ScreenPosition =
			Camera:WorldToViewportPoint(
				RandomWorldPosition
			)

		if ScreenPosition.Z > 0 then

			local Distance =
				(Camera.CFrame.Position - RandomWorldPosition).Magnitude

			local Scale =
				BaseDistance / math.max(Distance, 0.1)

			Scale = math.clamp(
				Scale,
				0.15,
				3
			)

			local MainSize =
				BaseSize * Scale

			local CensorClone =
				CensorBox:Clone()

			CensorClone.Name =
				"CensorBoxSecondary"

			CensorClone.Size =
				UDim2.fromOffset(
					MainSize / 1.5,
					MainSize / 1.5
				)

			CensorClone.Position =
				UDim2.fromOffset(
					ScreenPosition.X,
					ScreenPosition.Y
				)

			CensorClone.Visible = true
			CensorClone.Parent = Gui

			task.delay(0.3, function()

				if CensorClone
					and CensorClone.Parent then

					CensorClone:Destroy()
				end
			end)
		end
	end
end)

task.spawn(function()

	while Model
		and Model.Parent
		and TargetPart
		and TargetPart.Parent do

		task.wait(0.1)
	end

	if CensorConnection then
		CensorConnection:Disconnect()
		CensorConnection = nil
	end

	if Gui and Gui.Parent then
		Gui:Destroy()
	end
end)

	for _, Obj in ipairs(Model:GetDescendants()) do
		if Obj:IsA("Sound") then
			Obj.Volume = 0
			elseif Obj:IsA("PointLight") then
			Obj.Range = 10
		end
	end

		blaSound.Parent = partneeded
	blaSound:Play()

    local SoundBox = loadAsset(ASSETS.SoundBox)

	if not SoundBox then
        note("Deer SoundBox unavailable; DeerCall remains active.")
		return
	end
    if not Model.Parent then
        SoundBox:Destroy()
        return
    end

	local Target = Model:FindFirstChildWhichIsA("BasePart", true)

	if not Target then
		SoundBox:Destroy()
		return
	end

	SoundBox.Parent = Target

	if SoundBox:IsA("Model") then
		SoundBox:PivotTo(Target.CFrame)
	elseif SoundBox:IsA("BasePart") then
		SoundBox.CFrame = Target.CFrame
	end

	if SoundBox:IsA("Model") then
		for _, Obj in ipairs(SoundBox:GetDescendants()) do
			if Obj:IsA("BasePart") then
				Obj.Anchored = false

				local Weld = Instance.new("WeldConstraint")
				Weld.Part0 = Target
				Weld.Part1 = Obj
				Weld.Parent = Obj
			end
		end
	elseif SoundBox:IsA("BasePart") then
		SoundBox.Anchored = false

		local Weld = Instance.new("WeldConstraint")
		Weld.Part0 = Target
		Weld.Part1 = SoundBox
		Weld.Parent = SoundBox
	end
end)

entity:SetCallback("OnStartMoving", function()

task.wait(9)
env.DeerMimicHere = false
end)

entity:SetCallback("OnDespawning", function()

    env.IsAllRoomsFlickering = false
    if flickerConnection then
        flickerConnection:Disconnect()
        flickerConnection = nil
    end
end)

entity:SetCallback("OnDamagePlayer", function(newHealth)
    if newHealth <= 0 then env.MultiKilled = true end
end)

entity:Run()
end

local ok, err = xpcall(startDeer, function(message) return tostring(message) end)
if not ok then fail("Spawner: " .. tostring(err)) end
end

function entityBehaviors.MRB()
local ASSETS = {
    Entity = {
        Name = "MultimonsterFace",
        URL = "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/MultimonsterFace%20(1).rbxm?raw=true",
        File = "Rebound_MultimonsterFace.rbxm",
    },
    SoundBox = {
        Name = "ReboundSoundBox",
        URL = "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Place_6839171747_Part_ReboundSoundBox_1789756171.txt",
        File = "ReboundSoundBox.txt",
    },
}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
if not player then return end
local env = type(getgenv) == "function" and getgenv() or _G
env.ReboundLastError = nil

local function readModelFile(filename)
    if type(getcustomasset) ~= "function" then return nil end
    local ok, result = pcall(function()
        return game:GetObjects(getcustomasset(filename))[1]
    end)
    if ok then return result end
    return nil
end

local function validAsset(instance, modelOnly)
    if not instance then return false end
    if instance:IsA("Model") then
        return instance.PrimaryPart ~= nil or instance:FindFirstChildWhichIsA("BasePart", true) ~= nil
    end
    return not modelOnly and instance:IsA("BasePart")
end

local function loadAsset(spec, modelOnly)
    if type(isfile) == "function" then
        local ok, found = pcall(isfile, spec.File)
        if ok and found then
            local asset = readModelFile(spec.File)
            if validAsset(asset, modelOnly) then return asset end
            if asset then asset:Destroy() end
        end
    end
    if type(writefile) == "function" and type(getcustomasset) == "function" then
        local ok, result = pcall(function()
            local data = game:HttpGet(spec.URL)
            if type(data) ~= "string" or #data == 0 then return nil end
            writefile(spec.File, data)
            return readModelFile(spec.File)
        end)
        if ok and validAsset(result, modelOnly) then return result end
        if ok and result then result:Destroy() end
    end
    local stored = ReplicatedStorage:FindFirstChild(spec.Name, true)
    if validAsset(stored, modelOnly) then return stored:Clone() end
    env.ReboundLastError = "Model loading failed: " .. spec.Name
    return nil
end

local hardCore = workspace:WaitForChild("HardCoreSound", 10)
local currentRooms = workspace:WaitForChild("CurrentRooms", 10)
local playerGui = player:WaitForChild("PlayerGui", 10)
if not hardCore or not currentRooms or not playerGui then
    env.ReboundLastError = "HardCoreSound, CurrentRooms or PlayerGui not found."
    return
end

local function playTween(obj, duration, goal, style, direction)
    local tween = TweenService:Create(obj, TweenInfo.new(
        duration, style or Enum.EasingStyle.Linear, direction or Enum.EasingDirection.InOut
    ), goal)
    tween:Play()
    return tween
end

local function light(tim, color0, color1)
    local info = TweenInfo.new(tim, Enum.EasingStyle.Linear)
    for _, lamp in pairs(currentRooms:GetDescendants()) do
        if lamp:IsA("Light") or lamp:IsA("SurfaceLight") or lamp:IsA("SpotLight") then
            TweenService:Create(lamp, info, {Color = color1}):Play()
        end
        if lamp:IsA("MeshPart") and lamp.Material == Enum.Material.Neon and lamp.Name ~= "Skybox" then
            TweenService:Create(lamp, info, {Color = color0}):Play()
        end
    end
end

local damage = not env.God
local reboundColor = Instance.new("ColorCorrectionEffect")
reboundColor.Name = "Bla"
reboundColor.TintColor = Color3.fromRGB(65, 138, 255)
reboundColor.Saturation = -0.7
reboundColor.Contrast = 0.2
reboundColor.Parent = Lighting
Debris:AddItem(reboundColor, 24)
TweenService:Create(reboundColor, TweenInfo.new(15), {
    TintColor = Color3.fromRGB(255, 255, 255), Saturation = 0, Contrast = 0,
}):Play()

local mainColorCorrection = Instance.new("ColorCorrectionEffect")
mainColorCorrection.Name = "MainColorCorrection"
mainColorCorrection.TintColor = Color3.fromRGB(255, 255, 255)
mainColorCorrection.Parent = Lighting
TweenService:Create(mainColorCorrection, TweenInfo.new(5), {
    TintColor = Color3.fromRGB(255, 255, 255),
}):Play()

local themeTemplate = hardCore:FindFirstChild("ReboundTheme")
local theme = Instance.new("Sound")
if themeTemplate and themeTemplate:IsA("Sound") then theme.SoundId = themeTemplate.SoundId end
theme.PlaybackSpeed = 1
theme.Parent = workspace
theme.Looped = false
theme.RollOffMaxDistance = 1000000000
theme.Volume = 4
theme:Play()

local CameraShaker = require(ReplicatedStorage:WaitForChild("CameraShaker"))
local camera = workspace.CurrentCamera
local initialShake = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(offset)
    camera.CFrame = camera.CFrame * offset
end)
initialShake:Start()
initialShake:ShakeOnce(13, 4, 0.1, 6, 2, 0.5)

task.spawn(function()
    light(2, Color3.fromRGB(127, 212, 255), Color3.fromRGB(0, 138, 255))
end)

local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character.PrimaryPart or character:FindFirstChildWhichIsA("BasePart", true)
local mainUI = playerGui:WaitForChild("MainUI", 10)
local initiator = mainUI and mainUI:WaitForChild("Initiator", 10)
local mainGameScript = initiator and initiator:WaitForChild("Main_Game", 10)
if not rootPart or not mainGameScript then
    env.ReboundLastError = "Character or Main_Game module not found."
    return
end
local mainGame = require(mainGameScript)
local gameStats = ReplicatedStorage:FindFirstChild("GameStats")
player:SetAttribute("SpawnProtection", 5)
local lastRespawn = tick() - player:GetAttribute("SpawnProtection")

local respawnConnection = player.CharacterAdded:Connect(function(char)
    lastRespawn = tick()
    character = char
    humanoid = char:WaitForChild("Humanoid")
    rootPart = char.PrimaryPart or char:FindFirstChildWhichIsA("BasePart", true)
    mainGame = require(playerGui:WaitForChild("MainUI").Initiator.Main_Game)
end)

local function copyTable(source)
    local result = {}
    for key, value in pairs(source) do
        result[key] = type(value) == "table" and copyTable(value) or value
    end
    return result
end

local function roomAtPoint(position)
    local parts = {}
    for _, room in ipairs(currentRooms:GetChildren()) do
        local base = room:FindFirstChild(room.Name)
        if base then parts[#parts + 1] = base end
    end
    if #parts == 0 then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = parts
    params.CollisionGroup = "BaseCheck"
    local hit = workspace:Raycast(position, Vector3.new(0, -100, 0), params)
    if hit then
        for _, room in ipairs(currentRooms:GetChildren()) do
            if hit.Instance.Parent == room then return room end
        end
    end
    return nil
end

local function getRoomNodes(room, reversed)
    local nodes = {}
    local entrance = room:FindFirstChild("RoomEntrance")
    if entrance and entrance:IsA("BasePart") then
        nodes[#nodes + 1] = {
            Number = 0,
            CFrame = entrance.CFrame - Vector3.new(0, 3, 0),
        }
    end
    local folder = room:FindFirstChild("PathfindNodes")
    if folder then
        for _, item in ipairs(folder:GetChildren()) do
            if item:IsA("BasePart") and tonumber(item.Name) then
                nodes[#nodes + 1] = {Number = tonumber(item.Name), Part = item}
            end
        end
    end
    local exit = room:FindFirstChild("RoomExit")
    if exit and exit:IsA("BasePart") then
        nodes[#nodes + 1] = {
            Number = #nodes + 1,
            CFrame = exit.CFrame - Vector3.new(0, 3, 0),
        }
    end
    table.sort(nodes, function(a, b)
        if reversed then return a.Number > b.Number end
        return a.Number < b.Number
    end)
    return nodes
end

local function collectPath(config)
    local list = currentRooms:GetChildren()
    local result = {}
    local reversed = config.Movement.Reversed
    local first = reversed and #list or 1
    local last = reversed and 1 or #list
    local step = reversed and -1 or 1
    for i = first, last, step do
        local room = list[i]
        if room then
            for _, node in ipairs(getRoomNodes(room, reversed)) do
                result[#result + 1] = node
            end
        end
    end
    return result
end

local function hasLineOfSight(model, origin, destination, range)
    if (destination - origin).Magnitude > range then return false end
    local ignored = {character, model}
    for _, spot in ipairs(CollectionService:GetTagged("HidingSpot")) do
        ignored[#ignored + 1] = spot
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignored
    return workspace:Raycast(origin, destination - origin, params) == nil
end

local function moveTo(entity, destination, speed)
    local model = entity.Model
    while entity:IsAlive() do
        local _, deltaTime = RunService.Stepped:Wait()
        if not entity:IsAlive() then return false end
        if not model:GetAttribute("Paused") then
            local frame = model:GetPivot()
            local difference = destination.Position - frame.Position
            local distance = difference.Magnitude
            if distance <= 0.1 then return true end
            model:PivotTo(frame + difference.Unit * math.min(deltaTime * speed, distance))
        end
    end
    return false
end

local function damagePlayer(entity, amount)
    if not humanoid or humanoid.Health <= 0 then return false end
    if tick() - lastRespawn <= (player:GetAttribute("SpawnProtection") or 5) then return false end
    local value = amount or entity.Config.Damage.Amount
    local newHealth = math.clamp(humanoid.Health - value, 0, humanoid.MaxHealth)
    humanoid.Health = newHealth
    task.spawn(entity.RunCallback, entity, "OnDamagePlayer", newHealth)
    if newHealth == 0 then
        local cause = entity.Config.Death.Cause
        if type(cause) == "string" and cause ~= "" and gameStats then
            local stats = gameStats:FindFirstChild("Player_" .. player.Name)
            local total = stats and stats:FindFirstChild("Total")
            local deathCause = total and total:FindFirstChild("DeathCause")
            if deathCause then deathCause.Value = cause end
        end
    end
    return true
end

local function monitor(entity)
    local model = entity.Model
    local config = entity.Config
    while entity:IsAlive() do
        task.wait()
        if not entity:IsAlive() then return end
        if not model:GetAttribute("Paused") and humanoid and rootPart and rootPart.Parent then
            local origin = model:GetPivot().Position
            local playerPosition = rootPart.Position
            local distance = (playerPosition - origin).Magnitude
            local inSight = hasLineOfSight(model, origin, playerPosition, config.Damage.Range)

            local room = roomAtPoint(origin)
            local index = room and tonumber(room.Name)
            if index and index >= 0 and index ~= model:GetAttribute("LastEnteredRoom") then
                model:SetAttribute("LastEnteredRoom", index)
                local roomHistory = model:FindFirstChild("RoomsEntered")
                if roomHistory then
                    local firstTime = roomHistory:GetAttribute(room.Name) == nil
                    task.spawn(entity.RunCallback, entity, "OnEnterRoom", room, firstTime)
                    if firstTime then roomHistory:SetAttribute(room.Name, true) end
                end
            end

            local damageConfig = config.Damage
            local hiding = character:GetAttribute("Hiding") == true
            local eligible = damageConfig.Enabled and damageConfig.Range > 0
                and humanoid.Health > 0 and not model:GetAttribute("BeingBanished")
                and distance <= damageConfig.Range and inSight
            local skipped = eligible and hiding

            if not eligible or hiding then
                if not model:GetAttribute("Damage") then
                    model:SetAttribute("Damage", true)
                end
            elseif model:GetAttribute("Damage") then
                if damagePlayer(entity, damageConfig.Amount) then
                    model:SetAttribute("Damage", false)
                end
            end

            local shake = config.CameraShake
            if not skipped and entity:IsAlive() and shake.Enabled and distance <= shake.Range then
                local multiplier = (shake.Range - distance) / shake.Range
                mainGame.camShaker:ShakeOnce(shake.Values[1] * multiplier, shake.Values[2] * multiplier,
                    shake.Values[3], shake.Values[4])
            end
        end
    end
end

local Spawner = {ActiveEntities = {}}

function Spawner:Create(config)
    local model = config.Entity.Asset
    if not validAsset(model, true) then return nil end
    local localConfig = copyTable(config)
    localConfig.Movement.Speed = 65 * config.Movement.Speed / 100
    local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
    if not part then return nil end
    part.Anchored = true
    model.PrimaryPart = part
    model.Name = config.Entity.Name
    for name, value in pairs({
        Running = false, CustomEntity = true, Paused = false, BeingBanished = false,
        Despawning = false, Damage = true, LastEnteredRoom = -1,
    }) do
        model:SetAttribute(name, value)
    end
    local history = Instance.new("Configuration")
    history.Name = "RoomsEntered"
    history.Parent = model
    local entity = {Model = model, Config = localConfig, Debug = {}}
    function entity:SetCallback(name, callback)
        self.Debug[name] = callback
    end
    function entity:RunCallback(name, ...)
        local callback = self.Debug[name]
        if type(callback) == "function" then
            local ok, err = pcall(callback, ...)
            if not ok then env.ReboundLastError = tostring(err) end
        end
    end
    function entity:IsAlive()
        return self.Model and self.Model.Parent ~= nil
    end
    function entity:Pause()
        if self:IsAlive() then self.Model:SetAttribute("Paused", true) end
    end
    function entity:Resume()
        if self:IsAlive() then self.Model:SetAttribute("Paused", false) end
    end
    function entity:Despawn()
        if self:IsAlive() then self.Model:Destroy() end
        local index = table.find(Spawner.ActiveEntities, self)
        if index then table.remove(Spawner.ActiveEntities, index) end
        task.spawn(self.RunCallback, self, "OnDespawned")
    end
    function entity:Run(copyEntity)
        Spawner:Run(self, copyEntity)
    end
    return entity
end

local function traverse(entity, path, backwards)
    local config = entity.Config
    local start = backwards and #path or 1
    local finish = backwards and 1 or #path
    local step = backwards and -1 or 1
    for i = start, finish, step do
        if not entity:IsAlive() then return false end
        local node = path[i]
        local frame = node.Part and node.Part.CFrame or node.CFrame
        if frame then
            local destination = frame + Vector3.new(0, 3 + config.Entity.HeightOffset, 0)
            if not moveTo(entity, destination, config.Movement.Speed) then return false end
        end
    end
    return true
end

function Spawner:Run(entity, copyEntity)
    if copyEntity == true then
        return self:Run(copyTable(entity), false)
    end
    local model = entity.Model
    local config = entity.Config
    if model:GetAttribute("Running") then return end
    local list = currentRooms:GetChildren()
    local spawnRoom = config.Movement.Reversed and list[#list] or list[1]
    local spawnPoint = spawnRoom and spawnRoom:FindFirstChild(config.Movement.Reversed and "RoomExit" or "RoomEntrance")
    if not spawnPoint or not spawnPoint:IsA("BasePart") then
        env.ReboundLastError = "No starting room entrance/exit found."
        model:Destroy()
        respawnConnection:Disconnect()
        return
    end
    model:SetAttribute("Running", true)
    self.ActiveEntities[#self.ActiveEntities + 1] = entity
    model:PivotTo(spawnPoint.CFrame + Vector3.new(0, config.Entity.HeightOffset, 0))
    model.Parent = workspace
    task.spawn(entity.RunCallback, entity, "OnSpawned")
    task.wait(config.Movement.Delay)
    if not entity:IsAlive() then return end
    task.spawn(entity.RunCallback, entity, "OnStartMoving")
    task.spawn(function()
        local ok, err = pcall(monitor, entity)
        if not ok then
            env.ReboundLastError = tostring(err)
            entity:Resume()
        end
    end)
    task.spawn(function()
        local ok, err = pcall(function()
            local path = collectPath(config)
            if not traverse(entity, path, false) then return end
            if config.Rebounding.Enabled then
                local times = math.random(config.Rebounding.Min, config.Rebounding.Max)
                for count = 1, times do
                    task.wait(config.Rebounding.Delay)
                    if not entity:IsAlive() then return end
                    model:SetAttribute("Damage", true)
                    task.spawn(entity.RunCallback, entity, "OnRebounding", true)
                    if not traverse(entity, path, true) then return end
                    task.spawn(entity.RunCallback, entity, "OnRebounding", false)
                    task.wait(config.Rebounding.Delay)
                    if not entity:IsAlive() then return end
                    model:SetAttribute("Damage", true)
                    task.spawn(entity.RunCallback, entity, "OnRebounding", true)
                    path = collectPath(config)
                    if not traverse(entity, path, false) then return end
                    task.spawn(entity.RunCallback, entity, "OnRebounding", false)
                    if count < times then task.wait(config.Rebounding.Delay) end
                end
            end
            if entity:IsAlive() and not model:GetAttribute("Despawning") then
                model:SetAttribute("Despawning", true)
                task.spawn(entity.RunCallback, entity, "OnDespawning")
                moveTo(entity, model:GetPivot() - Vector3.new(0, 300, 0), config.Movement.Speed)
            end
        end)
        if not ok then env.ReboundLastError = tostring(err) end
        entity:Despawn()
        respawnConnection:Disconnect()
    end)
end

if not env._internal_vynixu_entity_spawner then
    env._internal_vynixu_entity_spawner = true
    workspace.DescendantRemoving:Connect(function(instance)
        if instance.Name == "PathfindNodes" then
            local list = currentRooms:GetChildren()
            local latest = list[#list]
            if latest then
                local copy = instance:Clone()
                copy.Parent = latest
            end
        end
    end)
end

local reboundModel = loadAsset(ASSETS.Entity, true)
if not reboundModel then
    respawnConnection:Disconnect()
    return
end

local entity = Spawner:Create({
    Entity = {
        Name = "A60ButRebound",
        Asset = reboundModel,
        HeightOffset = 3,
    },
    CameraShake = {
        Enabled = true,
        Range = 100,
        Values = {7.5, 15, 0.1, 2},
    },
    Movement = {
        Speed = 180,
        Delay = 3,
        Reversed = true,
    },
    Rebounding = {
        Enabled = true,
        Type = "Ambush",
        Min = 1,
        Max = 1,
        Delay = 0,
    },
    Damage = {
        Enabled = damage,
        Range = 40,
        Amount = 200,
    },
    Death = {
        Type = "Guiding",
        Hints = {},
        Cause = "",
    },
})
if not entity then
    env.ReboundLastError = "Unable to create Rebound entity."
    reboundModel:Destroy()
    respawnConnection:Disconnect()
    return
end

entity:SetCallback("OnSpawned", function()
    local model = entity.Model
    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("Sound") then obj.Volume = 0 end
    end

    local soundBox = loadAsset(ASSETS.SoundBox, false)
    if not soundBox then return end
    local target = model:FindFirstChildWhichIsA("BasePart", true)
    if not target or not model.Parent then
        soundBox:Destroy()
        return
    end
    soundBox.Parent = target
    if soundBox:IsA("Model") then
        soundBox:PivotTo(target.CFrame)
        for _, obj in ipairs(soundBox:GetDescendants()) do
            if obj:IsA("BasePart") then
                obj.Anchored = false
                local weld = Instance.new("WeldConstraint")
                weld.Part0 = target
                weld.Part1 = obj
                weld.Parent = obj
            end
        end
    elseif soundBox:IsA("BasePart") then
        soundBox.CFrame = target.CFrame
        soundBox.Anchored = false
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = target
        weld.Part1 = soundBox
        weld.Parent = soundBox
    end
end)

entity:SetCallback("OnEnterRoom", function(room, firstTime)
    if firstTime == true then
        entity.Config.Movement.Speed = entity.Config.Movement.Speed * 1.1
    end
end)

local function flash()
    local guiParent = player:FindFirstChild("PlayerGui")
    if not guiParent then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "ReboundDoorFlash"
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999998
    gui.Parent = guiParent
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundColor3 = Color3.fromRGB(0, 102, 255)
    frame.BackgroundTransparency = 0
    frame.BorderSizePixel = 0
    frame.Parent = gui
    local fade = playTween(frame, 0.6, {BackgroundTransparency = 1},
        Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
    fade.Completed:Wait()
    gui:Destroy()
end

entity:SetCallback("OnRebounding", function(startOfRebound)
    if startOfRebound == true then
        entity.Config.Movement.Speed = entity.Config.Movement.Speed + 50
    end
    flash()
end)

entity:SetCallback("OnDamagePlayer", function(newHealth)
    if newHealth <= 0 then
        local char = player.Character or player.CharacterAdded:Wait()
        if char:GetAttribute("Hiding") ~= true then
            env.MultiKilled = true
            char:WaitForChild("Humanoid").Health = 0
        end
    end
end)

entity:Run(true)
end

function entityBehaviors.MR()
local ASSETS = {
    Ripper = {
        Name = "A60Real",
        Id = nil,
        Files = {"A60Real.txt", "A60Real.rbxm", "A60Real.rbxmx"},
        DownloadUrl = "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Place_131351567799504_Model_A60Real_1789050841.txt",
        DownloadFile = "Ripper_A60Real.rbxmx",
    },
}

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local env = type(getgenv) == "function" and getgenv() or _G
if not player then return end

local function getModel(spec)
    if spec.DownloadFile and type(isfile) == "function" and type(getcustomasset) == "function" then
        local ok, result = pcall(function()
            if isfile(spec.DownloadFile) then
                return game:GetObjects(getcustomasset(spec.DownloadFile))[1]
            end
        end)
        if ok and result and result:IsA("Model") then
            local root = result.PrimaryPart or result:FindFirstChildWhichIsA("BasePart", true)
            local rush = result:FindFirstChild("RushNew")
            if root and rush and rush:IsA("BasePart") then return result end
        end
        if ok and result then result:Destroy() end
    end
    if spec.DownloadUrl and type(writefile) == "function" and type(getcustomasset) == "function" then
        local ok, result = pcall(function()
            local data = game:HttpGet(spec.DownloadUrl)
            if type(data) ~= "string" or #data == 0 then return nil end
            writefile(spec.DownloadFile, data)
            return game:GetObjects(getcustomasset(spec.DownloadFile))[1]
        end)
        if ok and result and result:IsA("Model") then return result end
        if ok and result then result:Destroy() end
    end
    local existing = RS:FindFirstChild(spec.Name, true)
    if existing and existing:IsA("Model") then
        return existing:Clone()
    end
    if spec.Id then
        local ok, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(spec.Id))[1]
        end)
        if ok and result and result:IsA("Model") then return result end
    end
    if type(isfile) == "function" and type(getcustomasset) == "function" then
        for _, filename in ipairs(spec.Files) do
            local ok, result = pcall(function()
                if isfile(filename) then
                    return game:GetObjects(getcustomasset(filename))[1]
                end
            end)
            if ok and result and result:IsA("Model") then return result end
        end
    end
    return nil
end

env.RipperLastError = nil
local model = getModel(ASSETS.Ripper)
if not model then
    env.RipperLastError = "Missing A60Real model. Check the GitHub download or supply a local model."
    return
end

local rooms = workspace:WaitForChild("CurrentRooms", 10)
local hardCoreSounds = workspace:WaitForChild("HardCoreSound", 10)
local gameData = RS:WaitForChild("GameData", 10)
local latestRoom = gameData and gameData:WaitForChild("LatestRoom", 10)
local playerGui = player:WaitForChild("PlayerGui", 10)
local modulesClient = RS:FindFirstChild("ModulesClient")
local moduleEventsScript = modulesClient and modulesClient:FindFirstChild("Module_Events")
local mainUI = playerGui and playerGui:FindFirstChild("MainUI")
local initiator = mainUI and mainUI:FindFirstChild("Initiator")
local mainGameScript = initiator and initiator:FindFirstChild("Main_Game")
if not rooms or not hardCoreSounds or not latestRoom or not moduleEventsScript or not mainGameScript then
    env.RipperLastError = "Required game folders or local modules are missing."
    model:Destroy()
    return
end

local okEvents, moduleEvents = pcall(require, moduleEventsScript)
local okMain, mainGame = pcall(require, mainGameScript)
if not okEvents or not okMain or not mainGame.camShaker then
    env.RipperLastError = "Could not load the game's local event or camera modules."
    model:Destroy()
    return
end

local CONFIG = {
    Name = "A60ButRipper",
    MovementDelay = 3,
    Speed = 65 * 180 / 100,
    Height = 4,
    DamageRange = 50,
    DamageAmount = 0.0000000000000001,
    ShakeRange = 100,
    SpawnProtection = 5,
    DoorRange = 8,
    NearSoundRange = 150,
    DeathCause = "Multi Monster",
}

local entityRoot = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
local doorRoot = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart") or entityRoot
local rushPart = model:FindFirstChild("RushNew")
if not entityRoot or not doorRoot or not rushPart or not rushPart:IsA("BasePart") then
    env.RipperLastError = "A60Real model must contain a BasePart and RushNew."
    model:Destroy()
    return
end

model.Name = CONFIG.Name
model.PrimaryPart = entityRoot
entityRoot.Anchored = true
for name, value in pairs({
    Running = false, CustomEntity = true, Paused = false,
    BeingBanished = false, Despawning = false, Damage = true, LastEnteredRoom = -1,
}) do
    model:SetAttribute(name, value)
end
local entered = Instance.new("Configuration")
entered.Name = "RoomsEntered"
entered.Parent = model

local connections = {}
local transientSounds = {}
local ended = false
local doorSequence = false
local allowDamage = not env.God
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local characterRoot = character.PrimaryPart or character:FindFirstChildWhichIsA("BasePart", true)
player:SetAttribute("SpawnProtection", CONFIG.SpawnProtection)
local lastSpawn = tick() - CONFIG.SpawnProtection
local doorShaker

local function track(conn)
    table.insert(connections, conn)
    return conn
end

local function active()
    return not ended and model.Parent ~= nil
end

local function stop()
    if ended then return end
    ended = true
    for _, conn in ipairs(connections) do conn:Disconnect() end
    for _, audio in ipairs(transientSounds) do
        if audio.Parent then audio:Destroy() end
    end
    if doorShaker then pcall(function() doorShaker:Stop() end) end
    pcall(function() model:Destroy() end)
end

track(player.CharacterAdded:Connect(function(nextCharacter)
    lastSpawn = tick()
    character = nextCharacter
    humanoid = character:WaitForChild("Humanoid")
    characterRoot = character.PrimaryPart or character:FindFirstChildWhichIsA("BasePart")
    local ui = playerGui:FindFirstChild("MainUI")
    local init = ui and ui:FindFirstChild("Initiator")
    local gameModule = init and init:FindFirstChild("Main_Game")
    if gameModule then
        local success, updated = pcall(require, gameModule)
        if success then mainGame = updated end
    end
end))

local function makeSound(name, parent, volume, maxDistance)
    local audio = Instance.new("Sound")
    local template = hardCoreSounds:FindFirstChild(name)
    if template and template:IsA("Sound") then audio.SoundId = template.SoundId end
    audio.PlaybackSpeed = 1
    audio.Looped = false
    audio.TimePosition = 0
    audio.Volume = volume
    audio.RollOffMaxDistance = maxDistance
    audio.Parent = parent
    table.insert(transientSounds, audio)
    return audio
end

local function tween(target, duration, goal, style, direction)
    local effect = TweenService:Create(target, TweenInfo.new(duration,
        style or Enum.EasingStyle.Linear, direction or Enum.EasingDirection.InOut), goal)
    effect:Play()
    return effect
end

local function tintRooms()
    if env.RipperMimi then return end
    for _, obj in ipairs(rooms:GetDescendants()) do
        if obj:IsA("Light") then
            tween(obj, 4, {Color = Color3.fromRGB(255, 0, 0)})
        elseif obj:IsA("MeshPart") and obj.Material == Enum.Material.Neon and obj.Name ~= "Skybox" then
            tween(obj, 4, {Color = Color3.fromRGB(85, 0, 0)})
        end
    end
end

local function fadeOut()
    if not active() then return end
    for _, obj in ipairs(model:GetDescendants()) do
        pcall(function()
            if obj:IsA("Sound") then
                tween(obj, 3, {PlaybackSpeed = 0})
            elseif obj:IsA("ParticleEmitter") then
                obj.Enabled = false
                tween(obj, 3, {Rate = 0})
            elseif obj:IsA("Beam") then
                tween(obj, 3, {Brightness = 0, Transparency = NumberSequence.new(1)})
            elseif obj:IsA("Trail") then
                tween(obj, 3, {Transparency = NumberSequence.new(1)})
            elseif obj:IsA("Light") then
                tween(obj, 3, {Brightness = 0})
            end
        end)
    end
    task.wait(3)
    stop()
end

local excludedNames = {
    "wardrobe", "rafter", "bed", "rug", "carpet", "sideroom", "key", "drawer",
    "breaker", "table", "desk", "gold", "dresser", "rift", "chest", "floor", "wall",
    "door", "ceiling", "light", "beam", "model", "chandelier", "window", "curtain",
    "gate", "stairs", "vent", "lattice", "barrelstack", "smoothie", "rolltop", "dupe",
    "boards", "crucifix", "flashlight", "moonfloat", "lockpick", "candle",
    "skeleton key", "fireplace",
}

local function contains(name, text)
    return string.find(string.lower(name), text, 1, true) ~= nil
end

local function ancestorMatches(obj, text)
    local node = obj.Parent
    while node and node ~= rooms do
        if node:IsA("Model") and contains(node.Name, text) then return true end
        node = node.Parent
    end
    return false
end

local function excluded(obj)
    if obj:IsA("BasePart") then
        for _, check in ipairs({{"book", "book"}, {"light", "book"}, {"wall", "pillar"}, {"board", "wooden"}}) do
            if contains(obj.Name, check[1]) then return not ancestorMatches(obj, check[2]) end
        end
    end
    for _, name in ipairs(excludedNames) do
        if contains(obj.Name, name) then return true end
    end
    return false
end

local function includedParent(obj, room)
    local node = obj.Parent
    while node and node ~= room do
        if node:IsA("Model") and not excluded(node) then return true end
        node = node.Parent
    end
    return false
end

local function shakeObject(proxy)
    if not proxy.Parent or proxy.Anchored then return end
    local mass = proxy.AssemblyMass
    for _ = 1, 8 do
        if not proxy.Parent or proxy.Anchored then return end
        local view = proxy.CFrame.LookVector
        local flat = Vector3.new(view.X, 0, view.Z)
        if flat.Magnitude > 0 then
            local rotation = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), math.rad(math.random(-60, 60)))
            local vector = rotation:VectorToWorldSpace(flat.Unit)
            proxy:ApplyImpulse(Vector3.new(vector.X, 0, vector.Z).Unit * mass * 5)
            proxy:ApplyAngularImpulse(Vector3.new(math.random(-1, 1), math.random(-1, 1), math.random(-1, 1)) * mass * 15)
        end
        task.wait(0.03)
    end
end

local function configureWindObject(obj, room)
    if excluded(obj) or includedParent(obj, room) then return nil end
    local parts = {}
    local hadProxy = false
    for _, item in ipairs(obj:GetDescendants()) do
        if item:IsA("BasePart") then
            if item.Name == "Collision" and item:GetAttribute("WindCollision") == true then
                hadProxy = true
                if item:GetAttribute("Picked") ~= true then return item end
            elseif item.Name ~= "Collision" and not excluded(item) then
                table.insert(parts, item)
            end
        end
    end
    if hadProxy or #parts == 0 then return nil end
    local frame, size = obj:GetBoundingBox()
    if size.X * size.Y * size.Z <= 0 then return nil end
    local proxy = Instance.new("Part")
    proxy.Name = "Collision"
    proxy.Size = size
    proxy.CFrame = frame
    proxy.Transparency = 1
    proxy.CastShadow = false
    proxy.CanCollide = true
    proxy.CanTouch = true
    proxy.CanQuery = true
    proxy.Anchored = true
    proxy.Massless = false
    proxy.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0.3, 0.5, 1, 1)
    proxy:SetAttribute("WindCollision", true)
    proxy:SetAttribute("Picked", false)
    proxy.Parent = obj
    proxy:GetPropertyChangedSignal("Anchored"):Connect(function()
        if not proxy.Anchored then task.spawn(shakeObject, proxy) end
    end)
    for _, joint in ipairs(obj:GetDescendants()) do
        if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") or joint:IsA("RigidConstraint") then
            local success, a, b = pcall(function()
                if joint:IsA("RigidConstraint") then
                    return joint.Attachment0 and joint.Attachment0.Parent, joint.Attachment1 and joint.Attachment1.Parent
                end
                return joint.Part0, joint.Part1
            end)
            if success and a and b then
                local insideA = a == obj or a:IsDescendantOf(obj)
                local insideB = b == obj or b:IsDescendantOf(obj)
                if insideA ~= insideB then joint:Destroy() end
            end
        end
    end
    for _, part in ipairs(parts) do
        part.Anchored = false
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.Massless = true
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = proxy
        weld.Part1 = part
        weld.Parent = proxy
    end
    return proxy
end

local function orderedRooms()
    local result = {}
    for _, room in ipairs(rooms:GetChildren()) do
        if room:IsA("Model") and tonumber(room.Name) then table.insert(result, room) end
    end
    table.sort(result, function(a, b) return tonumber(a.Name) < tonumber(b.Name) end)
    return result
end

local function startWindEffects()
    local ordered = orderedRooms()
    if #ordered < 2 then return end
    local lowest = tonumber(ordered[1].Name)
    local highest = tonumber(ordered[#ordered].Name)
    for index = lowest, highest - 1 do
        local room = rooms:FindFirstChild(tostring(index)) or rooms:WaitForChild(tostring(index), 2)
        if room then
            local proxies = {}
            for _, obj in ipairs(room:GetDescendants()) do
                if obj:IsA("Model") then
                    local proxy = configureWindObject(obj, room)
                    if proxy then table.insert(proxies, proxy) end
                end
            end
            for _, proxy in ipairs(proxies) do
                if proxy.Parent and proxy:GetAttribute("WindCollision") then
                    proxy.Anchored = false
                end
            end
        end
        task.wait(1)
    end
end

local function buildPath()
    local path = {}
    for _, room in ipairs(orderedRooms()) do
        local entries = {}
        local roomEntrance = room:FindFirstChild("RoomEntrance")
        local roomExit = room:FindFirstChild("RoomExit")
        if roomEntrance and roomEntrance:IsA("BasePart") then
            table.insert(entries, {Index = 0, Position = roomEntrance.Position + Vector3.new(0, CONFIG.Height, 0)})
        end
        local nodes = room:FindFirstChild("PathfindNodes")
        if nodes then
            for _, node in ipairs(nodes:GetChildren()) do
                if node:IsA("BasePart") then
                    table.insert(entries, {Index = tonumber(node.Name) or 0, Position = node.Position + Vector3.new(0, 3 + CONFIG.Height, 0)})
                end
            end
        end
        if roomExit and roomExit:IsA("BasePart") then
            table.insert(entries, {Index = 999999, Position = roomExit.Position + Vector3.new(0, CONFIG.Height, 0)})
        end
        table.sort(entries, function(a, b) return a.Index < b.Index end)
        for _, entry in ipairs(entries) do table.insert(path, entry.Position) end
    end
    return path
end

local function moveTo(position)
    while active() do
        local _, dt = RunService.Stepped:Wait()
        if not active() then return false end
        if not doorSequence and not model:GetAttribute("Paused") then
            local pivot = model:GetPivot()
            local delta = position - pivot.Position
            if delta.Magnitude <= 0.1 then return true end
            model:PivotTo(pivot + delta.Unit * math.min(dt * CONFIG.Speed, delta.Magnitude))
        end
    end
    return false
end

local function roomAt(origin)
    local surfaces = {}
    for _, room in ipairs(rooms:GetChildren()) do
        local surface = room:FindFirstChild(room.Name)
        if surface then table.insert(surfaces, surface) end
    end
    if #surfaces == 0 then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = surfaces
    pcall(function() params.CollisionGroup = "BaseCheck" end)
    local result = workspace:Raycast(origin, Vector3.new(0, -100, 0), params)
    if result then
        for _, room in ipairs(rooms:GetChildren()) do
            if result.Instance.Parent == room then return room end
        end
    end
    return nil
end

local function hasKey(room)
    for _, object in ipairs(room:GetDescendants()) do
        if object:IsA("BasePart") and object.Name == "KeyHitbox" then return true end
    end
    return false
end

local function hideHelperParts(door)
    local found = false
    for _, object in ipairs(door:GetDescendants()) do
        if object:IsA("BasePart") and object.Name == "Hidden" then
            object.Transparency = 1
            found = true
        end
    end
    if not found then
        door.DescendantAdded:Connect(function(object)
            if object:IsA("BasePart") and object.Name == "Hidden" then object.Transparency = 1 end
        end)
    end
end

local function breakDoor(room)
    if not room or hasKey(room) then return end
    local door
    for _, item in ipairs(room:GetDescendants()) do
        if item:IsA("Model") and item.Name == "Door" then door = item; break end
    end
    if not door then return end
    door:SetAttribute("Broken", true)
    hideHelperParts(door)
    local copy = door:Clone()
    copy.Name = "DoorClone"
    copy.Parent = door.Parent
    local panel
    for _, item in ipairs(copy:GetDescendants()) do
        if item:IsA("MeshPart") and item.Name == "Door" then panel = item; break end
    end
    if not panel then copy:Destroy(); return end
    panel.CFrame = panel.CFrame * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, 7, -3.7)
    for _, item in ipairs(door:GetDescendants()) do
        if item:IsA("BasePart") then item.Transparency = 1
        elseif item:IsA("SurfaceGui") and item.Name == "Sign" then item:Destroy()
        elseif item:IsA("Sound") then item.Volume = 0 end
    end
    hideHelperParts(copy)
end

local doorAudio
local doorPending = false
local function beginDoorSequence(room)
    if not active() or doorPending or doorSequence or room.Name ~= tostring(latestRoom.Value) then return end
    local door = room:FindFirstChild("Door")
    local panel = door and door:FindFirstChild("Door")
    if not panel or not panel:IsA("BasePart") then return end
    doorPending = true
    while active() and panel.Parent and (doorRoot.Position - panel.Position).Magnitude > CONFIG.DoorRange do
        if model:GetAttribute("BeingBanished") then return end
        task.wait()
    end
    if not active() or not panel.Parent or model:GetAttribute("BeingBanished") then return end
    doorSequence = true
    doorRoot.Anchored = true
    doorRoot.AssemblyLinearVelocity = Vector3.zero
    doorRoot.AssemblyAngularVelocity = Vector3.zero
    if hasKey(room) then
        task.wait(2)
    else
        if doorAudio then doorAudio:Play() end
        task.wait(2)
        if not active() or model:GetAttribute("BeingBanished") then return end
        local start = model:GetPivot()
        local value = Instance.new("CFrameValue")
        value.Value = start
        local conn = value:GetPropertyChangedSignal("Value"):Connect(function()
            if active() and not model:GetAttribute("BeingBanished") then model:PivotTo(value.Value) end
        end)
        local back = tween(value, 2, {Value = start * CFrame.new(0, 0, 25)}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        back.Completed:Wait()
        if active() and not model:GetAttribute("BeingBanished") then
            local forward = tween(value, 0.5, {Value = start}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.wait(0.45)
            if active() and not model:GetAttribute("BeingBanished") then
                local shakerModule = RS:FindFirstChild("CameraShaker")
                if shakerModule then
                    local ok, api = pcall(require, shakerModule)
                    if ok then
                        pcall(function()
                            doorShaker = api.new(Enum.RenderPriority.Camera.Value, function(offset)
                                local camera = workspace.CurrentCamera
                                if camera then camera.CFrame = camera.CFrame * offset end
                            end)
                            doorShaker:Start()
                            doorShaker:ShakeOnce(30, 11.5, 0.1, 2, 15, 0.5)
                        end)
                    end
                end
                breakDoor(rooms:FindFirstChild(tostring(latestRoom.Value)))
            end
            if forward.PlaybackState == Enum.PlaybackState.Playing then forward.Completed:Wait() end
        end
        conn:Disconnect()
        value:Destroy()
    end
    if active() and not model:GetAttribute("BeingBanished") then fadeOut() end
end

local function visible(origin, destination)
    local filter = {character, model}
    for _, hiding in ipairs(CollectionService:GetTagged("HidingSpot")) do table.insert(filter, hiding) end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = filter
    return workspace:Raycast(origin, destination - origin, params) == nil
end

local function damagePlayer()
    if not humanoid or humanoid.Health <= 0 or not character then return end
    local protection = player:GetAttribute("SpawnProtection") or CONFIG.SpawnProtection
    if tick() - lastSpawn <= protection then return end
    local health = math.clamp(humanoid.Health - CONFIG.DamageAmount, 0, humanoid.MaxHealth)
    humanoid.Health = health
    if health == 0 then
        local stats = RS:FindFirstChild("GameStats")
        local playerStats = stats and stats:FindFirstChild("Player_" .. player.Name)
        local total = playerStats and playerStats:FindFirstChild("Total")
        local cause = total and total:FindFirstChild("DeathCause")
        if cause then cause.Value = CONFIG.DeathCause end
    elseif character:GetAttribute("Hiding") ~= true then
        env.MultiKilled = true
        humanoid.Health = 0
    end
end

local function monitor()
    while active() do
        task.wait()
        if not active() then return end
        if not model:GetAttribute("Paused") and characterRoot and characterRoot.Parent and humanoid then
            local origin = model:GetPivot().Position
            local distance = (characterRoot.Position - origin).Magnitude
            local sight = distance <= CONFIG.DamageRange and visible(origin, characterRoot.Position)
            local room = roomAt(origin)
            local index = room and tonumber(room.Name)
            if index and index >= 0 and index ~= model:GetAttribute("LastEnteredRoom") then
                model:SetAttribute("LastEnteredRoom", index)
                task.spawn(beginDoorSequence, room)
                if entered:GetAttribute(room.Name) == nil then
                    entered:SetAttribute(room.Name, true)
                    local last = rooms:GetChildren()
                    if room ~= last[#last] then pcall(moduleEvents.shatter, room) end
                end
            end
            if allowDamage and sight and distance <= CONFIG.DamageRange and humanoid.Health > 0
                and character:GetAttribute("Hiding") ~= true and model:GetAttribute("Damage")
                and not model:GetAttribute("BeingBanished") then
                model:SetAttribute("Damage", false)
                damagePlayer()
            end
            if distance <= CONFIG.ShakeRange then
                local fraction = (CONFIG.ShakeRange - distance) / CONFIG.ShakeRange
                mainGame.camShaker:ShakeOnce(10 * fraction, 27 * fraction, 0.1, 0.4)
            end
        end
    end
end

local function run()
    local all = orderedRooms()
    local entrance = all[1] and all[1]:FindFirstChild("RoomEntrance")
    if not entrance or not entrance:IsA("BasePart") then
        env.RipperLastError = "No valid starting RoomEntrance."
        stop()
        return
    end
    model:PivotTo(entrance.CFrame + Vector3.new(0, CONFIG.Height, 0))
    model:SetAttribute("Running", true)
    model.Parent = workspace
    doorAudio = makeSound("RipperSound", rushPart, 3.5, 150)
    tintRooms()
    local near = makeSound("RipperNear", workspace, 4, 1000000000)
    local spawn = makeSound("RipperSpawn", workspace, env.RipperMimi and 3 or 4, 1000000000)
    spawn:Play()
    local nearConnection
    nearConnection = track(RunService.Heartbeat:Connect(function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not active() or not root or not rushPart.Parent or not near.Parent then
            nearConnection:Disconnect()
            return
        end
        local inRange = (rushPart.Position - root.Position).Magnitude <= CONFIG.NearSoundRange
        if inRange and not near.IsPlaying then near:Play()
        elseif not inRange and near.IsPlaying then near:Stop() end
    end))
    track(near.Ended:Connect(function() nearConnection:Disconnect() end))
    task.wait(CONFIG.MovementDelay)
    if not active() then return end
    task.spawn(startWindEffects)
    task.spawn(monitor)
    for _, point in ipairs(buildPath()) do
        if not moveTo(point) then return end
    end
    while active() and (doorSequence or model:GetAttribute("BeingBanished")) do task.wait() end
    if active() then
        model:SetAttribute("Despawning", true)
        stop()
    end
end

local success, failure = xpcall(run, debug.traceback)
if not success then
    env.RipperLastError = tostring(failure)
    stop()
end
end

function entityBehaviors.MS()
local __HardCoreSoundFolder = workspace:WaitForChild("HardCoreSound")

local function __GetHardCoreSound(soundName)
	local template = __HardCoreSoundFolder:FindFirstChild(soundName)
	if template and template:IsA("Sound") then
		return template:Clone()
	end
	return Instance.new("Sound")
end

local function __GetHardCoreSoundId(soundName, fallback)
	local template = __HardCoreSoundFolder:FindFirstChild(soundName)
	if template and template:IsA("Sound") then
		return template.SoundId
	end
	return fallback or ""
end

local TweenService = game:GetService("TweenService")

local function LoadModel(file, url)
	if not isfile(file) then
		writefile(file, game:HttpGet(url))
	end

	return game:GetObjects(getcustomasset(file))[1]
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSeed = ReplicatedStorage
	:WaitForChild("GameData")
	:WaitForChild("GameSeed")

local Seed = tonumber(GameSeed.Value) or 0

local SyncState = Seed % 2147483647

if SyncState <= 0 then
	SyncState += 2147483646
end

local function SyncRandom()
	SyncState = (SyncState * 16807) % 2147483647
	return (SyncState - 1) / 2147483646
end

local function SyncRandomInt(Min, Max)
	Min = math.floor(Min)
	Max = math.floor(Max)

	if Min > Max then
		Min, Max = Max, Min
	end

	return math.floor(
		SyncRandom() * (Max - Min + 1)
	) + Min
end

local function SyncRandomNumber(Min, Max)
	return Min + SyncRandom() * (Max - Min)
end

local function SyncWait(Min, Max)
	task.wait(SyncRandomNumber(Min, Max))
end

local _Idx57 = LoadModel(
		"a60silence",
		"https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Multimonster%20(1).rbxm"
	)

local noChase = false
local currentEntityRoom
local stopChaseTrigger = false
local finalRoom = false
local Fail

function CustomGitSound(soundlink, volume, distance, filename, soundName, parent, looped, mode, emitter)
	local sound = Instance.new("Sound")

	sound.SoundId = __GetHardCoreSoundId(soundlink)
	sound.Parent = parent or workspace

	sound.Volume = volume or 1

	sound.RollOffMaxDistance = distance or 100
	sound.RollOffMinDistance = 5

	if mode then
		sound.RollOffMode = mode
	end

	sound.EmitterSize = emitter or 100000

	sound.PlaybackSpeed = 1
	sound.Name = soundName or "bgtheme"
	sound.Looped = looped or false

	return sound
end

_Idx57.Parent = workspace
_Idx57.Name = "A60ButSilence"

local model = _Idx57

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local TargetPart

if model:IsA("BasePart") then
	TargetPart = model
else
	TargetPart = model:FindFirstChildWhichIsA(
		"BasePart",
		true
	)
end

if not TargetPart then
	return
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "CensorBoxGui"
Gui.IgnoreGuiInset = true
Gui.ResetOnSpawn = false
Gui.Parent = LPlayer:WaitForChild("PlayerGui")

local CensorBox = Instance.new("Frame")
CensorBox.Name = "CensorBox"
CensorBox.AnchorPoint = Vector2.new(0.5, 0.5)
CensorBox.BackgroundColor3 = Color3.new(0, 0, 0)
CensorBox.BorderSizePixel = 0
CensorBox.Visible = true
CensorBox.Parent = Gui

local BaseDistance = 25
local BaseSize = 100

local CensorConnection

CensorConnection = RunService.RenderStepped:Connect(function()

	if not model
		or not model.Parent
		or not TargetPart
		or not TargetPart.Parent
		or not Camera
		or not Camera.Parent then

		CensorConnection:Disconnect()
		CensorConnection = nil

		return
	end

	local ScreenPosition =
		Camera:WorldToViewportPoint(
			TargetPart.Position
		)

	if ScreenPosition.Z <= 0 then
		CensorBox.Visible = false
		return
	end

	CensorBox.Visible = true

	CensorBox.Position = UDim2.fromOffset(
		ScreenPosition.X,
		ScreenPosition.Y
	)

	local Distance =
		(Camera.CFrame.Position - TargetPart.Position).Magnitude

	local Scale =
		BaseDistance / math.max(Distance, 0.1)

	Scale = math.clamp(
		Scale,
		0.15,
		3
	)

	local Size = BaseSize * Scale

	CensorBox.Size = UDim2.fromOffset(
		Size,
		Size
	)
end)

task.spawn(function()

	while model
		and model.Parent
		and TargetPart
		and TargetPart.Parent do

		task.wait(0.1)

		if not model
			or not model.Parent
			or not TargetPart
			or not TargetPart.Parent then

			break
		end

		local Offset = Vector3.new(
			math.random(-400, 400) / 100,
			math.random(-400, 400) / 100,
			math.random(-400, 400) / 100
		)

		if Offset.Magnitude > 4 then
			Offset = Offset.Unit * 4
		end

		local RandomWorldPosition =
			TargetPart.Position + Offset

		local ScreenPosition =
			Camera:WorldToViewportPoint(
				RandomWorldPosition
			)

		if ScreenPosition.Z > 0 then

			local Distance =
				(Camera.CFrame.Position - RandomWorldPosition).Magnitude

			local Scale =
				BaseDistance / math.max(Distance, 0.1)

			Scale = math.clamp(
				Scale,
				0.15,
				3
			)

			local MainSize =
				BaseSize * Scale

			local CensorClone =
				CensorBox:Clone()

			CensorClone.Name =
				"CensorBoxSecondary"

			CensorClone.Size =
				UDim2.fromOffset(
					MainSize / 1.5,
					MainSize / 1.5
				)

			CensorClone.Position =
				UDim2.fromOffset(
					ScreenPosition.X,
					ScreenPosition.Y
				)

			CensorClone.Visible = true
			CensorClone.Parent = Gui

			task.delay(0.3, function()

				if CensorClone
					and CensorClone.Parent then

					CensorClone:Destroy()
				end
			end)
		end
	end
end)

task.spawn(function()

	while model
		and model.Parent
		and TargetPart
		and TargetPart.Parent do

		task.wait(0.1)
	end

	if CensorConnection then
		CensorConnection:Disconnect()
		CensorConnection = nil
	end

	if Gui and Gui.Parent then
		Gui:Destroy()
	end
end)

local chaseTrigger = false

	if model then

		for _, v in ipairs(model:GetDescendants()) do
	if v:IsA("Sound") then
		v.Volume = 0
	end
end
		end

task.spawn(function()
	local player = game.Players.LocalPlayer

	repeat
		task.wait()
	until _Idx57:FindFirstChild("Multi")

	while _Idx57.Parent do

		if noChase or stopChaseTrigger then
			chaseTrigger = false
			task.wait(0.2)
			continue
		end

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")

		chaseTrigger = false

		if hrp then
			local distance = (
				hrp.Position - _Idx57.Multi.Position
			).Magnitude

			if distance <= 0 then

				local oldPos = hrp.Position

				task.wait(0.2)

				if not noChase
				and not stopChaseTrigger then
					local isCrouching = char:GetAttribute("Crouching") == true
					local hasMoved = (hrp.Position - oldPos).Magnitude > 0.5

					if hasMoved and not isCrouching then
						chaseTrigger = true
					end
				end
			end
		end

		task.wait(0.2)
	end
end)

local playerTriggered = false
local entityLocked = false
local entityMoving = false
local lockedCFrame
local chasing = false

local function GetPlayerRoom()
	local char = game.Players.LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")

	if not hrp then return end

	for _,room in pairs(workspace.CurrentRooms:GetChildren()) do
		local cf,size = room:GetBoundingBox()

		local pos = cf:PointToObjectSpace(hrp.Position)

		if math.abs(pos.X) <= size.X/2
		and math.abs(pos.Y) <= size.Y/2
		and math.abs(pos.Z) <= size.Z/2 then

			return room
		end
	end
end

task.spawn(function()
local SCREAM = __GetHardCoreSound("SilenceScream")
SCREAM.Parent = _Idx57.Multi
SCREAM.Volume = 5
SCREAM.Name = "SCREAMOFA60BLA"
SCREAM.PlaybackSpeed = 1
SCREAM.RollOffMaxDistance = 165
end)

task.spawn(function()
	CustomGitSound(
	"SilenceScream",
	0,
	25000,
	"njcjjkks",
	"BOKKOMOFFHSJEJSJSJ",
	_Idx57.Multi,
	false,
	Enum.RollOffMode.Linear,
	10000
)
end)

local scream

repeat
	scream = _Idx57.Multi:FindFirstChild("SCREAMOFA60BLA")
	task.wait()
until scream

local boom

repeat
	boom = _Idx57.Multi:FindFirstChild("BOKKOMOFFHSJEJSJSJ")
	task.wait()
until boom

local TweenService = game:GetService("TweenService")

local gui = Instance.new("ScreenGui")
gui.IgnoreGuiInset = true
gui.Parent = game:GetService("CoreGui")

local img = Instance.new("ImageLabel")
img.Parent = gui
img.Size = UDim2.fromScale(1, 1)
img.Position = UDim2.fromScale(0.5, 0.5)
img.AnchorPoint = Vector2.new(0.5, 0.5)
img.BackgroundTransparency = 1
img.Image = "rbxassetid://101455003929771"
img.ScaleType = Enum.ScaleType.Stretch

local tween = TweenService:Create(
	img,
	TweenInfo.new(1.5, Enum.EasingStyle.Linear),
	{ImageTransparency = 1}
)

tween:Play()

task.spawn(function()
	while img.Parent do
		img.Rotation += 180
		task.wait(0.05)
	end
end)

task.spawn(function()
tween.Completed:Wait()
gui:Destroy()
end)

local BloodRoom = {}

local id = "rbxassetid://11306695974"
local rots = {90, 180, 270}

local textures = {}
local surfaceGuis = {}

local enabled = false
local rotationThread

function BloodRoom.Enable(room)
	if enabled then
		return
	end

	enabled = true

	task.spawn(function()
		for _, v in ipairs(room:GetDescendants()) do
			if not enabled then break end
			if v:IsA("BasePart") and not (v.Transparency == 1 and v.CanCollide) then

				for _, face in ipairs(Enum.NormalId:GetEnumItems()) do
					if not enabled then break end
					local tex = Instance.new("Texture")
					tex.Texture = "rbxassetid://11306695974"
					tex.Color3 = Color3.fromRGB(170, 85, 255)
					tex.Face = face
					tex.StudsPerTileU = 48
					tex.StudsPerTileV = 48
					tex.Transparency = 0.66
					tex.Parent = v

					table.insert(textures, tex)

					task.delay(0.5, function()
						if tex and tex.Parent then
							local tw = TweenService:Create(tex, TweenInfo.new(4, Enum.EasingStyle.Linear), {Transparency = 1})
							tw:Play()
							tw.Completed:Connect(function()
								tex:Destroy()
							end)
						end
					end)
				end

				task.wait(0.01)
			end
		end
	end)

	rotationThread = task.spawn(function()
		while enabled do
			task.wait(1)

			for i = #textures, 1, -1 do
				local tex = textures[i]

				if tex.Parent then
					tex.Rotation = rots[SyncRandomInt(#rots)]
				else
					table.remove(textures, i)
				end
			end
		end
	end)
end

function BloodRoom.Disable()
	if not enabled then
		return
	end

	enabled = false

	table.clear(textures)

	for _, gui in ipairs(surfaceGuis) do
		if gui.Parent then
			gui:Destroy()
		end
	end

	table.clear(surfaceGuis)
end

local _call60 = _Idx57:FindFirstChildWhichIsA("BasePart")
local _CurrentRooms62 = workspace.CurrentRooms

local roomQueue = {}
local visited = {}
local running = false

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local camera = workspace.CurrentCamera

local function ImpactEffect()

	local player = Players.LocalPlayer
	local char = player.Character

	if not char then return end

	local hrp = char:FindFirstChild("HumanoidRootPart")
	local entityRoot = _Idx57.Multi

	if not hrp or not entityRoot then return end

	local distance = (
		hrp.Position - entityRoot.Position
	).Magnitude

	local oldFov = camera.FieldOfView

	if distance <= 100 then

		local fovLock = true

		RunService:BindToRenderStep(
			"ForceImpactFOV",
			Enum.RenderPriority.Camera.Value + 5,
			function()
				if fovLock then
					camera.FieldOfView = 120
				end
			end
		)

		task.delay(0.25,function()

			fovLock = false

			RunService:UnbindFromRenderStep(
				"ForceImpactFOV"
			)

			local value = Instance.new("NumberValue")
			value.Value = 120

			value.Changed:Connect(function(v)
				camera.FieldOfView = v
			end)

			TweenService:Create(
				value,
				TweenInfo.new(
					2,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.Out
				),
				{
					Value = oldFov
				}
			):Play()

			task.delay(2,function()
				value:Destroy()
			end)
		end)
	end

	if distance < 100 then

		local duration = 2.5
		local start = tick()

		local power = math.clamp(
			1 - (distance / 300),
			0.05,
			1
		)

		local velocity = Vector3.new(
			SyncRandomInt(-100,100),
			220,
			SyncRandomInt(-100,100)
		)

		RunService:BindToRenderStep(
			"EntityImpactShake",
			Enum.RenderPriority.Camera.Value + 6,
			function(dt)

				local t = tick() - start

				local alpha =
					1 - math.clamp(
						t / duration,
						0,
						1
					)

				if alpha <= 0 then
					RunService:UnbindFromRenderStep(
						"EntityImpactShake"
					)
					return
				end

				velocity *= math.pow(0.0005,dt)

				local kick =
					velocity
					*
					alpha
					*
					power

				local sway = Vector3.new(
					math.sin(tick()*3),
					math.sin(tick()*4),
					math.cos(tick()*2)
				)

				sway *= 15 * alpha * power

				camera.CFrame *=
					CFrame.new(
						kick.X/100,
						kick.Y/100,
						kick.Z/100
					)
					*
					CFrame.Angles(
						math.rad(sway.X + kick.X/5),
						math.rad(sway.Y),
						math.rad(sway.Z + kick.Z/5)
					)

			end
		)

	else

		local shakePower = 2
		local speed = 45
		local fadeSpeed = 2

		RunService:BindToRenderStep(
			"EntityFarShake",
			Enum.RenderPriority.Camera.Value + 6,
			function(dt)

				if shakePower > 0 then
					shakePower = math.max(0, shakePower - fadeSpeed * dt)
				else
					RunService:UnbindFromRenderStep("EntityFarShake")
					return
				end

				local t = tick() * speed

				local x = math.sin(t * 1.00) * shakePower / 100
				local y = math.cos(t * 1.35) * shakePower / 100
				local z = math.sin(t * 0.82) * shakePower / 100

				local pitch = math.rad(math.sin(t * 0.90) * shakePower * 0.45)
				local yaw   = math.rad(math.cos(t * 1.20) * shakePower * 0.35)
				local roll  = math.rad(math.sin(t * 1.60) * shakePower * 0.60)

				camera.CFrame *=
					CFrame.new(x, y, z)
					* CFrame.Angles(pitch, yaw, roll)
			end
		)

	end
end

local function addRoom(room)
	local number = tonumber(room.Name)

	if number and not visited[number] then
		visited[number] = true

		table.insert(roomQueue,{
			room = room,
			number = number
		})

		table.sort(roomQueue,function(a,b)
			return a.number < b.number
		end)
	end
end

for _,room in pairs(_CurrentRooms62:GetChildren()) do
	addRoom(room)
end

_CurrentRooms62.ChildAdded:Connect(function(room)
	addRoom(room)
end)

local function GetHighestRoom()
	local highest = -math.huge
	local result = nil

	for _,room in pairs(_CurrentRooms62:GetChildren()) do
		local num = tonumber(room.Name)

		if num and num > highest then
			highest = num
			result = room
		end
	end

	return result
end

local function SpawnInRoom(room)
if chasing then
	return true
end

currentEntityRoom = room

local highestRoom = GetHighestRoom()

if highestRoom == room then
	finalRoom = true
	stopChaseTrigger = true
	noChase = true
	chaseTrigger = false
end

	local parts = room:FindFirstChild("Parts")

	if not parts then
		return
	end

	local floor

repeat
	task.wait(0.1)

	local parts = room:FindFirstChild("Parts")

	if parts then
		floor = parts:FindFirstChild("Floor")
	end

until floor or not room.Parent

if not floor or not _call60 then
	return
end

	local target = floor.CFrame

	_call60.CFrame = target + Vector3.new(0,22,0)

	for _,v in ipairs(room:GetDescendants()) do
	if v:IsA("PointLight")
	or v:IsA("SpotLight")
	or v:IsA("SurfaceLight") then

		local originalBrightness = v.Brightness

		v.Brightness = originalBrightness * 5

		task.spawn(function()
			task.wait(0.5)

			local tween = TweenService:Create(
				v,
				TweenInfo.new(
					2,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.Out
				),
				{
					Brightness = originalBrightness
				}
			)

			tween:Play()
		end)
	end
end

	for _,v in ipairs(_Idx57:GetDescendants()) do
	if v:IsA("PointLight") then
		v.Enabled = false
	end
end

local light = Instance.new("PointLight")
light.Parent = _Idx57.Multi
light.Color = Color3.fromRGB(255,0,0)
light.Range = 70
light.Brightness = 5

	task.spawn(function()
		task.wait(0.5)

		local tween = TweenService:Create(
			light,
			TweenInfo.new(
				2,
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.Out
			),
			{
				Range = 0
			}
		)

		tween:Play()
		tween.Completed:Wait()
	end)

	task.spawn(ImpactEffect)

	local boom = _Idx57.Multi.BOKKOMOFFHSJEJSJSJ
	local scream = _Idx57.Multi.SCREAMOFA60BLA

	boom:Stop()

	boom.TimePosition = 0

	boom:Play()
	scream:Play()

	local tween = TweenService:Create(
		_call60,
		TweenInfo.new(
			0,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),
		{
			CFrame = target + Vector3.new(0,6,0)
		}
	)

	tween:Play()

task.spawn(function()
if room == GetPlayerRoom() then
BloodRoom.Enable(room)
end

	local char = Players.LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")

	if hrp then
		lockedCFrame = _call60.CFrame

		local lastPos = hrp.Position

				task.spawn(function()
			local watchingRoom = room

			while _Idx57.Parent
			and not entityLocked
			and not finalRoom
			and not stopChaseTrigger do
				if currentEntityRoom ~= watchingRoom then
					break
				end

				if GetPlayerRoom() ~= watchingRoom and not chaseTrigger then
					task.wait()
					continue
				end

				local isCrouching = char and char:GetAttribute("Crouching") == true
				local hasMoved = (hrp.Position - lastPos).Magnitude > 0.1

				if not finalRoom and ((hasMoved and not isCrouching) or chaseTrigger) then
					entityMoving = true
					entityLocked = false
					chasing = true

local hiding = false

task.spawn(function()
	local player = game.Players.LocalPlayer

	while chasing and _Idx57.Parent do
		local char = player.Character

		if char then
			hiding = char:GetAttribute("Hiding") ~= nil
		else
			hiding = false
		end

		task.wait()
	end
end)

local char = Players.LocalPlayer.Character
local hrp = char and char:FindFirstChild("HumanoidRootPart")

if hrp then
	local oldY = _call60.Position.Y
	local speed = 20

	task.spawn(function()
		while _Idx57.Parent and entityMoving and not noChase do

			local target = Vector3.new(
				hrp.Position.X,
				oldY,
				hrp.Position.Z
			)

			local current = _call60.Position

			local direction = target - current
			local distance = direction.Magnitude

			if distance < 3 and not noChase then

				if hiding then
					chasing = false
					noChase = true
					entityMoving = false
					_Idx57:Destroy()
					entityMoving = false
					break
				else
					chasing = false
					entityMoving = false

					local player = game.Players.LocalPlayer
					local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")

					if humanoid then

					if not getgenv().God then
						humanoid:TakeDamage(1000)
						else
_Idx57:Destroy()
					end
					end

					local Players = game:GetService("Players")
		getgenv().MultiKilled = true

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

					break
				end

			end

			local step = math.min(
				speed * RunService.Heartbeat:Wait(),
				distance
			)

			_call60.CFrame = CFrame.new(
				current + direction.Unit * step
			)
		end

		_Idx57:Destroy()
		entityMoving = false
	end)
end

					entityLocked = true

					lockedCFrame = _call60.CFrame

					break
				end

				task.wait()
			end
		end)
end
end)

	if room == GetPlayerRoom() then
		task.wait(6)
	else
		task.wait(1.5)
	end

boom:Stop()

boom.TimePosition = 0

BloodRoom.Disable()

if chasing then

	else
	local upTween = TweenService:Create(
		_call60,
		TweenInfo.new(
			0,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		),
		{
			CFrame = _call60.CFrame + Vector3.new(0,22,0)
		}
	)

	upTween:Play()

	currentEntityRoom = nil
end

if entityLocked then

	_call60.CFrame = lockedCFrame

	while entityLocked do
		task.wait()
	end

end

local highestRoom = GetHighestRoom()

if highestRoom == room then
finalRoom = true

stopChaseTrigger = true
chaseTrigger = false
noChase = true

	entityMoving = false
	chasing = false
	entityLocked = false

	for _,v in pairs(_Idx57:GetDescendants()) do
		if v:IsA("Sound") then
			v:Stop()
		end

		if v:IsA("Tween") then
			pcall(function()
				v:Cancel()
			end)
		end
	end

	RunService:UnbindFromRenderStep(
		"ForceImpactFOV"
	)

	RunService:UnbindFromRenderStep(
		"EntityImpactShake"
	)

_call60.Anchored = true
noChase = true
chaseTrigger = false
entityMoving = false
chasing = false
entityLocked = false
_Idx57:Destroy()

return true
end
end

local function Start()
	if running then return end
	running = true

	local lowestRoom = math.huge
	local roomCount = 0

	for _,room in ipairs(_CurrentRooms62:GetChildren()) do
		local number = tonumber(room.Name)

		if number then
			roomCount += 1

			if number < lowestRoom then
				lowestRoom = number
			end
		end
	end

	local spawnFrom

if not getgenv().spam then
		spawnFrom = lowestRoom + 2
	else
		spawnFrom = lowestRoom + 4
	end

	while true do
		local data = table.remove(roomQueue, 1)

		if data then
			if data.number >= spawnFrom then
				local destroyed = SpawnInRoom(data.room)

				if destroyed then
					break
				end

				task.wait(1)
			end
		else
			task.wait(0.1)
		end
	end
end

task.spawn(Start)
end

function entityBehaviors.MM()
local suppliedDamage = damage
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local env = type(getgenv) == "function" and getgenv() or _G
env.A60LastError = nil
env.A60Status = "Starting"
env.A60LoadDetails = {}

local function note(message)
    env.A60LoadDetails[#env.A60LoadDetails + 1] = tostring(message)
end

local function fail(message)
    env.A60LastError = tostring(message)
    env.A60Status = "Failed"
    if player then
        task.spawn(function()
            pcall(function()
                game:GetService("StarterGui"):SetCore("SendNotification", {
                    Title = "A60 startup error",
                    Text = env.A60LastError,
                    Duration = 10,
                })
            end)
        end)
    end
end

if not player then fail("LocalPlayer not found."); return end
env.A60Status = "Waiting for CurrentRooms"
local currentRooms = workspace:WaitForChild("CurrentRooms", 15)
if not currentRooms then fail("Workspace.CurrentRooms not found."); return end

local enabledDamage
if type(suppliedDamage) == "boolean" then
    enabledDamage = suppliedDamage
else
    enabledDamage = not env.God
end

local ASSETS = {
    Model = {
        URLs = {
            "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Place_131351567799504_Model_A60Real_1789050841.txt",
            "https://raw.githubusercontent.com/lynguyen26031993-design/-u/refs/heads/main/Place_131351567799504_Model_A60Real_1789050841.txt",
        },
        Files = {
            "A60Real.txt",
            "A60Real.rbxmx",
            "Ripper_A60Real.rbxmx",
            "A60Real.rbxm",
            "A60Real_retry.txt",
        },
        Names = {"A60Real"},
        DownloadFile = "A60Real",
        ModelOnly = true,
    },
}

local function getBasePart(object)
    if not object then return nil end
    if object:IsA("BasePart") then return object end
    if object:IsA("Model") and object.PrimaryPart then return object.PrimaryPart end
    return object:FindFirstChildWhichIsA("BasePart", true)
end

local function validAsset(object, spec)
    if not object then return false end
    if object:IsA("Model") then return getBasePart(object) ~= nil end
    return not spec.ModelOnly and object:IsA("BasePart")
end

local function readAsset(filename, spec)
    local assetLoader = type(getcustomasset) == "function" and getcustomasset or getsynasset
    if type(assetLoader) ~= "function" then
        note("getcustomasset/getsynasset unavailable.")
        return nil
    end
    local ok, objects = pcall(function()
        return game:GetObjects(assetLoader(filename))
    end)
    if not ok then
        note(filename .. ": " .. tostring(objects))
        return nil
    end
    if type(objects) ~= "table" then
        note(filename .. ": GetObjects returned no objects.")
        return nil
    end
    local selected
    for _, object in ipairs(objects) do
        if validAsset(object, spec) then
            selected = object
            break
        end
        for _, descendant in ipairs(object:GetDescendants()) do
            if validAsset(descendant, spec) then selected = descendant; break end
        end
        if selected then break end
    end
    if selected then selected.Parent = nil end
    for _, object in ipairs(objects) do
        if object ~= selected then object:Destroy() end
    end
    if not selected then note(filename .. ": no compatible instance.") end
    return selected
end

local function loadAsset(spec)
    if type(isfile) == "function" then
        for _, filename in ipairs(spec.Files) do
            local ok, found = pcall(isfile, filename)
            if ok and found then
                local object = readAsset(filename, spec)
                if object then return object end
            end
        end
    end
    for _, name in ipairs(spec.Names) do
        local stored = ReplicatedStorage:FindFirstChild(name, true)
        if validAsset(stored, spec) then return stored:Clone() end
    end
    if type(writefile) ~= "function" then
        note("writefile unavailable: " .. spec.DownloadFile)
        return nil
    end
    if type(getcustomasset) ~= "function" and type(getsynasset) ~= "function" then
        note("Custom asset loader unavailable: " .. spec.DownloadFile)
        return nil
    end
    for _, url in ipairs(spec.URLs) do
        local ok, data = pcall(function() return game:HttpGet(url) end)
        if ok and type(data) == "string" and #data > 0 then
            local header = data:sub(1, 256):lower()
            if not header:find("<!doctype html", 1, true)
                and not header:find("<html", 1, true)
                and not header:find("version https://git-lfs.github.com/spec", 1, true)
                and not header:match("^%s*404") then
                local xml = header:find("<roblox", 1, true) and not header:find("<roblox!", 1, true)
                local extension = xml and ".rbxmx" or ".rbxm"
                local filenames = {
                    spec.DownloadFile .. extension,
                    spec.DownloadFile .. ".txt",
                    spec.DownloadFile .. "_retry.txt",
                }
                for _, filename in ipairs(filenames) do
                    local written, err = pcall(writefile, filename, data)
                    if written then
                        local asset = readAsset(filename, spec)
                        if asset then return asset end
                    else
                        note(filename .. ": " .. tostring(err))
                    end
                end
            else
                note(spec.DownloadFile .. ": response is not a model.")
            end
        else
            note(spec.DownloadFile .. ": " .. tostring(data))
        end
    end
    return nil
end

local function getRoomNodes(room, height)
    local nodes = {}
    local entrance = room:FindFirstChild("RoomEntrance")
    local exit = room:FindFirstChild("RoomExit")
    if entrance and entrance:IsA("BasePart") then
        nodes[#nodes + 1] = {Number = 0, Frame = entrance.CFrame + Vector3.new(0, height, 0)}
    end
    local folder = room:FindFirstChild("PathfindNodes")
    if folder then
        for _, node in ipairs(folder:GetChildren()) do
            if node:IsA("BasePart") and tonumber(node.Name) then
                nodes[#nodes + 1] = {Number = tonumber(node.Name), Part = node, Frame = node.CFrame + Vector3.new(0, 3 + height, 0)}
            end
        end
    end
    if exit and exit:IsA("BasePart") then
        nodes[#nodes + 1] = {Number = #nodes + 1, Frame = exit.CFrame + Vector3.new(0, height, 0)}
    end
    table.sort(nodes, function(a, b) return a.Number < b.Number end)
    return nodes
end

local function collectPath(config)
    local path = {}
    for _, room in ipairs(currentRooms:GetChildren()) do
        for _, node in ipairs(getRoomNodes(room, config.Entity.HeightOffset)) do
            path[#path + 1] = node
        end
    end
    return path
end

local function moveTo(entity, destination)
    local model = entity.Model
    while entity:IsAlive() do
        local _, step = RunService.Stepped:Wait()
        if not entity:IsAlive() then return false end
        if not model:GetAttribute("Paused") then
            local pivot = model:GetPivot()
            local difference = destination.Position - pivot.Position
            local distance = difference.Magnitude
            if distance <= 0.1 then return true end
            model:PivotTo(pivot + difference.Unit * math.min(distance, step * entity.Config.Movement.Speed))
        end
    end
    return false
end

local function traverse(entity, path)
    for i = 1, #path do
        local node = path[i]
        local frame = node.Frame
        if node.Part and node.Part.Parent then
            frame = node.Part.CFrame + Vector3.new(0, 3 + entity.Config.Entity.HeightOffset, 0)
        end
        if not moveTo(entity, frame) then return false end
    end
    return true
end

local function hasLineOfSight(model, character, origin, destination)
    local direction = destination - origin
    if direction.Magnitude < 0.001 then return true end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignored = {character, model}
    for _, spot in ipairs(CollectionService:GetTagged("HidingSpot")) do
        ignored[#ignored + 1] = spot
    end
    params.FilterDescendantsInstances = ignored
    return workspace:Raycast(origin, direction, params) == nil
end

local function roomAtPoint(position)
    local parts = {}
    for _, room in ipairs(currentRooms:GetChildren()) do
        local base = room:FindFirstChild(room.Name)
        if base and base:IsA("BasePart") then parts[#parts + 1] = base end
    end
    if #parts == 0 then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = parts
    pcall(function() params.CollisionGroup = "BaseCheck" end)
    local hit = workspace:Raycast(position, Vector3.new(0, -100, 0), params)
    return hit and hit.Instance.Parent
end

local function damagePlayer(entity, humanoid)
    if humanoid.Health <= 0 then return end
    if tick() - entity.LastRespawn <= (player:GetAttribute("SpawnProtection") or 5) then return end
    local newHealth = math.clamp(humanoid.Health - entity.Config.Damage.Amount, 0, humanoid.MaxHealth)
    humanoid.Health = newHealth
    task.spawn(entity.RunCallback, entity, "OnDamagePlayer", newHealth)
    if newHealth <= 0 then
        local stats = ReplicatedStorage:FindFirstChild("GameStats")
        local targetStats = stats and stats:FindFirstChild("Player_" .. player.Name)
        local total = targetStats and targetStats:FindFirstChild("Total")
        local cause = total and total:FindFirstChild("DeathCause")
        if cause then cause.Value = entity.Config.Death.Cause end
    end
end

local function monitor(entity)
    local model = entity.Model
    local cfg = entity.Config.Damage
    local shake = entity.Config.CameraShake
    while entity:IsAlive() do
        task.wait()
        if not entity:IsAlive() then return end
        if not model:GetAttribute("Paused") then
            local origin = model:GetPivot().Position
            local room = roomAtPoint(origin)
            local roomIndex = room and tonumber(room.Name)
            if roomIndex and roomIndex >= 0 and roomIndex ~= model:GetAttribute("LastEnteredRoom") then
                model:SetAttribute("LastEnteredRoom", roomIndex)
                local history = model:FindFirstChild("RoomsEntered")
                if history then history:SetAttribute(room.Name, true) end
            end
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local root = character and (character.PrimaryPart or character:FindFirstChildWhichIsA("BasePart", true))
            if root then
                local distance = (root.Position - origin).Magnitude
                if cfg.Enabled and cfg.Range > 0 and humanoid and humanoid.Health > 0
                    and (not character:GetAttribute("Hiding") or cfg.IgnoreHiding)
                    and model:GetAttribute("Damage") and not model:GetAttribute("BeingBanished")
                    and distance <= cfg.Range
                    and hasLineOfSight(model, character, origin, root.Position) then
                    model:SetAttribute("Damage", false)
                    damagePlayer(entity, humanoid)
                end
                local mainGame = entity.MainGame
                if shake.Enabled and distance <= shake.Range and mainGame and mainGame.camShaker then
                    local factor = (shake.Range - distance) / shake.Range
                    mainGame.camShaker:ShakeOnce(shake.Values[1] * factor,
                        shake.Values[2] * factor, shake.Values[3], shake.Values[4])
                end
            end
        end
    end
end

local function updateCameraModule(entity)
    task.spawn(function()
        local gui = player:WaitForChild("PlayerGui", 10)
        local main = gui and gui:WaitForChild("MainUI", 10)
        local initiator = main and main:WaitForChild("Initiator", 10)
        local module = initiator and initiator:WaitForChild("Main_Game", 10)
        if module then
            local ok, result = pcall(require, module)
            if ok and result and result.camShaker then
                entity.MainGame = result
                return
            end
            note("Main_Game camera shaker unavailable: " .. tostring(result))
        else
            note("PlayerGui.MainUI.Initiator.Main_Game not found.")
        end
    end)
end

local Spawner = {}

function Spawner:Create(config)
    local model = config.Entity.Asset
    if not validAsset(model, ASSETS.Model) then return nil end
    local root = getBasePart(model)
    model.PrimaryPart = root
    root.Anchored = true
    model.Name = config.Entity.Name
    config.Movement.Speed = 65 * config.Movement.Speed / 100
    for name, value in pairs({
        Running = false, CustomEntity = true, Paused = false, BeingBanished = false,
        Despawning = false, Damage = true, LastEnteredRoom = -1,
    }) do
        model:SetAttribute(name, value)
    end
    local history = Instance.new("Configuration")
    history.Name = "RoomsEntered"
    history.Parent = model

    player:SetAttribute("SpawnProtection", 5)
    local entity = {
        Model = model, Config = config, Callbacks = {},
        LastRespawn = tick() - 5,
    }
    updateCameraModule(entity)
    local respawnConnection = player.CharacterAdded:Connect(function()
        entity.LastRespawn = tick()
        updateCameraModule(entity)
    end)

    function entity:SetCallback(name, callback)
        self.Callbacks[name] = callback
    end

    function entity:RunCallback(name, ...)
        local callback = self.Callbacks[name]
        if callback then
            local ok, err = pcall(callback, ...)
            if not ok then
                env.A60LastError = name .. ": " .. tostring(err)
                note(env.A60LastError)
            end
        end
    end

    function entity:IsAlive()
        return model.Parent ~= nil
    end

    function entity:Despawn()
        if self.Cleaned then return end
        self.Cleaned = true
        respawnConnection:Disconnect()
        model:Destroy()
        if env.A60Status ~= "Failed" then env.A60Status = "Finished" end
    end

    function entity:Run()
        if model:GetAttribute("Running") then return end
        model:SetAttribute("Running", true)
        env.A60Status = "Finding spawn room"
        local spawnPoint, startRoom
        local deadline = os.clock() + 10
        repeat
            for _, room in ipairs(currentRooms:GetChildren()) do
                local point = room:FindFirstChild("RoomEntrance")
                if point and point:IsA("BasePart") then
                    spawnPoint, startRoom = point, room
                    break
                end
            end
            if not spawnPoint then task.wait(0.25) end
        until spawnPoint or os.clock() >= deadline
        if not spawnPoint then
            fail("RoomEntrance not found.")
            self:Despawn()
            return
        end

        model:PivotTo(spawnPoint.CFrame + Vector3.new(0, config.Entity.HeightOffset, 0))
        model.Parent = workspace
        env.A60Status = "Spawned in room " .. startRoom.Name
        task.spawn(self.RunCallback, self, "OnSpawned")
        task.wait(config.Movement.Delay)
        if not self:IsAlive() then self:Despawn(); return end
        env.A60Status = "Moving"
        task.spawn(self.RunCallback, self, "OnStartMoving")
        task.spawn(function()
            local ok, err = pcall(monitor, self)
            if not ok then
                env.A60LastError = "Damage/camera monitor: " .. tostring(err)
                note(env.A60LastError)
            end
        end)
        task.spawn(function()
            local ok, err = pcall(function()
                local path = collectPath(config)
                if #path == 0 then
                    fail("A60 path is empty.")
                    return
                end
                if not traverse(self, path) then return end
                if self:IsAlive() and not model:GetAttribute("Despawning") then
                    model:SetAttribute("Despawning", true)
                    task.spawn(self.RunCallback, self, "OnDespawning")
                    moveTo(self, model:GetPivot() - Vector3.new(0, 300, 0))
                end
            end)
            if not ok then fail("Movement: " .. tostring(err)) end
            self:Despawn()
        end)
    end
    return entity
end

if not env._internal_vynixu_entity_spawner then
    env._internal_vynixu_entity_spawner = true
    workspace.DescendantRemoving:Connect(function(instance)
        if instance.Name == "PathfindNodes" then
            local rooms = currentRooms:GetChildren()
            local latest = rooms[#rooms]
            if latest then
                local clone = instance:Clone()
                if clone then clone.Parent = latest end
            end
        end
    end)
end

local function startA60()
    env.A60Status = "Loading A60Real model"
    local model = loadAsset(ASSETS.Model)
    if not model then
        local details = env.A60LoadDetails
        fail("Could not load A60Real. " .. (details[#details] or "No compatible model."))
        return
    end

    local entity = Spawner:Create({
        Entity = {
            Name = "A60Real",
            Asset = model,
            HeightOffset = 0,
        },
        CameraShake = {
            Enabled = true,
            Range = 100,
            Values = {7, 5, 0.1, 1},
        },
        Movement = {
            Speed = 180,
            Delay = 1,
            Reversed = false,
        },
        Damage = {
            Enabled = enabledDamage,
            IgnoreHiding = true,
            Range = 40,
            Amount = 100,
        },
        Death = {
            Type = "Guiding",
            Hints = {"Death", "Hints", "Go", "Here"},
            Cause = "Multimonster",
        },
    })

    if not entity then
        fail("Could not create A60Real entity.")
        model:Destroy()
        return
    end
    entity:Run()
end

task.spawn(function()
    local ok, err = xpcall(startA60, function(message) return tostring(message) end)
    if not ok then fail("Spawner: " .. tostring(err)) end
end)

end

function entityBehaviors.MH()
local __HardCoreSoundFolder = workspace:WaitForChild("HardCoreSound")

local function __GetHardCoreSound(soundName)
	local template = __HardCoreSoundFolder:FindFirstChild(soundName)
	if template and template:IsA("Sound") then
		return template:Clone()
	end
	return Instance.new("Sound")
end

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local hrp = character:WaitForChild("HumanoidRootPart")
local Camera = Workspace.CurrentCamera

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSeed = ReplicatedStorage
	:WaitForChild("GameData")
	:WaitForChild("GameSeed")

local Seed = tonumber(GameSeed.Value) or 0

local SyncState = Seed % 2147483647

if SyncState <= 0 then
	SyncState += 2147483646
end

local function SyncRandom()
	SyncState = (SyncState * 16807) % 2147483647
	return (SyncState - 1) / 2147483646
end

local function SyncRandomInt(Min, Max)
	Min = math.floor(Min)
	Max = math.floor(Max)

	if Min > Max then
		Min, Max = Max, Min
	end

	return math.floor(
		SyncRandom() * (Max - Min + 1)
	) + Min
end

local function SyncRandomNumber(Min, Max)
	return Min + SyncRandom() * (Max - Min)
end

local function SyncWait(Min, Max)
	task.wait(SyncRandomNumber(Min, Max))
end

local originalFogStart = Lighting.FogStart
local originalFogEnd = Lighting.FogEnd

local isCleanedUp = false
local activeTasks = {}
local connections = {}

local s1_gui, haltMimicSound
local s2_gui, model, s2_breaking, s2_breaking2

local function trackTask(thread)
	table.insert(activeTasks, thread)
	return thread
end

local function cleanup()
	if isCleanedUp then return end
	isCleanedUp = true

	for _, thread in ipairs(activeTasks) do
		if coroutine.status(thread) == "suspended" or coroutine.status(thread) == "running" then
			task.cancel(thread)
		end
	end

	for _, conn in ipairs(connections) do
		if conn and conn.Connected then
			conn:Disconnect()
		end
	end

	RunService:UnbindFromRenderStep("StrongSlowWave")
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom

	local envEffects = PlayerGui:FindFirstChild("EnvironmentEffects")
	if envEffects then envEffects:Destroy() end

	Lighting.FogStart = originalFogStart
	Lighting.FogEnd = originalFogEnd

	local hMimic = Workspace:FindFirstChild("HaltMimic")
	if hMimic then hMimic:Destroy() end

	if model and model.Parent then model:Destroy() end
	if s2_gui and s2_gui.Parent then s2_gui:Destroy() end
	if s2_breaking then s2_breaking:Stop(); s2_breaking:Destroy() end
	if s2_breaking2 then s2_breaking2:Stop(); s2_breaking2:Destroy() end

	if script then script.Disabled = true end
end

humanoid.Died:Connect(cleanup)
LocalPlayer.CharacterRemoving:Connect(cleanup)

local currentRooms = Workspace:WaitForChild("CurrentRooms", 5)
if currentRooms then
	local tempValue = 0
	local targetValue = 2

	local roomConnection
	roomConnection = currentRooms.ChildAdded:Connect(function(child)
		if child:IsA("Model") then
			tempValue = tempValue + 1

			if tempValue >= targetValue then

				cleanup()
			end
		end
	end)
	table.insert(connections, roomConnection)
end

local s1_Github = __GetHardCoreSound("HaltMimic")
haltMimicSound = Instance.new("Sound")
haltMimicSound.SoundId = s1_Github.SoundId
haltMimicSound.PlaybackSpeed = 1
haltMimicSound.Parent = Workspace
haltMimicSound.Looped = true
haltMimicSound.Name = "HaltMimic"
haltMimicSound.RollOffMaxDistance = 1000000000
haltMimicSound.Volume = 0.4
haltMimicSound:Play()

local t = 0
local yawRange = math.rad(35)
local pitchRange = math.rad(25)
local rollRange = math.rad(12)
local camSpeed = 0.5
local shakeAngle = math.rad(0.8)
local shakeSpeed = 7

RunService:BindToRenderStep("StrongSlowWave", Enum.RenderPriority.Camera.Value + 1, function(dt)
	t += dt
	local yaw = math.sin(t * camSpeed) * 0.7 + math.sin(t * camSpeed * 0.47 + 2) * 0.3 + math.noise(t * 0.16, 10, 0) * 0.35
	local pitch = math.sin(t * camSpeed * 0.73 + 1.7) * 0.65 + math.sin(t * camSpeed * 0.31 + 4) * 0.35 + math.noise(t * 0.13, 30, 0) * 0.3
	local roll = math.sin(t * camSpeed * 0.51 + 3) * 0.65 + math.sin(t * camSpeed * 0.27) * 0.35 + math.noise(t * 0.11, 50, 0) * 0.25

	local shakeX = math.noise(t * shakeSpeed, 100, 0) * shakeAngle
	local shakeY = math.noise(t * shakeSpeed, 200, 0) * shakeAngle
	local shakeZ = math.noise(t * shakeSpeed, 300, 0) * shakeAngle

	Camera.CFrame = Camera.CFrame * CFrame.Angles(pitch * pitchRange + shakeX, yaw * yawRange + shakeY, roll * rollRange + shakeZ)
end)

local function Process(v)
	if v:IsA("BasePart") and v.Material == Enum.Material.Neon and not (v.Color.R <= 50 / 255 and v.Color.G <= 50 / 255 and v.Color.B <= 50 / 255) then
		v.Color = Color3.fromRGB(255, 112, 112)
	elseif v:IsA("PointLight") or v:IsA("SpotLight") or v:IsA("SurfaceLight") then
		v.Color = Color3.fromRGB(255, 112, 112)
	end
end

if currentRooms then
	for _, v in ipairs(currentRooms:GetDescendants()) do Process(v) end
	local roomsDescConn = currentRooms.DescendantAdded:Connect(Process)
	table.insert(connections, roomsDescConn)
end

Lighting.FogStart = 0
Lighting.FogEnd = 10

s1_gui = Instance.new("ScreenGui")
s1_gui.Name = "EnvironmentEffects"
s1_gui.IgnoreGuiInset = true
s1_gui.ResetOnSpawn = false
s1_gui.Parent = PlayerGui

local s1_overlayImage = Instance.new("ImageLabel")
s1_overlayImage.Name = "ImageOverlay"
s1_overlayImage.Size = UDim2.fromScale(1, 1)
s1_overlayImage.Position = UDim2.fromScale(0, 0)
s1_overlayImage.BackgroundTransparency = 1
s1_overlayImage.Image = "rbxassetid://114521939028108"
s1_overlayImage.ImageTransparency = 0.2
s1_overlayImage.ZIndex = 1
s1_overlayImage.Parent = s1_gui

local frame = Instance.new("Frame")
frame.Name = "BlackFade"
frame.Size = UDim2.fromScale(1, 1)
frame.Position = UDim2.fromScale(0, 0)
frame.BackgroundColor3 = Color3.new(0, 0, 0)
frame.BorderSizePixel = 0
frame.ZIndex = 2
frame.Parent = s1_gui

trackTask(task.spawn(function()
	task.wait(0.5)
	if isCleanedUp then return end
	local tween = TweenService:Create(frame, TweenInfo.new(1.2, Enum.EasingStyle.Linear), {BackgroundTransparency = 1})
	tween:Play()
	tween.Completed:Wait()

	if not isCleanedUp then
		frame:Destroy()
		TweenService:Create(Lighting, TweenInfo.new(4, Enum.EasingStyle.Linear), {FogStart = 40, FogEnd = 60}):Play()
	end
end))

local s2_Github = __GetHardCoreSound("HaltTurn")
s2_breaking = Instance.new("Sound")
s2_breaking.SoundId = s2_Github.SoundId
s2_breaking.PlaybackSpeed = 0.6
s2_breaking.Parent = Workspace
s2_breaking.Looped = false
s2_breaking.RollOffMaxDistance = 1000000000
s2_breaking.Volume = 1
s2_Github:Destroy()

local s2_Github2 = __GetHardCoreSound("HaltGetHalted")
s2_breaking2 = Instance.new("Sound")
s2_breaking2.SoundId = s2_Github2.SoundId
s2_breaking2.PlaybackSpeed = 0.9
s2_breaking2.Parent = Workspace
s2_breaking2.Looped = false
s2_breaking2.RollOffMaxDistance = 1000000000
s2_breaking2.Volume = 1
s2_Github2:Destroy()

local url = "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Multimonster%20(1).rbxm"
local file = "Multimonster (1).rbxm"
local guiUrl = "https://raw.githubusercontent.com/lynguyen26031993-design/-u/refs/heads/main/Place_6839171747_Frame_Jumpscare_ShadeMimic_1786382647.txt"
local guiFile = "Jumpscare_ShadeMimic.txt"

if not isfile(guiFile) then writefile(guiFile, game:HttpGet(guiUrl)) end
s2_gui = game:GetObjects(getcustomasset(guiFile))[1]

if s2_gui then
	local jumpscareFolder = PlayerGui:FindFirstChild("MainUI") and PlayerGui.MainUI:FindFirstChild("Jumpscare")
	s2_gui.Parent = jumpscareFolder or PlayerGui
end

local overlay = s2_gui and s2_gui:FindFirstChild("OverlayTurn", true)
local icon = overlay and overlay:FindFirstChild("Icon", true)

local overlayImage = s2_gui and s2_gui:FindFirstChild("Overlay", true)
local static = s2_gui and s2_gui:FindFirstChild("Static", true)
local static2 = s2_gui and s2_gui:FindFirstChild("Static2", true)
local eyes = s2_gui and s2_gui:FindFirstChild("Eyes", true)

if overlayImage then overlayImage.Visible = false end
if static then static.Visible = false end
if static2 then static2.Visible = false end
if eyes then eyes.Visible = false end

trackTask(task.spawn(function()
	while not isCleanedUp and s2_gui and s2_gui.Parent do
		task.wait(SyncRandomInt(3, 6))
		if overlayImage and not isCleanedUp then
			overlayImage.Visible = true
			task.wait(0.06)
			if not isCleanedUp then overlayImage.Visible = false end
		end
	end
end))

trackTask(task.spawn(function()
	while not isCleanedUp and s2_gui and s2_gui.Parent do
		task.wait(SyncRandomInt(4, 8))
		if isCleanedUp then break end
		if static then static.Visible = true end
		if static2 then static2.Visible = true end
		task.wait(0.06)
		if isCleanedUp then break end
		if static then static.Visible = false end
		if static2 then static2.Visible = false end
	end
end))

trackTask(task.spawn(function()
	while not isCleanedUp and s2_gui and s2_gui.Parent do
		task.wait(SyncRandomInt(8, 12))
		if isCleanedUp then break end
		if eyes then
			for i = 1, 3 do
				if isCleanedUp then break end
				eyes.Visible = true
				task.wait(0.06)
				if isCleanedUp then break end
				eyes.Visible = false
				task.wait(0.06)
			end
			if not isCleanedUp then eyes.Visible = false end
		end
	end
end))

local jumpscare
local function playJumpscare()
	if isCleanedUp or not overlay or not icon or not icon:IsA("ImageLabel") then return end
	local originalPosition = icon.Position
	overlay.Visible = true

	trackTask(task.spawn(function()
		local startTime = os.clock()
		while not isCleanedUp and os.clock() - startTime < 0.45 do
			icon.Position = UDim2.new(originalPosition.X.Scale, originalPosition.X.Offset + SyncRandomInt(-10, 10), originalPosition.Y.Scale, originalPosition.Y.Offset + SyncRandomInt(-10, 10))
			task.wait(0.07)
		end
		if not isCleanedUp then
			icon.Position = originalPosition
			overlay.Visible = false
		end
	end))
end

if not isfile(file) then writefile(file, game:HttpGet(url)) end
model = game:GetObjects(getcustomasset(file))[1]

if model then
	model.Parent = Workspace
model.Name = "A60ButHalt"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local TargetPart

if model:IsA("BasePart") then
	TargetPart = model
else
	TargetPart = model:FindFirstChildWhichIsA(
		"BasePart",
		true
	)
end

if not TargetPart then
	return
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "CensorBoxGui"
Gui.IgnoreGuiInset = true
Gui.ResetOnSpawn = false
Gui.Parent = LPlayer:WaitForChild("PlayerGui")

local CensorBox = Instance.new("Frame")
CensorBox.Name = "CensorBox"
CensorBox.AnchorPoint = Vector2.new(0.5, 0.5)
CensorBox.BackgroundColor3 = Color3.new(0, 0, 0)
CensorBox.BorderSizePixel = 0
CensorBox.Visible = true
CensorBox.Parent = Gui

local BaseDistance = 25
local BaseSize = 100

local CensorConnection

CensorConnection = RunService.RenderStepped:Connect(function()

	if not model
		or not model.Parent
		or not TargetPart
		or not TargetPart.Parent
		or not Camera
		or not Camera.Parent then

		CensorConnection:Disconnect()
		CensorConnection = nil

		return
	end

	local ScreenPosition =
		Camera:WorldToViewportPoint(
			TargetPart.Position
		)

	if ScreenPosition.Z <= 0 then
		CensorBox.Visible = false
		return
	end

	CensorBox.Visible = true

	CensorBox.Position = UDim2.fromOffset(
		ScreenPosition.X,
		ScreenPosition.Y
	)

	local Distance =
		(Camera.CFrame.Position - TargetPart.Position).Magnitude

	local Scale =
		BaseDistance / math.max(Distance, 0.1)

	Scale = math.clamp(
		Scale,
		0.15,
		3
	)

	local Size = BaseSize * Scale

	CensorBox.Size = UDim2.fromOffset(
		Size,
		Size
	)
end)

task.spawn(function()

	while model
		and model.Parent
		and TargetPart
		and TargetPart.Parent do

		task.wait(0.1)

		if not model
			or not model.Parent
			or not TargetPart
			or not TargetPart.Parent then

			break
		end

		local Offset = Vector3.new(
			math.random(-400, 400) / 100,
			math.random(-400, 400) / 100,
			math.random(-400, 400) / 100
		)

		if Offset.Magnitude > 4 then
			Offset = Offset.Unit * 4
		end

		local RandomWorldPosition =
			TargetPart.Position + Offset

		local ScreenPosition =
			Camera:WorldToViewportPoint(
				RandomWorldPosition
			)

		if ScreenPosition.Z > 0 then

			local Distance =
				(Camera.CFrame.Position - RandomWorldPosition).Magnitude

			local Scale =
				BaseDistance / math.max(Distance, 0.1)

			Scale = math.clamp(
				Scale,
				0.15,
				3
			)

			local MainSize =
				BaseSize * Scale

			local CensorClone =
				CensorBox:Clone()

			CensorClone.Name =
				"CensorBoxSecondary"

			CensorClone.Size =
				UDim2.fromOffset(
					MainSize / 1.5,
					MainSize / 1.5
				)

			CensorClone.Position =
				UDim2.fromOffset(
					ScreenPosition.X,
					ScreenPosition.Y
				)

			CensorClone.Visible = true
			CensorClone.Parent = Gui

			task.delay(0.3, function()

				if CensorClone
					and CensorClone.Parent then

					CensorClone:Destroy()
				end
			end)
		end
	end
end)

task.spawn(function()

	while model
		and model.Parent
		and TargetPart
		and TargetPart.Parent do

		task.wait(0.1)
	end

	if CensorConnection then
		CensorConnection:Disconnect()
		CensorConnection = nil
	end

	if Gui and Gui.Parent then
		Gui:Destroy()
	end
end)

	for _, v in ipairs(model:GetDescendants()) do
		if v:IsA("PointLight") then
			v.Enabled = false
		elseif v:IsA("Sound") then
			v.Volume = 0
		end
	end

	local multi = model:FindFirstChild("Multi", true)
	if multi and multi:IsA("BasePart") then
		multi.Size = multi.Size * 2
		multi.CanCollide = false
		multi.Massless = true
	end
end

local directions = {Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0)}
local distance = 60
local speed = 12
local flyDirection

local function reposition()
	if isCleanedUp then return false end
	local multi = model and model:FindFirstChild("Multi", true)
	if not multi or not multi:IsA("BasePart") then return false end

	local playerPosition = hrp.Position
	local direction = directions[SyncRandomInt(1, #directions)]
	speed = SyncRandomInt(10, 19)

	local spawnPosition = Vector3.new(playerPosition.X + direction.X * distance, playerPosition.Y, playerPosition.Z + direction.Z * distance)
	local pivot = model:GetPivot()
	local multiOffset = pivot:ToObjectSpace(multi.CFrame)

	model:PivotTo(CFrame.new(spawnPosition) * multiOffset:Inverse())
	flyDirection = (playerPosition - spawnPosition).Unit

	if not jumpscare then
		s2_breaking.PlaybackSpeed = SyncRandomInt(60, 90) / 100
		s2_breaking:Play()
	else
		s2_breaking2:Play()
		jumpscare = false
	end

	if SyncRandomInt(1, 2) == 1 then playJumpscare() end
	return true
end

local hitDebounce = false
local function playHitEffect()
	if isCleanedUp or hitDebounce or not overlayImage or not eyes then return end
	hitDebounce = true

	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
	if not getgenv().God then
		hum:TakeDamage(20)
		else
		end

		if hum.Health <= 0 then
			task.spawn(function()
				getgenv().MultiKilled = true

			end)
		end
	end

	local hitOverlay = overlayImage:Clone()
	local hitEyes = eyes:Clone()
	hitOverlay.Name = "HitOverlay"
	hitEyes.Name = "HitEyes"
	hitOverlay.Parent = overlayImage.Parent
	hitEyes.Parent = eyes.Parent
	hitOverlay.Visible = true
	hitEyes.Visible = true

	local originalPosition = hitEyes.Position
	jumpscare = true
	reposition()

	trackTask(task.spawn(function()
		local startTime = os.clock()
		while not isCleanedUp and os.clock() - startTime < 0.78 do
			hitEyes.Position = UDim2.new(originalPosition.X.Scale, originalPosition.X.Offset + SyncRandomInt(-13, 13), originalPosition.Y.Scale, originalPosition.Y.Offset + SyncRandomInt(-13, 13))
			task.wait(0.07)
		end
		if not isCleanedUp then
			hitEyes.Position = originalPosition
			hitEyes.Visible = false
			hitOverlay.Visible = false
			hitEyes:Destroy()
			hitOverlay:Destroy()
		end
		hitDebounce = false
	end))
end

if model then
	if reposition() then
		trackTask(task.spawn(function()
			while not isCleanedUp and model.Parent and character.Parent and hrp.Parent do
				task.wait(SyncRandomInt(8, 10))
				if isCleanedUp or not model.Parent or not character.Parent or not hrp.Parent then break end
				reposition()
			end
		end))

		trackTask(task.spawn(function()
			while not isCleanedUp and model.Parent and character.Parent and hrp.Parent do
				local multi = model:FindFirstChild("Multi", true)
				if not multi or not multi:IsA("BasePart") then break end

				local dt = RunService.Heartbeat:Wait()
				if isCleanedUp then break end

				local newPosition = multi.Position + flyDirection * speed * dt
				local currentPivot = model:GetPivot()
				local offset = currentPivot:ToObjectSpace(multi.CFrame)

				model:PivotTo(CFrame.new(newPosition) * offset:Inverse())

				if (multi.Position - hrp.Position).Magnitude < 3.5 then
					playHitEffect()
				end
			end
		end))
	end
end
end

function entityBehaviors.MC()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local env = type(getgenv) == "function" and getgenv() or _G
env.CeaseLastError = nil
env.CeaseStatus = "Starting"
env.CeaseLoadDetails = {}
env.CeaseModelSource = nil
env.CeaseSpawnRoom = nil

local function setStatus(status)
    env.CeaseStatus = status
end

local function fail(message)
    message = tostring(message)
    env.CeaseLastError = message
    env.CeaseStatus = "Failed"
    if not player then return end
    task.spawn(function()
        local ok = pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "Cease startup error",
                Text = message,
                Duration = 10,
            })
        end)
        if not ok then
            local playerGui = player:FindFirstChildOfClass("PlayerGui")
            if not playerGui then return end
            local old = playerGui:FindFirstChild("CeaseStartupError")
            if old then old:Destroy() end
            local gui = Instance.new("ScreenGui")
            gui.Name = "CeaseStartupError"
            gui.ResetOnSpawn = false
            gui.DisplayOrder = 999999
            gui.Parent = playerGui
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(0.85, 0, 0, 110)
            label.Position = UDim2.new(0.075, 0, 0.12, 0)
            label.BackgroundColor3 = Color3.fromRGB(25, 27, 35)
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.TextWrapped = true
            label.TextSize = 17
            label.Text = "Cease startup error: " .. message
            label.Parent = gui
            task.delay(12, function()
                if gui.Parent then gui:Destroy() end
            end)
        end
    end)
end

if not player then
    fail("LocalPlayer unavailable. Run in the client.")
    return
end
local damage = not env.God
local CHECK_RANGE = 60
local CHECK_DURATION = 3.5

local __HardCoreSoundFolder = workspace:FindFirstChild("HardCoreSound")
setStatus("Waiting for CurrentRooms")
local currentRooms = workspace:WaitForChild("CurrentRooms", 15)
if not currentRooms then
    fail("Workspace.CurrentRooms was not found.")
    return
end

local function __GetHardCoreSound(soundName)
    local folder = __HardCoreSoundFolder or workspace:FindFirstChild("HardCoreSound")
    local template = folder and folder:FindFirstChild(soundName)
    if template and template:IsA("Sound") then
        return template:Clone()
    end
    return Instance.new("Sound")
end

local function __GetHardCoreSoundId(soundName, fallback)
    local folder = __HardCoreSoundFolder or workspace:FindFirstChild("HardCoreSound")
    local template = folder and folder:FindFirstChild(soundName)
    if template and template:IsA("Sound") then
        return template.SoundId
    end
    return fallback or ""
end

local MODEL_URLS = {
    "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Multimonster%20(1).rbxm",
    "https://raw.githubusercontent.com/lynguyen26031993-design/-u/refs/heads/main/Multimonster%20(1).rbxm",
    "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Multimonster%20(1).rbxm?raw=true",
}
local MODEL_FILES = {
    "Cease_Multimonster.txt",
    "Cease_Multimonster.rbxm",
    "Cease_Multimonster.rbxmx",
    "Multimonster (1).rbxm",
    "Multimonster.rbxm",
    "Cease_Multimonster_download_1.rbxm",
    "Cease_Multimonster_download_2.rbxm",
    "Cease_Multimonster_download_3.rbxm",
    "Cease_Multimonster_download_1.rbxmx",
    "Cease_Multimonster_download_2.rbxmx",
    "Cease_Multimonster_download_3.rbxmx",
    "Cease_Multimonster_download_1.txt",
    "Cease_Multimonster_download_2.txt",
    "Cease_Multimonster_download_3.txt",
}
local MERGE_SOUND_URL = "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/lv_0_20260829232829%20(1).mp3?raw=true"
local MERGE_SOUND_FILE = "lkckkskjjx.mp3"

local function note(message)
    env.CeaseLoadDetails[#env.CeaseLoadDetails + 1] = tostring(message)
end

local function modelRoot(model)
    if not model or not model:IsA("Model") then return nil end
    return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
end

local function validModel(model)
    return modelRoot(model) ~= nil
end

local function visualPart(model)
    local multi = model and model:FindFirstChild("Multi", true)
    if multi and multi:IsA("BasePart") then return multi end
    if multi then
        local part = multi:FindFirstChildWhichIsA("BasePart", true)
        if part then return part end
    end
    return modelRoot(model)
end

local function pickModel(objects)
    local candidates = {}
    for _, object in ipairs(objects) do
        if validModel(object) then
            candidates[#candidates + 1] = object
        else
            for _, descendant in ipairs(object:GetDescendants()) do
                if validModel(descendant) then
                    candidates[#candidates + 1] = descendant
                end
            end
        end
    end
    local selected
    for _, candidate in ipairs(candidates) do
        if candidate:FindFirstChild("Multi", true) then
            selected = candidate
            break
        end
    end
    selected = selected or candidates[1]
    if selected then selected.Parent = nil end
    for _, object in ipairs(objects) do
        if object ~= selected then object:Destroy() end
    end
    return selected
end

local function readModel(filename)
    local assetLoader = type(getcustomasset) == "function" and getcustomasset or getsynasset
    if type(assetLoader) ~= "function" then
        note("Custom asset loader unavailable.")
        return nil
    end
    local ok, objects = pcall(function()
        return game:GetObjects(assetLoader(filename))
    end)
    if not ok then
        note(filename .. ": " .. tostring(objects))
        return nil
    end
    if type(objects) ~= "table" or #objects == 0 then
        note(filename .. ": GetObjects returned no instances.")
        return nil
    end
    local model = pickModel(objects)
    if not model then
        note(filename .. ": no Model containing a BasePart.")
    end
    return model
end

local function loadModel()
    setStatus("Checking cached Cease model")
    if type(isfile) == "function" then
        for _, filename in ipairs(MODEL_FILES) do
            local ok, found = pcall(isfile, filename)
            if ok and found then
                local model = readModel(filename)
                if model then
                    env.CeaseModelSource = filename
                    return model
                end
            end
        end
    end

    for _, name in ipairs({"Multimonster", "Multimonster (1)", "CeaseMimic"}) do
        local stored = ReplicatedStorage:FindFirstChild(name, true)
        if validModel(stored) then
            env.CeaseModelSource = stored:GetFullName()
            return stored:Clone()
        end
    end

    if type(writefile) ~= "function" then
        note("writefile is unavailable.")
        return nil
    end
    if type(getcustomasset) ~= "function" and type(getsynasset) ~= "function" then
        note("getcustomasset/getsynasset is unavailable.")
        return nil
    end

    for index, url in ipairs(MODEL_URLS) do
        setStatus("Downloading Cease model (" .. index .. "/" .. #MODEL_URLS .. ")")
        local ok, data = pcall(function() return game:HttpGet(url) end)
        if not ok then
            note("Download " .. index .. ": " .. tostring(data))
        elseif type(data) ~= "string" or #data == 0 then
            note("Download " .. index .. ": empty response.")
        else
            local header = data:sub(1, 256):lower()
            if header:find("<!doctype html", 1, true) or header:find("<html", 1, true)
                or header:find("version https://git-lfs.github.com/spec", 1, true)
                or header:match("^%s*404") then
                note("Download " .. index .. ": received a webpage or LFS pointer, not a model.")
            else
                local xml = header:find("<roblox", 1, true) and not header:find("<roblox!", 1, true)
                local extension = xml and ".rbxmx" or ".rbxm"

                -- Use the original resource import format first; keep it cached.
                local filenames = {
                    "Cease_Multimonster.txt",
                    "Cease_Multimonster_download_" .. index .. ".txt",
                    "Cease_Multimonster" .. extension,
                    "Cease_Multimonster_download_" .. index .. extension,
                }
                for _, filename in ipairs(filenames) do
                    local written, writeError = pcall(writefile, filename, data)
                    if written then
                        setStatus("Opening downloaded Cease model")
                        local model = readModel(filename)
                        if model then
                            env.CeaseModelSource = filename
                            return model
                        end
                    else
                        note("Write " .. filename .. ": " .. tostring(writeError))
                    end
                end
            end
        end
    end
    return nil
end

local function loadMergeSound()
    local asset = getcustomasset or getsynasset
    if type(asset) ~= "function" or type(isfile) ~= "function" then return nil end
    local ok, result = pcall(function()
        if not isfile(MERGE_SOUND_FILE) then
            if type(writefile) ~= "function" then return nil end
            writefile(MERGE_SOUND_FILE, game:HttpGet(MERGE_SOUND_URL))
        end
        return asset(MERGE_SOUND_FILE)
    end)
    if ok then return result end
end

local function aliveCharacter(target)
    local character = target.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
        return character, humanoid, root
    end
end

local function visibleTarget(model, character, origin, destination, range)
    local direction = destination - origin
    if direction.Magnitude > range then return false end
    if direction.Magnitude < 0.001 then return true end
    local excluded = {model, character}
    for _, spot in ipairs(CollectionService:GetTagged("HidingSpot")) do
        excluded[#excluded + 1] = spot
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = excluded
    return workspace:Raycast(origin, direction, params) == nil
end

local function sortedRooms()
    local rooms = {}
    for _, room in ipairs(currentRooms:GetChildren()) do
        if tonumber(room.Name) then rooms[#rooms + 1] = room end
    end
    table.sort(rooms, function(a, b) return tonumber(a.Name) < tonumber(b.Name) end)
    return rooms
end

local function roomNodes(room, height)
    local frames = {}
    local entrance = room:FindFirstChild("RoomEntrance", true)
    local exit = room:FindFirstChild("RoomExit", true)
    if entrance and entrance:IsA("BasePart") then
        frames[#frames + 1] = entrance.CFrame + Vector3.new(0, height, 0)
    end
    local path = room:FindFirstChild("PathfindNodes", true)
    local nodes = {}
    if path then
        for _, node in ipairs(path:GetChildren()) do
            if node:IsA("BasePart") and tonumber(node.Name) then nodes[#nodes + 1] = node end
        end
    end
    table.sort(nodes, function(a, b) return tonumber(a.Name) < tonumber(b.Name) end)
    for _, node in ipairs(nodes) do
        frames[#frames + 1] = node.CFrame + Vector3.new(0, 3 + height, 0)
    end
    if exit and exit:IsA("BasePart") then
        frames[#frames + 1] = exit.CFrame + Vector3.new(0, height, 0)
    end
    return frames
end

local function moveTo(entity, destination)
    local model = entity.Model
    while entity:IsAlive() do
        local _, dt = RunService.Stepped:Wait()
        if not entity:IsAlive() then return false end
        if not model:GetAttribute("Paused") then
            local frame = model:GetPivot()
            local offset = destination.Position - frame.Position
            local distance = offset.Magnitude
            if distance <= 0.1 then return true end
            model:PivotTo(frame + offset.Unit * math.min(distance, dt * entity.Config.Movement.Speed))
        end
    end
    return false
end

local function traverseRoom(entity, frames)
    for _, frame in ipairs(frames) do
        if not moveTo(entity, frame) then return false end
    end
    return true
end

local function runChecks(entity)
    local model = entity.Model
    local config = entity.Config
    local seen = {}
    local queue = {}
    local head = 1
    local checking = false
    local nextCheckAt = 0

    local mainGame
    task.spawn(function()
        local gui = player:WaitForChild("PlayerGui", 10)
        local main = gui and gui:WaitForChild("MainUI", 10)
        local initiator = main and main:WaitForChild("Initiator", 10)
        local module = initiator and initiator:WaitForChild("Main_Game", 10)
        if module then
            local ok, result = pcall(require, module)
            if ok then mainGame = result end
        end
    end)

    while entity:IsAlive() and not model:GetAttribute("Despawning") do
        local now = os.clock()
        local origin = model:GetPivot().Position
        if config.Damage.Enabled and not model:GetAttribute("BeingBanished") then
            for _, target in ipairs(Players:GetPlayers()) do
                if not seen[target.UserId] then
                    local character, _, root = aliveCharacter(target)
                    if character and visibleTarget(model, character, origin, root.Position, config.Damage.Range) then
                        seen[target.UserId] = true
                        queue[#queue + 1] = target
                    end
                end
            end
        end

        if checking and now >= nextCheckAt then
            checking = false
            if head > #queue then entity:Resume() end
        end

        if not checking and head <= #queue and not model:GetAttribute("BeingBanished") then
            local target = queue[head]
            head = head + 1
            checking = true
            nextCheckAt = now + CHECK_DURATION
            model:SetAttribute("Damage", false)
            entity:Pause()
            task.spawn(entity.RunCallback, entity, "OnChecking", target)
        end

        local _, _, root = aliveCharacter(player)
        local shake = config.CameraShake
        if not model:GetAttribute("Paused") and root and shake.Enabled and mainGame and mainGame.camShaker then
            local distance = (root.Position - origin).Magnitude
            if distance <= shake.Range then
                local factor = (shake.Range - distance) / shake.Range
                mainGame.camShaker:ShakeOnce(shake.Values[1] * factor, shake.Values[2] * factor,
                    shake.Values[3], shake.Values[4])
            end
        end
        RunService.Heartbeat:Wait()
    end
end

local Spawner = {}
player:SetAttribute("SpawnProtection", 5)

function Spawner:Create(config)
    local model = config.Entity.Asset
    if not validModel(model) then return nil end
    config.Movement.Speed = 65 * config.Movement.Speed / 100
    local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
    model.PrimaryPart = part
    part.Anchored = true
    model.Name = config.Entity.Name
    for name, value in pairs({
        Running = false, CustomEntity = true, Paused = false, BeingBanished = false,
        Despawning = false, Damage = true, LastEnteredRoom = -1,
    }) do
        model:SetAttribute(name, value)
    end

    local history = Instance.new("Configuration")
    history.Name = "RoomsEntered"
    history.Parent = model
    local entity = {Model = model, Config = config, Callbacks = {}}

    function entity:SetCallback(name, callback)
        self.Callbacks[name] = callback
    end

    function entity:RunCallback(name, ...)
        local callback = self.Callbacks[name]
        if callback then
            local ok, err = pcall(callback, ...)
            if not ok then
                env.CeaseLastError = name .. ": " .. tostring(err)
                note(env.CeaseLastError)
                if name == "OnSpawned" then fail(env.CeaseLastError) end
            end
        end
    end

    function entity:IsAlive()
        return self.Model and self.Model.Parent ~= nil
    end

    function entity:Pause()
        if self:IsAlive() then self.Model:SetAttribute("Paused", true) end
    end

    function entity:Resume()
        if self:IsAlive() then
            self.Model:SetAttribute("Paused", false)
        end
    end

    function entity:Run()
        if model:GetAttribute("Running") then return end
        model:SetAttribute("Running", true)
        setStatus("Finding Cease spawn room")
        local rooms, startRoom, entrance
        local deadline = os.clock() + 10
        repeat
            rooms = sortedRooms()
            local startIndex = #rooms > 4 and 3 or 1
            if #rooms > 4 then
                local startNumber = tonumber(rooms[1].Name) + 2
                for i, room in ipairs(rooms) do
                    if tonumber(room.Name) == startNumber then startIndex = i break end
                end
            end
            local function tryRoom(room)
                local point = room and room:FindFirstChild("RoomEntrance", true)
                if point and point:IsA("BasePart") then
                    startRoom, entrance = room, point
                    return true
                end
            end
            if not tryRoom(rooms[startIndex]) then
                for i = startIndex + 1, #rooms do
                    if tryRoom(rooms[i]) then break end
                end
                if not entrance then
                    for i = startIndex - 1, 1, -1 do
                        if tryRoom(rooms[i]) then break end
                    end
                end
            end
            if not entrance then task.wait(0.25) end
        until entrance or os.clock() >= deadline

        if not entrance then
            fail("No RoomEntrance BasePart was found in CurrentRooms.")
            model:Destroy()
            return
        end
        env.CeaseSpawnRoom = startRoom.Name
        local spawnFrame = entrance.CFrame + Vector3.new(0, config.Entity.HeightOffset, 0)
        model:SetAttribute("Damage", false)
        model:PivotTo(spawnFrame)
        local silence = workspace:FindFirstChild("A60ButSilence")
        local silencePart = silence and silence:IsA("Model") and silence:FindFirstChildWhichIsA("BasePart", true)
        local merge = silencePart and math.random(1, 100) <= 40
        local mergeSoundId
        if merge then setStatus("Loading Silence merge sound") end
        mergeSoundId = merge and loadMergeSound()
        if merge then
            model:SetAttribute("Damage", false)
            model:PivotTo(silencePart.CFrame)
            silence:Destroy()
        end
        model.Parent = workspace
        setStatus("Spawned in room " .. startRoom.Name)
        if merge then
            local mergeSound
            if mergeSoundId then
                mergeSound = Instance.new("Sound")
                mergeSound.SoundId = mergeSoundId
                mergeSound.Volume = 0
                mergeSound.Parent = part
                mergeSound:Play()
                TweenService:Create(mergeSound, TweenInfo.new(0.7), {Volume = 1}):Play()
            end
            local driver = Instance.new("CFrameValue")
            driver.Value = model:GetPivot()
            local connection = driver:GetPropertyChangedSignal("Value"):Connect(function()
                if self:IsAlive() then model:PivotTo(driver.Value) end
            end)
            local tween = TweenService:Create(driver, TweenInfo.new(0.7), {Value = spawnFrame})
            task.spawn(self.RunCallback, self, "OnSpawned")
            tween:Play()
            tween.Completed:Wait()
            connection:Disconnect()
            driver:Destroy()
            if mergeSound then mergeSound:Destroy() end
            if not self:IsAlive() then return end
            model:SetAttribute("Damage", true)
        else
            model:SetAttribute("Damage", true)
            task.spawn(self.RunCallback, self, "OnSpawned")
        end

        task.wait(config.Movement.Delay)
        if not self:IsAlive() then
            fail("Cease disappeared before movement.")
            return
        end
        setStatus("Moving")
        task.spawn(function()
            local ok, err = pcall(runChecks, self)
            if not ok then
                env.CeaseLastError = tostring(err)
                self:Resume()
            end
        end)

        local ok, err = pcall(function()
            for _, room in ipairs(sortedRooms()) do
                if tonumber(room.Name) >= tonumber(startRoom.Name) then
                    model:SetAttribute("LastEnteredRoom", tonumber(room.Name))
                    if not traverseRoom(self, roomNodes(room, config.Entity.HeightOffset)) then return end
                end
            end
        end)
        if not ok then fail("Movement: " .. tostring(err)) end
        if self:IsAlive() then
            model:SetAttribute("Despawning", true)
            model:SetAttribute("Paused", false)
            self:RunCallback("OnDespawning")
            moveTo(self, model:GetPivot() - Vector3.new(0, 300, 0))
            model:Destroy()
            if env.CeaseStatus ~= "Failed" then setStatus("Finished") end
        end
    end
    return entity
end

if not env._internal_vynixu_entity_spawner then
    env._internal_vynixu_entity_spawner = true
    workspace.DescendantRemoving:Connect(function(instance)
        if instance.Name == "PathfindNodes" then
            local rooms = currentRooms:GetChildren()
            local latest = rooms[#rooms]
            if latest then
                local clone = instance:Clone()
                if clone then clone.Parent = latest end
            end
        end
    end)
end

local function startCease()
local ceaseAsset = loadModel()
if not ceaseAsset then
    local details = env.CeaseLoadDetails
    fail("Model load failed. " .. (details[#details] or "No compatible model found."))
    return
end
setStatus("Creating Cease")

local coloring = true
local raycastLoop = nil


local function CustomGitSound(soundlink, volume, distance, filename, soundName, parent, looped, mode, emitter)
	local sound = Instance.new("Sound")

	sound.SoundId = __GetHardCoreSoundId(soundlink)
	sound.Parent = parent or workspace

	sound.Volume = volume or 1

	sound.RollOffMaxDistance = distance or 100
	sound.RollOffMinDistance = 5

	if mode then
		sound.RollOffMode = mode
	end

	sound.EmitterSize = emitter or 100000

	sound.PlaybackSpeed = 1
	sound.Name = soundName or "bgtheme"
	sound.Looped = looped or false

	return sound
end

task.spawn(function()
	CustomGitSound(
	"CeaseAmbient",
	2,
	10000000,
	"jxjkskjjdj",
	"BLABLABLAJS",
	workspace,
	false,
	Enum.RollOffMode.Inverse,
	10
)
end)

local entity = Spawner:Create({
	Entity = {
		Name = "CeaseMimic",
		Asset = ceaseAsset,
		HeightOffset = 0
	},
	CameraShake = {
		Enabled = true,
		Range = 50,
		Values = {3, 2, 0.1, 1}
	},
	Movement = {
		Speed = 57,
		Delay = 3
	},
	Damage = {
		Enabled = damage,
		Range = CHECK_RANGE
	}
})

if not entity then
    fail("Spawner could not create the Cease model.")
    return
end

entity:SetCallback("OnSpawned", function()

    local model = entity.Model

local LPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local TargetPart

if model:IsA("BasePart") then
	TargetPart = model
else
	TargetPart = model:FindFirstChildWhichIsA(
		"BasePart",
		true
	)
end

if not TargetPart then
	return
end

local playerGui = LPlayer:FindFirstChildOfClass("PlayerGui")
if playerGui then
local Gui = Instance.new("ScreenGui")
Gui.Name = "CensorBoxGui"
Gui.IgnoreGuiInset = true
Gui.ResetOnSpawn = false
Gui.Parent = playerGui

local CensorBox = Instance.new("Frame")
CensorBox.Name = "CensorBox"
CensorBox.AnchorPoint = Vector2.new(0.5, 0.5)
CensorBox.BackgroundColor3 = Color3.new(0, 0, 0)
CensorBox.BorderSizePixel = 0
CensorBox.Visible = true
CensorBox.Parent = Gui

local BaseDistance = 25
local BaseSize = 100

local CensorConnection

CensorConnection = RunService.RenderStepped:Connect(function()
    Camera = workspace.CurrentCamera

	if not model
		or not model.Parent
		or not TargetPart
		or not TargetPart.Parent then

		CensorConnection:Disconnect()
		CensorConnection = nil

		return
	end

	if not Camera or not Camera.Parent then
        CensorBox.Visible = false
        return
    end
	local ScreenPosition =
		Camera:WorldToViewportPoint(
			TargetPart.Position
		)

	if ScreenPosition.Z <= 0 then
		CensorBox.Visible = false
		return
	end

	CensorBox.Visible = true

	CensorBox.Position = UDim2.fromOffset(
		ScreenPosition.X,
		ScreenPosition.Y
	)

	local Distance =
		(Camera.CFrame.Position - TargetPart.Position).Magnitude

	local Scale =
		BaseDistance / math.max(Distance, 0.1)

	Scale = math.clamp(
		Scale,
		0.15,
		3
	)

	local Size = BaseSize * Scale

	CensorBox.Size = UDim2.fromOffset(
		Size,
		Size
	)
end)

task.spawn(function()

	while model
		and model.Parent
		and TargetPart
		and TargetPart.Parent do

		task.wait(0.1)

		if not model
			or not model.Parent
			or not TargetPart
			or not TargetPart.Parent then

			break
		end

		local Offset = Vector3.new(
			math.random(-400, 400) / 100,
			math.random(-400, 400) / 100,
			math.random(-400, 400) / 100
		)

		if Offset.Magnitude > 4 then
			Offset = Offset.Unit * 4
		end

		local RandomWorldPosition =
			TargetPart.Position + Offset

		local ScreenPosition =
			Camera:WorldToViewportPoint(
				RandomWorldPosition
			)

		if ScreenPosition.Z > 0 then

			local Distance =
				(Camera.CFrame.Position - RandomWorldPosition).Magnitude

			local Scale =
				BaseDistance / math.max(Distance, 0.1)

			Scale = math.clamp(
				Scale,
				0.15,
				3
			)

			local MainSize =
				BaseSize * Scale

			local CensorClone =
				CensorBox:Clone()

			CensorClone.Name =
				"CensorBoxSecondary"

			CensorClone.Size =
				UDim2.fromOffset(
					MainSize / 1.5,
					MainSize / 1.5
				)

			CensorClone.Position =
				UDim2.fromOffset(
					ScreenPosition.X,
					ScreenPosition.Y
				)

			CensorClone.Visible = true
			CensorClone.Parent = Gui

			task.delay(0.3, function()

				if CensorClone
					and CensorClone.Parent then

					CensorClone:Destroy()
				end
			end)
		end
	end
end)

task.spawn(function()

	while model
		and model.Parent
		and TargetPart
		and TargetPart.Parent do

		task.wait(0.1)
	end

	if CensorConnection then
		CensorConnection:Disconnect()
		CensorConnection = nil
	end

	if Gui and Gui.Parent then
		Gui:Destroy()
	end
end)
end

	if model then

		for _, v in ipairs(model:GetDescendants()) do
	if v:IsA("PointLight") then
		v.Enabled = false
	elseif v:IsA("ParticleEmitter") then
		v.Color = ColorSequence.new(Color3.new(0, 0, 0))
		elseif v:IsA("Sound") then
		v.Volume = 0
	end
end
		end

		local light = Instance.new("PointLight")
			light.Name = "CeaseMimicLight"
			light.Brightness = 1
			light.Range = 15
			light.Color = Color3.fromRGB(201,220,255)
			light.Enabled = true
			light.Parent = visualPart(model)
    task.spawn(function()
        local ok, err = pcall(function()
            local module = ReplicatedStorage:WaitForChild("CameraShaker", 5)
            if not module then return end
            local v1 = require(module)
            local v4 = v1.new(Enum.RenderPriority.Camera.Value, function(p3)
                local camera = workspace.CurrentCamera
                if camera then camera.CFrame = camera.CFrame * p3 end
            end)
            v4:Start()
            v4:Shake(v1.Presets.Earthquake)
        end)
        if not ok then note("Spawn camera shake: " .. tostring(err)) end
    end)

    local scream = Instance.new("Sound")
    scream.SoundId = __GetHardCoreSoundId("CeaseScreamAsset", "rbxassetid://9125632539")
    scream.Volume = 2
    scream.Parent = workspace
    scream.PlaybackSpeed = 0.5
    scream:Play()

    scream.Ended:Connect(function()
    scream:Destroy()
    end)

    local light = Instance.new("Sound")
    light.SoundId = __GetHardCoreSoundId("CeaseLightAsset", "rbxassetid://166047422")
    light.Volume = 2
    light.Parent = workspace
    light:Play()

    light.Ended:Connect(function()
    light:Destroy()
    end)

    local TweenService = game:GetService("TweenService")
local CurrentRooms = workspace:WaitForChild("CurrentRooms")

local Color = Color3.fromRGB(133, 149, 255)
local TWEEN_INFO = TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

local function ApplyColorToLightOrPart(v, useTween)
	if v:IsA("PointLight") or v:IsA("SpotLight") or v:IsA("SurfaceLight") or (v:IsA("BasePart") and v.Material == Enum.Material.Neon) then
		if v.Color ~= Color then
			if useTween then
				TweenService:Create(v, TWEEN_INFO, {Color = Color}):Play()
			else
				v.Color = Color
			end
		end
	end
end

local function SetupTargetModel(model, useTween)
	if not model:IsA("Model") or (model.Name ~= "LightStand" and model.Name ~= "Chandelier") then
		return
	end

	for _, v in ipairs(model:GetDescendants()) do
		ApplyColorToLightOrPart(v, useTween)
	end

	model.DescendantAdded:Connect(function(descendant)
		task.defer(function()
			ApplyColorToLightOrPart(descendant, false)
		end)
	end)
end

for _, v in ipairs(CurrentRooms:GetDescendants()) do
	if v:IsA("Model") then
		SetupTargetModel(v, true)
	end
end

CurrentRooms.DescendantAdded:Connect(function(obj)
if coloring then
	if obj:IsA("Model") then

		task.defer(function()
			SetupTargetModel(obj, false)
		end)
	end
	end
end)

    local ceaseModel = entity.Model
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {ceaseModel}

    if damage then
        raycastLoop = RunService.Heartbeat:Connect(function()
            if not ceaseModel.Parent then
                raycastLoop:Disconnect()
                raycastLoop = nil
                return
            end
            local origin = ceaseModel:GetPivot().Position
            for _, target in ipairs(Players:GetPlayers()) do
                local chr, humanoid, hrp = aliveCharacter(target)
                if chr then
                    local offset = hrp.Position - origin
                    if offset.Magnitude > 0 and offset.Magnitude <= CHECK_RANGE then
                        local rayResult = workspace:Raycast(origin, offset.Unit * CHECK_RANGE, params)
                        if rayResult and rayResult.Instance:IsDescendantOf(chr) then
                            local isMovingByInput = humanoid.MoveDirection.Magnitude > 0.1
                            local isMovingByVelocity = hrp.AssemblyLinearVelocity.Magnitude > 2
                            if isMovingByInput and isMovingByVelocity then
                                humanoid.Health = 0
                                env.MultiKilled = true
                                local stats = ReplicatedStorage:FindFirstChild("GameStats")
                                local targetStats = stats and stats:FindFirstChild("Player_" .. target.Name)
                                local total = targetStats and targetStats:FindFirstChild("Total")
                                local cause = total and total:FindFirstChild("DeathCause")
                                if cause then cause.Value = "Multi Monster" end
                            end
                        end
                    end
                end
            end
        end)
    end
end)

entity:SetCallback("OnDespawning", function()

    coloring = false
    if raycastLoop then
		raycastLoop:Disconnect()
		raycastLoop = nil
	end

	local sound = workspace:FindFirstChild("A60Theme", true)

if sound and sound:IsA("Sound") and sound.IsPlaying and sound.Volume == 2 then
sound.Volume = 0
end
end)

entity:SetCallback("OnChecking", function()

	local CeaseMimic = entity.Model
	local Multi = visualPart(CeaseMimic)

	if Multi then
		local Jumpscare = __GetHardCoreSound("CeaseJumpscare")

		Jumpscare.Parent = Multi
		Jumpscare.Volume = 2.5
		Jumpscare.Name = "CSREAMMM"
		Jumpscare.PlaybackSpeed = 1
		Jumpscare.RollOffMaxDistance = 300
		Jumpscare:Play()
        Jumpscare.Ended:Once(function() Jumpscare:Destroy() end)
	end

	local module = ReplicatedStorage:WaitForChild("CameraShaker", 5)
    if not module then return end
    local CameraShaker = require(module)
	local camera = workspace.CurrentCamera

	local spawnShake = CameraShaker.new(
		Enum.RenderPriority.Camera.Value,
		function(shakeCf)
			if camera then camera.CFrame = camera.CFrame * shakeCf end
		end
	)

	spawnShake:Start()

	spawnShake:ShakeOnce(
		5,
		12,
		0.05,
		0.7,
		0,
		0.8
	)

end)

entity:Run()
end

local ok, err = xpcall(startCease, function(message)
    return tostring(message)
end)
if not ok then fail("Spawner: " .. tostring(err)) end
end

function entityBehaviors.MF()
function GetRoom()
    local gruh = workspace.CurrentRooms
    return gruh:FindFirstChild(game.ReplicatedStorage.GameData.LatestRoom.Value)
end

local plr = game.Players.LocalPlayer
local chr = plr.Character or plr.CharacterAdded:Wait()
local tweenservice = game:GetService("TweenService")

function LoadCustomInstance(source, parent)
    local model

    local function NormalizeGitHubURL(url)
        if url:match("^https://github.com/.+%.rbxm$") and not url:find("?raw=true") then
            return url .. "?raw=true"
        end
        return url
    end

    while task.wait() and not model do
        if tonumber(source) then
            local success, result = pcall(function()
                return game:GetObjects("rbxassetid://" .. tostring(source))[1]
            end)
            if success and result then
                model = result
            end
        elseif typeof(source) == "string" and source:match("^https?://") and source:match("%.rbxm") then
            local url = NormalizeGitHubURL(source)
            local success, result = pcall(function()
                local filename = "temp_" .. math.random(100000, 999999) .. ".rbxm"
                local content = game:HttpGet(url)
                if writefile and (getcustomasset or getsynasset) and isfile and delfile then
                    writefile(filename, content)
                    local assetFunc = getcustomasset or getsynasset
                    local obj = game:GetObjects(assetFunc(filename))[1]
                    delfile(filename)
                    return obj
                else
                    return nil
                end
            end)
            if success and result then
                model = result
            end
        else
            break
        end

        if model then
            model.Parent = parent or workspace
            for _, obj in ipairs(model:GetDescendants()) do
                if obj:IsA("Script") or obj:IsA("LocalScript") then
                    obj:Destroy()
                end
            end
            pcall(function()
                model:SetAttribute("LoadedByExecutor", true)
            end)
        end
    end

    return model
end

local s = LoadCustomInstance("130785314054121", workspace)
if not s then
    return
end

local entity = s:FindFirstChildWhichIsA("BasePart")
entity.CFrame = GetRoom():WaitForChild("RoomEntrance").CFrame * CFrame.new(0, 5, -15)
entity.Part.CFrame = entity.CFrame

pcall(function()
local room = workspace.CurrentRooms:FindFirstChild(
    tostring(game.ReplicatedStorage.GameData.LatestRoom.Value)
)
if room then
    for _, obj in ipairs(room:GetDescendants()) do
        if obj.Name == "PlaySound" and obj:IsA("Sound") then
            obj:Stop()
            obj.Playing = false
            obj.TimePosition = 0
            obj.Looped = false
        end
    end
end
workspace.CurrentRooms[game.ReplicatedStorage.GameData.LatestRoom.Value].Assets.Fireplace.Fireplace_Logs.ToolEventPrompt.Enabled = false
workspace.CurrentRooms[game.ReplicatedStorage.GameData.LatestRoom.Value].Assets.Fireplace.Fireplace_Logs.Log.SparkParticles.Enabled = false
workspace.CurrentRooms[game.ReplicatedStorage.GameData.LatestRoom.Value].Assets.Fireplace.Fireplace_Logs.Log.SmokeParticles.Enabled = false
workspace.CurrentRooms[game.ReplicatedStorage.GameData.LatestRoom.Value].Assets.Fireplace.Fireplace_Logs.Log.FireParticles.Enabled = false
workspace.CurrentRooms[game.ReplicatedStorage.GameData.LatestRoom.Value].Assets.Fireplace.Fireplace_Logs.Log.FireLight.Enabled = false
end)


local pointLight = Instance.new("PointLight")
pointLight.Color = Color3.new(255, 255, 255)
pointLight.Range = 60
pointLight.Brightness = 99999
pointLight.Parent = entity

tweenservice:Create(pointLight, TweenInfo.new(3), {
    Brightness = 0
}):Play()

local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://137044859218769"
sound.Looped = false
sound.Volume = 5
sound.Parent = s
sound:Play()

local frost = Instance.new("ColorCorrectionEffect")
frost.Parent = game.Lighting
tweenservice:Create(frost, TweenInfo.new(10), {
    TintColor = Color3.fromRGB(217, 250, 255),
    Saturation = -0.7,
    Contrast = 0.2
}):Play()

for _, v in ipairs({"face", "Heylois", "BlackTrai2l", "BlackTrai3l"}) do
    if entity:FindFirstChild("Attachment") and entity.Attachment:FindFirstChild(v) then
        entity.Attachment[v].Enabled = false
    end
end
wait(8)
local roomChanged = false
local roomChangedConnection
roomChangedConnection = game.ReplicatedStorage.GameData.LatestRoom.Changed:Connect(function()
    roomChanged = true
    if roomChangedConnection then
        roomChangedConnection:Disconnect()
    end
end)
for _, v in ipairs({"face", "Heylois", "BlackTrai2l", "BlackTrai3l"}) do
    if entity:FindFirstChild("Attachment") and entity.Attachment:FindFirstChild(v) then
        entity.Attachment[v].Enabled = true
    end
end
wait(2)

if roomChanged then
    for _, v in ipairs({"face", "Heylois", "BlackTrai2l", "BlackTrai3l"}) do
        if entity:FindFirstChild("Attachment") and entity.Attachment:FindFirstChild(v) then
            entity.Attachment[v].Enabled = false
        end
    end
    
    pcall(function() entity.Ambience:Stop() end)
    pcall(function() entity.AmbienceFar:Stop() end)
    
    local des = Instance.new("Sound")
    des.SoundId = "rbxassetid://109891187801924"
    des.Looped = false
    des.Volume = 2.5
    des.Parent = s
    des:Play()
    
    wait(5)
    s:Destroy()
    
    tweenservice:Create(frost, TweenInfo.new(5), {
        TintColor = Color3.fromRGB(255, 255, 255),
        Saturation = 0,
        Contrast = 0
    }):Play()
    wait(5)
    frost:Destroy()
    return
end
pcall(function() entity.Ambience:Play() end)
pcall(function() entity.AmbienceFar:Play() end)

local dmg = true
task.spawn(function()
    while dmg and not roomChanged do
        wait(1)
        local lighter = chr:FindFirstChild("Lighter")
        local safe = false
        if lighter then
            local handle = lighter:FindFirstChild("Handle")
            if handle then
                local holder = handle:FindFirstChild("EffectsHolder")
                if holder then
                    local attach = holder:FindFirstChild("AttachOn")
                    if attach then
                        local main = attach:FindFirstChild("MainLight")
                        if main and main:IsA("PointLight") then
                            safe = main.Enabled
                        end
                    end
                end
            end
        end
        if not safe and not roomChanged then
            pcall(function()
                chr.Humanoid.Health -= 5
                game.ReplicatedStorage.GameStats["Player_" .. plr.Name].Total.DeathCause.Value = "Frostbite"
                
                firesignal(game.ReplicatedStorage.RemotesFolder.DeathHint.OnClientEvent, {
                        "It's a bit cold here, isn't it?",
                        "You froze to death by something.",
                        "Maybe you need some cold prevention measures. I heard that humans are very sensitive to the cold..",
                        "Try using your lighter to keep warm.",
                        "This may be a bit tricky and noisy.",
                        "You should try again.",
                        "By the way, the name of the thing that killed you is Frostbite."
                    }, "Yellow")
            end)
        end
    end
    dmg = false
end)

game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()

dmg = false
roomChanged = true

if roomChangedConnection then
    roomChangedConnection:Disconnect()
end

for _, v in ipairs({"face", "Heylois", "BlackTrai2l", "BlackTrai3l"}) do
    if entity:FindFirstChild("Attachment") and entity.Attachment:FindFirstChild(v) then
        entity.Attachment[v].Enabled = false
    end
end

pcall(function() entity.Ambience:Stop() end)
pcall(function() entity.AmbienceFar:Stop() end)

local des = Instance.new("Sound")
des.SoundId = "rbxassetid://111715441853991"
des.Looped = false
des.Volume = 2.5
des.Parent = s
des:Play()

wait(5)
s:Destroy()

tweenservice:Create(frost, TweenInfo.new(5), {
    TintColor = Color3.fromRGB(255, 255, 255),
    Saturation = 0,
    Contrast = 0
}):Play()
wait(5)
frost:Destroy()
end

function entityBehaviors.DeerGodTWO()
local Players = game:GetService("Players") 
local RunService = game:GetService("RunService") 
local player = Players.LocalPlayer 
local ids = {"rbxassetid://8116159092","rbxassetid://435812828","rbxassetid://860440643"} 
 
local gui = Instance.new("ScreenGui",player:WaitForChild("PlayerGui")) 
gui.Name = "SnowGlitchEnhanced" 
gui.IgnoreGuiInset = true 
 
local mainImg = Instance.new("ImageLabel",gui) 
mainImg.Size = UDim2.new(1,0,1,0) 
mainImg.BackgroundTransparency = 1 
mainImg.ImageTransparency = 0.88 
mainImg.Image = ids[math.random(#ids)] 
mainImg.ScaleType = Enum.ScaleType.Tile 
mainImg.TileSize = UDim2.new(0,64,0,64) 
 
local flashFrame = Instance.new("Frame",gui) 
flashFrame.Size = UDim2.new(1,0,1,0) 
flashFrame.BackgroundColor3 = Color3.new(1,1,1) 
flashFrame.BackgroundTransparency = 1 
flashFrame.BorderSizePixel = 0 
 
local start = tick() 
local lastFlash = tick() 
local flashInterval = 0.15 
local flashDuration = 0.05 
 
local conn = RunService.RenderStepped:Connect(function() 
    local elapsed = tick() - start 
    if elapsed >= 60 then 
        conn:Disconnect() 
        gui:Destroy() 
        return 
    end 
     
    mainImg.Image = ids[math.random(#ids)] 
    mainImg.ImageTransparency = 0.78 + math.random()*0.18 
    local sz = 48 + math.random(0,32) 
    mainImg.TileSize = UDim2.new(0,sz,0,sz) 
    local r = math.random(80,120)/100 
    local g = math.random(70,110)/100 
    local b = math.random(90,130)/100 
    mainImg.ImageColor3 = Color3.new(r,g,b) 
     
    if tick() - lastFlash >= flashInterval then 
        flashFrame.BackgroundTransparency = 0.65 + math.random()*0.25 
        lastFlash = tick() 
    else 
        flashFrame.BackgroundTransparency = 1 
    end 
     
    if math.random() < 0.03 then 
        local x = math.random(0,800) 
        local y = math.random(0,600) 
        local w = math.random(20,80) 
        local h = math.random(10,40) 
        local highlight = Instance.new("Frame",gui) 
        highlight.Size = UDim2.new(0,w,0,h) 
        highlight.Position = UDim2.new(0,x,0,y) 
        highlight.BackgroundColor3 = Color3.new(1,1,1) 
        highlight.BackgroundTransparency = 0.5 + math.random()*0.3 
        highlight.BorderSizePixel = 0 
        game:GetService("Debris"):AddItem(highlight,0.06) 
    end 
end) 
    local entity = spawner.Create({ 
        Entity = { 
            Name = "DeerGod", 
            Asset = "92755817727288", 
            HeightOffset = -0.8 
        }, 
        Lights = { 
            Flicker = { 
                Enabled = true, 
                Duration = 50 
            }, 
            Shatter = true, 
            Repair = false 
        }, 
        Earthquake = { 
            Enabled = false 
        }, 
        CameraShake = { 
            Enabled = true, 
            Range = 1500, 
            Values = {0.5, 5, 0.1, 1} 
        }, 
        Movement = { 
            Speed = 25, 
            Delay = 0, 
            Reversed = false 
        }, 
        Rebounding = { 
            Enabled = false, 
            Type = "Blitz", 
            Min = 1, 
            Max = math.random(1, 2), 
            Delay = math.random(10, 30) / 10 
        }, 
        Damage = { 
            Enabled = true, 
            Range = 10, 
            Amount = 200 
        }, 
        Crucifixion = { 
            Enabled = true, 
            Range = 40, 
            Resist = true, 
            Break = true 
        }, 
        Death = { 
            Type = "Curious", 
            Hints = { 
                "It seems you are so unfortunate...",  
                "You died by the Deer God",  
                "That powerful force will drag you into the abyss.", 
                "The cross cannot guarantee your safety.", 
                "See you next time." 
            }, 
            Cause = "Deer God" 
        } 
    }) 
 
    entity:SetCallback("OnSpawned", function() 
        entityModel = entity.Model 
        if entityModel then 
            if not entityModel.PrimaryPart then 
                local primaryPart = entityModel:FindFirstChild("Main") or entityModel:FindFirstChildWhichIsA("BasePart") 
                if primaryPart then 
                    entityModel.PrimaryPart = primaryPart 
                end 
            end 
        end 
     
        startChaseSystem() 
    end) 
     
    entity:SetCallback("OnDespawning", function() 
        if chaseConnection then 
            chaseConnection:Disconnect() 
            chaseConnection = nil 
        end 
    end) 
 
    entity:SetCallback("OnDamagePlayer", function(newHealth) 
        if newHealth == 0 then 
            if chaseConnection then 
                chaseConnection:Disconnect() 
                chaseConnection = nil 
            end 
     
            if entityModel and entityModel.PrimaryPart then 
                local currentPos = entityModel.PrimaryPart.Position 
                local forwardDir = entityModel.PrimaryPart.CFrame.LookVector 
                local targetPos = currentPos + forwardDir * 10 
                 
                entityModel:SetPrimaryPartCFrame(CFrame.new(currentPos, targetPos)) 
            end 
        end 
    end) 
     
    entity:SetCallback("OnRebounding", function(startOfRebound) 
        if not entityModel then return end 
         
        local main = entityModel:FindFirstChild("Main") 
        if not main then return end 
         
        local attachment = main:WaitForChild("Attachment") 
        local AttachmentSwitch = main:WaitForChild("AttachmentSwitch") 
        local sounds = { 
            footsteps = main:WaitForChild("Footsteps"), 
            playSound = main:WaitForChild("PlaySound"), 
            switch = main:WaitForChild("Switch"), 
            switchBack = main:WaitForChild("SwitchBack") 
        } 
     
        for _, c in attachment:GetChildren() do 
            c.Enabled = (not startOfRebound) 
        end 
        for _, c in AttachmentSwitch:GetChildren() do 
            c.Enabled = startOfRebound 
        end 
     
        if startOfRebound == true then 
            sounds.footsteps.PlaybackSpeed = 0.35 
            sounds.playSound.PlaybackSpeed = 0.25 
            sounds.switch:Play() 
        else 
            sounds.footsteps.PlaybackSpeed = 0.25 
            sounds.playSound.PlaybackSpeed = 0.16 
            sounds.switchBack:Play() 
        end 
    end) 
 
    entity:Run() 
 
    local musicInstance = workspace:WaitForChild("HardCoreSound"):WaitForChild("DeerGodMusic")
    musicInstance.Volume = 4
    musicInstance:Play()
end
function entityBehaviors.FireMeld()
local meldView = workspace:FindFirstChild("MeldView")

local function addFire(obj)
	if obj:IsA("BasePart") and not obj:FindFirstChildOfClass("Fire") then
		local fire = Instance.new("Fire")
		fire.Size = 10
		fire.Heat = 10
		fire.Parent = obj
	end
end

if meldView then
	for _, obj in ipairs(meldView:GetDescendants()) do
		addFire(obj)
	end

	meldView.DescendantAdded:Connect(function(obj)
		addFire(obj)
	end)
end

task.wait(10)

if meldView and meldView.Parent then
	meldView:Destroy()
end

local currentRooms = workspace:FindFirstChild("CurrentRooms")

if currentRooms then
	for _, model in ipairs(currentRooms:GetDescendants()) do
		if model:IsA("Model") then
			local meldData = model:FindFirstChild("MeldData")
			local meldPads = model:FindFirstChild("MeldPads")
			local meldViewInside = model:FindFirstChild("MeldView")

			if meldData then
				meldData:Destroy()
			end

			if meldPads then
				meldPads:Destroy()
			end

			if meldViewInside then
				meldViewInside:Destroy()
			end
		end
	end
end
end
function entityBehaviors.JEFFDEATH()
for _, model in ipairs(workspace:GetChildren()) do
    if model.Name == "JeffTheKiller" then
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.Health = 0
        end
        local sound = Instance.new("Sound")
        sound.SoundId = "rbxassetid://102588764079889"
        sound.Volume = 1
        sound.Parent = workspace
        sound:Play()
        sound.Ended:Connect(function()
            sound:Destroy()
        end)
    end
end
end
function entityBehaviors.HATRED2()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then
    return
end

if type(_G.HatredPhaseTwoController) == "table" and type(_G.HatredPhaseTwoController.Stop) == "function" then
    pcall(_G.HatredPhaseTwoController.Stop)
end

local PendingAudio = _G.HatredPhaseTwoPendingAudio
if type(PendingAudio) ~= "table" then
    PendingAudio = {}
    _G.HatredPhaseTwoPendingAudio = PendingAudio
end

local CONFIG = {
    HatredModelId = "132062308462518",
    BlackHoleModelId = "133134959825646",
    ReplacementHatredModelId = "94520721608869",
    ReplacementViewDistance = 15,
    ReplacementHoverHeight = 8,
    HatredFacingOffsetDegrees = 90,
    ScaleSoundId = "18870782376",
    ScaleSoundVolume = 0.8,
    BlackHoleAppearanceSoundId = "119750858019376",
    BlackHoleAppearanceSoundVolume = 1,
    BlackHoleExpandedSoundId = "5813077875",
    BlackHoleExpandedSoundVolume = 2,
    EndingSoundId = "101395573137763",
    EndingSoundVolume = 1,
    EndingTextFadeDuration = 1,
    EndingTextHoldDuration = 3,
    HatredMusicVolume = 0.8,
    HatredMusicStart = 30,
    HatredMusicFadeIn = 2,
    CameraFlightDuration = 5,
    HeadLift = 3,
    HeadRotationDegrees = 140,
    HeadMoveDuration = 2.5,
    BlackLift = 50,
    BlackLiftDuration = 3.5,
    HatsBlackCameraDistance = 4,
    ModelFadeDuration = 1.5,
    InitialZoomDuration = 5,
    BlackoutAt = 5,
    ScaleAt = 6.4,
    HatredMusicLoadTimeout = 15,
    Hat2LoadTimeout = 15,
    BlackHoleScale = 50,
    BlackHoleWideFov = 115,
    SuctionWideFov = 120,
    PlayerLockFov = 120,
    BlackHolePullbackMultiplier = 1.55,
    ScaleDuration = 0.2,
    BlackHoleImpactShake = 0.55,
    BlackHoleShakeStrength = 2.6,
    BlackHoleModelShakePosition = 1.4,
    BlackHoleModelShakeRotation = 2.8,
    SuctionDuration = 0.85,
    SuctionDistanceFactor = 0.45,
    SuctionStreakSpeed = 4.8,
    KeyboardDuration = 70,
    DecoyIntervalMin = 8,
    DecoyIntervalMax = 18,
    DecoyChance = 0.2,
    DecoyDuration = 0.8,
    PromptStartWindow = 3.1,
    PromptEndWindow = 0.7,
    PromptDifficultyCurve = 1.5,
    PromptGap = 0.12,
    ScreenFadeDuration = 5,
    MusicFadeDuration = 8,
}

local State = {
    running = false,
    ending = false,
    token = 0,
    connections = {},
    tweens = {},
    roomTransparency = {},
    sharedSounds = {},
    ownedSounds = {},
    musicFadeInSound = nil,
    musicFadeInTween = nil,
    gui = nil,
    hatred = nil,
    preloadedHatred = nil,
    blackHole = nil,
    effectSound = nil,
    appearanceSound = nil,
    expandedSound = nil,
    endingSound = nil,
    blur = nil,
    camera = nil,
    cameraSnapshot = nil,
    cameraFrame = nil,
    cameraFocus = nil,
    cameraMode = "manual",
    followObject = nil,
    followOffset = nil,
    fixedCameraPosition = nil,
    playerCameraOffset = nil,
    root = nil,
    humanoid = nil,
    movementLock = nil,
    shakePower = 0,
    shakeUntil = 0,
    shakeDuration = 0,
    baseShake = 0,
    introBrand = nil,
    introGradient = nil,
    challenge = nil,
    suctionOverlay = nil,
    chromaticOverlay = nil,
}

local Controller = {}
_G.HatredPhaseTwoController = Controller
if type(getgenv) == "function" then
    getgenv().HatredPhaseTwoController = Controller
end

local CAMERA_BIND_NAME = "HatredPhaseTwoCamera"

local function alive(token)
    return State.running and State.token == token
end

local function addConnection(connection)
    if connection then
        table.insert(State.connections, connection)
    end
    return connection
end

local function disconnect(connection)
    if connection then
        pcall(function()
            connection:Disconnect()
        end)
    end
end

local function destroy(instance)
    if instance then
        pcall(function()
            instance:Destroy()
        end)
    end
end

local function playTween(instance, duration, goal, style, direction)
    if not instance or not instance.Parent then
        return nil
    end
    local tween = TweenService:Create(instance, TweenInfo.new(duration, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out), goal)
    table.insert(State.tweens, tween)
    tween:Play()
    return tween
end

local function waitCancelable(seconds, token)
    local finishAt = os.clock() + seconds
    while os.clock() < finishAt do
        if not alive(token) then
            return false
        end
        task.wait(math.max(0, math.min(0.05, finishAt - os.clock())))
    end
    return alive(token)
end

local function animate(token, duration, update)
    local startedAt = os.clock()
    duration = math.max(duration, 0.001)
    while alive(token) do
        local progress = math.clamp((os.clock() - startedAt) / duration, 0, 1)
        local eased = progress * progress * (3 - 2 * progress)
        update(eased, progress)
        if progress >= 1 then
            return true
        end
        task.wait(0.03)
    end
    return false
end

local function getWorldFrame(object)
    if not object then
        return nil
    end
    if object:IsA("Model") then
        return object:GetPivot()
    elseif object:IsA("BasePart") then
        return object.CFrame
    elseif object:IsA("Attachment") then
        return object.WorldCFrame
    end
    local part = object:FindFirstChildWhichIsA("BasePart", true)
    return part and part.CFrame or nil
end

local function setWorldFrame(object, cf)
    if not object or not object.Parent then
        return false
    end
    if object:IsA("Model") then
        object:PivotTo(cf)
        return true
    elseif object:IsA("BasePart") then
        object.CFrame = cf
        return true
    elseif object:IsA("Attachment") then
        object.WorldCFrame = cf
        return true
    end
    local part = object:FindFirstChildWhichIsA("BasePart", true)
    if part then
        local delta = cf * part.CFrame:Inverse()
        for _, child in ipairs(object:GetDescendants()) do
            if child:IsA("BasePart") then
                child.CFrame = delta * child.CFrame
            end
        end
        return true
    end
    return false
end

local function findRoomEntrance(token)
    local timeoutAt = os.clock() + 10
    while alive(token) and os.clock() < timeoutAt do
        local rooms = Workspace:FindFirstChild("CurrentRooms")
        local gameData = ReplicatedStorage:FindFirstChild("GameData")
        local latest = gameData and gameData:FindFirstChild("LatestRoom")
        local room = rooms and latest and rooms:FindFirstChild(tostring(latest.Value))
        local entrance = room and room:FindFirstChild("RoomEntrance", true)
        if entrance and entrance:IsA("BasePart") then
            return rooms, room, entrance
        end
        task.wait(0.1)
    end
    if not alive(token) then
        return nil, nil, nil
    end
    error("CurrentRooms, LatestRoom, or a BasePart named RoomEntrance was not found")
end

local function loadModel(assetId, fallbackName)
    local result
    -- ReplicatedStorage works on normal desktop and mobile Roblox clients.
    local stored = ReplicatedStorage:FindFirstChild(fallbackName, true)
    if stored then
        local cloned, copy = pcall(function()
            return stored:Clone()
        end)
        if cloned then
            result = copy
        end
    end
    if not result then
        local success, objects = pcall(function()
            return game:GetObjects("rbxassetid://" .. assetId)
        end)
        if success and objects and objects[1] then
            result = objects[1]
        end
    end
    if not result then
        error("Unable to load asset " .. assetId .. "; place a model named " .. fallbackName .. " in ReplicatedStorage if needed")
    end

    if not result:IsA("Model") then
        local wrapper = Instance.new("Model")
        result.Parent = wrapper
        result = wrapper
    end
    if not result:FindFirstChildWhichIsA("BasePart", true) then
        destroy(result)
        error("Asset " .. assetId .. " does not contain a BasePart")
    end
    for _, item in ipairs(result:GetDescendants()) do
        if item:IsA("Script") or item:IsA("LocalScript") then
            item:Destroy()
        elseif item:IsA("BasePart") then
            item.Anchored = true
            item.CanCollide = false
        end
    end
    return result
end

local function isTransparencyObject(object)
    return object:IsA("BasePart") or object:IsA("Beam") or object:IsA("ParticleEmitter")
end

local function sequenceToward(sequence, target, alpha)
    local keypoints = {}
    for _, keypoint in ipairs(sequence.Keypoints) do
        local value = keypoint.Value + (target - keypoint.Value) * alpha
        table.insert(keypoints, NumberSequenceKeypoint.new(keypoint.Time, value, keypoint.Envelope * (1 - alpha)))
    end
    return NumberSequence.new(keypoints)
end

local function transparencyObjects(model)
    local objects = model:GetDescendants()
    if isTransparencyObject(model) then
        table.insert(objects, model)
    end
    return objects
end

local function hideModelForReveal(model)
    for _, item in ipairs(transparencyObjects(model)) do
        if item:IsA("Beam") or item:IsA("ParticleEmitter") then
            pcall(function()
                item.Transparency = NumberSequence.new(1)
            end)
        end
    end
end

local function fadeModelIn(model, token)
    local entries = {}
    for _, item in ipairs(transparencyObjects(model)) do
        if isTransparencyObject(item) then
            local ok, transparency = pcall(function()
                return item.Transparency
            end)
            if ok then
                table.insert(entries, {object = item, original = transparency, numeric = item:IsA("BasePart")})
            end
        end
    end
    return animate(token, CONFIG.ModelFadeDuration, function(alpha)
        for _, entry in ipairs(entries) do
            local item = entry.object
            if item.Parent then
                pcall(function()
                    if entry.numeric then
                        item.Transparency = entry.original * (1 - alpha)
                    elseif alpha >= 1 then
                        item.Transparency = NumberSequence.new(0)
                    else
                        item.Transparency = sequenceToward(entry.original, 0, alpha)
                    end
                end)
            end
        end
    end)
end

local function hideRooms(rooms)
    for _, item in ipairs(rooms:GetDescendants()) do
        if isTransparencyObject(item) then
            local ok, original = pcall(function()
                return item.Transparency
            end)
            if ok then
                table.insert(State.roomTransparency, {object = item, original = original})
                pcall(function()
                    item.Transparency = item:IsA("BasePart") and 1 or NumberSequence.new(1)
                end)
            end
        end
    end
end

local function restoreRooms()
    local saved = State.roomTransparency
    State.roomTransparency = {}
    for _, entry in ipairs(saved) do
        if entry.object and entry.object.Parent then
            pcall(function()
                entry.object.Transparency = entry.original
            end)
        end
    end
end

local function lockPlayer(root, humanoid)
    local jumpEnabled = true
    pcall(function()
        jumpEnabled = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
    end)
    State.root = root
    State.humanoid = humanoid
    State.movementLock = {
        anchored = root.Anchored,
        walkSpeed = humanoid.WalkSpeed,
        jumpEnabled = jumpEnabled,
    }
    root.Anchored = true
    humanoid.WalkSpeed = 0
    humanoid.Jump = false
    pcall(function()
        humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
    end)
    addConnection(RunService.Heartbeat:Connect(function()
        if not State.running or not root.Parent or not humanoid.Parent then
            return
        end
        if not root.Anchored then
            root.Anchored = true
        end
        if humanoid.WalkSpeed ~= 0 then
            State.movementLock.walkSpeed = humanoid.WalkSpeed
            humanoid.WalkSpeed = 0
        end
        humanoid.Jump = false
    end))
end

local function restorePlayer()
    local saved = State.movementLock
    State.movementLock = nil
    if not saved then
        return
    end
    if State.root and State.root.Parent then
        pcall(function()
            State.root.Anchored = saved.anchored
        end)
    end
    if State.humanoid and State.humanoid.Parent then
        pcall(function()
            State.humanoid.WalkSpeed = saved.walkSpeed
            State.humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, saved.jumpEnabled)
        end)
    end
end

local function shakeFor(power, duration)
    State.shakePower = power
    State.shakeDuration = duration
    State.shakeUntil = os.clock() + duration
end

local function faceHatredAtPlayer()
    local model = State.hatred
    if not model or not model.Parent or not State.root or not State.root.Parent then
        return
    end
    local targetPosition
    if State.cameraMode == "normal" and State.camera and State.camera.Parent then
        targetPosition = State.camera.CFrame.Position
    elseif State.playerCameraOffset then
        targetPosition = (State.root.CFrame * State.playerCameraOffset).Position
    else
        targetPosition = State.root.Position
    end
    local current = model:GetPivot()
    local origin = current.Position
    local target = Vector3.new(targetPosition.X, origin.Y, targetPosition.Z)
    if (target - origin).Magnitude < 0.01 then
        return
    end
    local desired = CFrame.lookAt(origin, target) * CFrame.Angles(0, math.rad(CONFIG.HatredFacingOffsetDegrees), 0)
    if (current.LookVector - desired.LookVector).Magnitude > 0.001 then
        model:PivotTo(desired)
    end
end

local function setupCamera(root)
    local camera = Workspace.CurrentCamera
    if not camera then
        error("Workspace.CurrentCamera was not found")
    end
    State.camera = camera
    State.cameraSnapshot = {
        cameraType = camera.CameraType,
        cameraSubject = camera.CameraSubject,
        cframe = camera.CFrame,
        focus = camera.Focus,
        fieldOfView = camera.FieldOfView,
        fieldOfViewMode = camera.FieldOfViewMode,
    }
    State.playerCameraOffset = root.CFrame:ToObjectSpace(camera.CFrame)
    State.cameraFrame = camera.CFrame
    State.cameraMode = "manual"
    camera.CameraType = Enum.CameraType.Scriptable
    State.baseShake = 0.012
    State.shakePower = 0
    State.shakeUntil = 0
    State.shakeDuration = 0
    RunService:BindToRenderStep(CAMERA_BIND_NAME, Enum.RenderPriority.Camera.Value + 1, function()
        if not State.running or not State.camera or not State.camera.Parent then
            return
        end
        faceHatredAtPlayer()
        local frame = State.cameraFrame
        local focus = State.cameraFocus
        if State.cameraMode == "look_fixed" and State.followObject and State.fixedCameraPosition then
            local targetFrame = getWorldFrame(State.followObject)
            if targetFrame then
                focus = targetFrame.Position
                local position = State.fixedCameraPosition
                if (position - focus).Magnitude < 0.01 then
                    position = position + Vector3.new(0, 0, 1)
                end
                frame = CFrame.lookAt(position, focus)
                State.cameraFrame = frame
            end
        elseif State.cameraMode == "follow" and State.followObject then
            local targetFrame = getWorldFrame(State.followObject)
            if targetFrame then
                focus = targetFrame.Position
                local position = focus + State.followOffset
                if (position - focus).Magnitude < 0.01 then
                    position = focus + Vector3.new(0, 0, 1)
                end
                frame = CFrame.lookAt(position, focus)
                State.cameraFrame = frame
            end
        elseif State.cameraMode == "player" and State.root and State.root.Parent then
            if State.camera.FieldOfViewMode ~= Enum.FieldOfViewMode.Vertical then
                State.camera.FieldOfViewMode = Enum.FieldOfViewMode.Vertical
            end
            if math.abs(State.camera.FieldOfView - CONFIG.PlayerLockFov) > 0.001 then
                State.camera.FieldOfView = CONFIG.PlayerLockFov
            end
            local holeFrame = getWorldFrame(State.blackHole)
            if holeFrame then
                focus = holeFrame.Position
                local position = (State.root.CFrame * State.playerCameraOffset).Position
                if (position - focus).Magnitude < 0.01 then
                    position = focus + Vector3.new(0, 0, 1)
                end
                frame = CFrame.lookAt(position, focus)
                State.cameraFrame = frame
            end
        end
        if not frame then
            return
        end
        local now = os.clock()
        local pulse = 0
        if now < State.shakeUntil and State.shakeDuration > 0 then
            pulse = State.shakePower * ((State.shakeUntil - now) / State.shakeDuration)
        end
        local amount = State.baseShake + pulse
        local x = math.noise(now * 11, 0, 0) * amount
        local y = math.noise(0, now * 13, 0) * amount
        local z = math.noise(0, 0, now * 9) * amount * 0.5
        if State.cameraMode == "look_fixed" then
            State.camera.CFrame = frame
        else
            State.camera.CFrame = frame * CFrame.new(x, y, z) * CFrame.Angles(y * 0.012, x * 0.012, z * 0.025)
        end
        if focus then
            State.camera.Focus = CFrame.new(focus)
        end
        if State.introBrand and State.introBrand.Parent then
            State.introBrand.Rotation = math.noise(now * 5, 10, 0) * 0.8
        end
        if State.introGradient and State.introGradient.Parent then
            State.introGradient.Offset = Vector2.new(math.sin(now * 2) * 0.65, 0)
        end
    end)
end

local function restoreCamera()
    pcall(function()
        RunService:UnbindFromRenderStep(CAMERA_BIND_NAME)
    end)
    local camera = State.camera
    local saved = State.cameraSnapshot
    State.cameraSnapshot = nil
    if camera and saved then
        pcall(function()
            if saved.fieldOfViewMode then
                camera.FieldOfViewMode = saved.fieldOfViewMode
            end
            camera.FieldOfView = saved.fieldOfView
            camera.CameraSubject = saved.cameraSubject
            if saved.cameraType == Enum.CameraType.Scriptable then
                camera.CFrame = saved.cframe
                camera.Focus = saved.focus
            end
            camera.CameraType = saved.cameraType
        end)
    end
end

local function moveCamera(token, target, duration, targetFov)
    if not alive(token) then
        return false
    end
    State.cameraMode = "manual"
    local initial = State.cameraFrame
    local initialFov = State.camera.FieldOfView
    return animate(token, duration, function(alpha)
        State.cameraFrame = initial:Lerp(target, alpha)
        if targetFov then
            State.camera.FieldOfView = initialFov + (targetFov - initialFov) * alpha
        end
    end)
end

local function startInitialZoom(token, target, duration, targetFov)
    local initial = State.cameraFrame
    local initialFov = State.camera.FieldOfView
    State.cameraMode = "zoom"
    task.spawn(function()
        local ok, err = pcall(function()
            animate(token, duration, function(alpha)
                if State.cameraMode == "zoom" then
                    State.cameraFrame = initial:Lerp(target, alpha)
                    State.camera.FieldOfView = initialFov + (targetFov - initialFov) * alpha
                end
            end)
        end)
        if not ok and alive(token) then
            Controller.Stop()
        end
    end)
end

local function returnPlayerCamera(token, holePosition)
    if not alive(token) then
        return false
    end
    local playerFrame = State.root.CFrame * State.playerCameraOffset
    State.cameraMode = "manual"
    State.cameraFrame = playerFrame
    State.cameraFocus = playerFrame.Position + playerFrame.LookVector * 10
    State.camera.CFrame = playerFrame
    State.camera.Focus = CFrame.new(State.cameraFocus)
    State.camera.FieldOfViewMode = Enum.FieldOfViewMode.Vertical
    State.camera.FieldOfView = CONFIG.PlayerLockFov
    RunService.RenderStepped:Wait()
    if not alive(token) then
        return false
    end
    local cameraPosition = playerFrame.Position
    if (holePosition - cameraPosition).Magnitude < 0.01 then
        cameraPosition = cameraPosition + Vector3.new(0, 0, 1)
    end
    local facingHole = CFrame.lookAt(cameraPosition, holePosition)
    State.cameraFocus = holePosition
    State.cameraFrame = facingHole
    State.camera.CFrame = facingHole
    State.camera.Focus = CFrame.new(holePosition)
    State.camera.CameraSubject = State.cameraSnapshot.cameraSubject or State.humanoid
    State.camera.CameraType = Enum.CameraType.Scriptable
    State.cameraMode = "player"
    return true
end

local function viewToward(origin, target, distance)
    local delta = origin - target
    local direction = delta.Magnitude > 0.01 and delta.Unit or Vector3.new(0, 0, 1)
    return CFrame.lookAt(target + direction * distance, target)
end

local function moveObject(token, object, target, duration)
    local initial = getWorldFrame(object)
    if not initial then
        error("Unable to move " .. object.Name)
    end
    return animate(token, duration, function(alpha)
        if not setWorldFrame(object, initial:Lerp(target, alpha)) then
            error("The moving object was removed during the scene")
        end
    end)
end

local function moveHatsBlackWithCamera(token, object)
    local initial = getWorldFrame(object)
    if not initial then
        error("HATSBLACK was not found during the ascent")
    end
    local target = initial + Vector3.new(0, CONFIG.BlackLift, 0)
    local fixedPosition = State.fixedCameraPosition
    local switched = false
    return animate(token, CONFIG.BlackLiftDuration, function(alpha)
        if not setWorldFrame(object, initial:Lerp(target, alpha)) then
            error("HATSBLACK was removed during the ascent")
        end
        if not switched and alpha >= 0.5 then
            switched = true
            local current = getWorldFrame(object).Position
            local delta = fixedPosition - current
            local direction = delta.Magnitude > 0.01 and delta.Unit or Vector3.new(0, 0, 1)
            State.followOffset = direction * CONFIG.HatsBlackCameraDistance
            State.cameraFrame = CFrame.lookAt(current + State.followOffset, current)
            State.cameraMode = "follow"
        end
    end)
end

local function replacementFrame(holePosition)
    local playerView = State.root.CFrame * State.playerCameraOffset
    local towardHole = holePosition - playerView.Position
    local horizontal = Vector3.new(towardHole.X, 0, towardHole.Z)
    if horizontal.Magnitude < 0.01 then
        local look = playerView.LookVector
        horizontal = Vector3.new(look.X, 0, look.Z)
    end
    if horizontal.Magnitude < 0.01 then
        local look = State.root.CFrame.LookVector
        horizontal = Vector3.new(look.X, 0, look.Z)
    end
    local direction = horizontal.Magnitude > 0.01 and horizontal.Unit or Vector3.new(0, 0, -1)
    local playerPosition = State.root.Position
    local position = Vector3.new(
        playerPosition.X + direction.X * CONFIG.ReplacementViewDistance,
        playerPosition.Y + CONFIG.ReplacementHoverHeight,
        playerPosition.Z + direction.Z * CONFIG.ReplacementViewDistance
    )
    return CFrame.new(position)
end

local function make(className, parent, properties)
    local object = Instance.new(className)
    if properties then
        for key, value in pairs(properties) do
            object[key] = value
        end
    end
    object.Parent = parent
    return object
end

-- CanvasGroup can render blank when a mobile client exceeds its texture budget.
-- On touch devices, use normal Frames and tween their visual properties instead.
local frameGroupAlpha = setmetatable({}, {__mode = "k"})
local frameGroupBases = setmetatable({}, {__mode = "k"})

local function makeGroup(parent, properties)
    if not UserInputService.TouchEnabled then
        return make("CanvasGroup", parent, properties)
    end
    local alpha = properties.GroupTransparency or 0
    properties.GroupTransparency = nil
    local group = make("Frame", parent, properties)
    frameGroupAlpha[group] = alpha
    -- Hide while building; avoids showing un-faded children for one frame.
    if alpha == 1 then
        group.Visible = false
    end
    return group
end

local function fadeGroup(group, duration, alpha)
    if group:IsA("CanvasGroup") then
        return playTween(group, duration, {GroupTransparency = alpha})
    end
    local previous = frameGroupAlpha[group] or 0
    local entries = frameGroupBases[group]
    if not entries then
        entries = {}
        frameGroupBases[group] = entries
        local objects = group:GetDescendants()
        table.insert(objects, group)
        for _, object in ipairs(objects) do
            local base = {}
            if object:IsA("GuiObject") then
                base.BackgroundTransparency = object.BackgroundTransparency
            end
            if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
                base.TextTransparency = object.TextTransparency
                base.TextStrokeTransparency = object.TextStrokeTransparency
            end
            if object:IsA("ImageLabel") or object:IsA("ImageButton") then
                base.ImageTransparency = object.ImageTransparency
            end
            if object:IsA("UIStroke") then
                base.Transparency = object.Transparency
            end
            if next(base) then
                entries[object] = base
            end
        end
    end
    for object, base in pairs(entries) do
        if object.Parent then
            local goal = {}
            for property, value in pairs(base) do
                object[property] = value + (1 - value) * previous
                goal[property] = value + (1 - value) * alpha
            end
            playTween(object, duration, goal)
        end
    end
    group.Visible = true
    frameGroupAlpha[group] = alpha
end

local function rounded(object, radius)
    return make("UICorner", object, {CornerRadius = UDim.new(0, radius)})
end

local function outline(object, color, transparency, thickness)
    return make("UIStroke", object, {
        Color = color,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
    })
end

local function makeScreen()
    local playerGui = player:WaitForChild("PlayerGui")
    local gui = make("ScreenGui", playerGui, {
        Name = "HatredPhaseTwoUI",
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 16000,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    State.gui = gui
    local scene = makeGroup(gui, {
        Name = "Scene",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        GroupTransparency = 0,
    })
    local topBar = make("Frame", scene, {
        Name = "TopBar",
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 0.075),
        Position = UDim2.fromScale(0, -0.075),
        ZIndex = 10,
    })
    local bottomBar = make("Frame", scene, {
        Name = "BottomBar",
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 0.075),
        Position = UDim2.fromScale(0, 1),
        ZIndex = 10,
    })
    local blackout = make("Frame", scene, {
        Name = "Blackout",
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 90,
    })
    local whiteFlash = make("Frame", scene, {
        Name = "WhiteFlash",
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 100,
    })
    local win = make("TextLabel", gui, {
        Name = "WinText",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(0.7, 0.15),
        BackgroundTransparency = 1,
        Text = "You won",
        TextColor3 = Color3.fromRGB(255, 244, 242),
        TextStrokeColor3 = Color3.fromRGB(93, 0, 0),
        TextStrokeTransparency = 1,
        TextTransparency = 1,
        TextScaled = true,
        Font = Enum.Font.GothamBold,
        ZIndex = 110,
    })
    make("UITextSizeConstraint", win, {MaxTextSize = 58, MinTextSize = 18})
    State.blur = make("BlurEffect", Lighting, {Name = "HatredPhaseTwoBlur", Size = 0})
    playTween(topBar, 1.25, {Position = UDim2.fromScale(0, 0)})
    playTween(bottomBar, 1.25, {Position = UDim2.fromScale(0, 0.925)})
    playTween(State.blur, 2, {Size = 2})
    return {gui = gui, scene = scene, blackout = blackout, whiteFlash = whiteFlash, win = win}
end

local function findSound(name)
    local folder = Workspace:FindFirstChild("HardCoreSound", true) or ReplicatedStorage:FindFirstChild("HardCoreSound", true) or SoundService:FindFirstChild("HardCoreSound", true)
    if not folder then
        return nil
    end
    local exact = folder:FindFirstChild(name, true)
    local result
    if exact and exact:IsA("Sound") then
        result = exact
    end
    if not result then
        for _, object in ipairs(folder:GetDescendants()) do
            if object:IsA("Sound") and string.lower(object.Name) == string.lower(name) then
                result = object
                break
            end
        end
    end
    if result and result:IsDescendantOf(ReplicatedStorage) then
        result = result:Clone()
        result.Parent = SoundService
        table.insert(State.ownedSounds, result)
    end
    return result
end

local function rememberSound(sound)
    if sound and not State.sharedSounds[sound] then
        local pending = PendingAudio[sound]
        if pending then
            PendingAudio[sound] = nil
            for _, connection in ipairs(pending.connections) do
                disconnect(connection)
            end
            if pending.fadeInTween then
                pcall(function()
                    pending.fadeInTween:Cancel()
                end)
            end
            if pending.saved and not pending.owned then
                pcall(function()
                    sound.Volume = pending.saved.volume
                    sound.Looped = pending.saved.looped
                end)
            end
        end
        State.sharedSounds[sound] = {volume = sound.Volume, looped = sound.Looped}
    end
end

local function startHatredMusic(token)
    local sound = findSound("HATRED")
    if not sound then
        return
    end
    rememberSound(sound)
    sound:Stop()
    local timeoutAt = os.clock() + CONFIG.HatredMusicLoadTimeout
    while alive(token) and sound.Parent and not sound.IsLoaded and os.clock() < timeoutAt do
        task.wait(0.05)
    end
    if not alive(token) then
        return
    end
    if not sound.Parent or not sound.IsLoaded then
        return
    end
    if sound.TimeLength > 0 and sound.TimeLength <= CONFIG.HatredMusicStart then
        return
    end
    sound.Volume = 0
    sound.Looped = true
    sound:Play()
    sound.TimePosition = CONFIG.HatredMusicStart
    State.musicFadeInSound = sound
    State.musicFadeInTween = playTween(sound, CONFIG.HatredMusicFadeIn, {Volume = CONFIG.HatredMusicVolume})
end

local function startHat2(token)
    local sound = findSound("HAT2")
    if sound then
        rememberSound(sound)
        sound:Stop()
        local timeoutAt = os.clock() + CONFIG.Hat2LoadTimeout
        while alive(token) and sound.Parent and not sound.IsLoaded and os.clock() < timeoutAt do
            task.wait(0.05)
        end
        if not alive(token) then
            return nil
        end
        if sound.Parent and sound.IsLoaded and (sound.TimeLength == 0 or sound.TimeLength > CONFIG.ScaleAt) then
            local played = pcall(function()
                sound.TimePosition = 0
                sound:Play()
            end)
            if not played then
                sound = nil
            end
        else
            sound = nil
        end
    end
    if not alive(token) then
        return nil
    end
    local now = os.clock()
    return {sound = sound, lastPosition = 0, lastProgressAt = now}
end

local function waitForSoundPosition(token, timeline, targetPosition)
    while alive(token) do
        local now = os.clock()
        local sound = timeline.sound
        if sound and sound.Parent and sound.Playing then
            local position = sound.TimePosition
            if position >= targetPosition then
                timeline.lastPosition = position
                timeline.lastProgressAt = now
                return true
            end
            if position > timeline.lastPosition + 0.001 then
                timeline.lastPosition = position
                timeline.lastProgressAt = now
            elseif now - timeline.lastProgressAt >= 2 then
                timeline.sound = nil
            end
        else
            timeline.sound = nil
        end
        -- Continue using elapsed time if HAT2 is missing, blocked or stalls.
        if not timeline.sound and timeline.lastPosition + now - timeline.lastProgressAt >= targetPosition then
            return true
        end
        task.wait(0.01)
    end
    return false
end

local function prepareCueSounds(token)
    local scaleSound = make("Sound", SoundService, {
        Name = "HatredPhaseTwoScaleLoop",
        SoundId = "rbxassetid://" .. CONFIG.ScaleSoundId,
        Volume = CONFIG.ScaleSoundVolume,
        Looped = true,
    })
    local appearanceSound = make("Sound", SoundService, {
        Name = "HatredPhaseTwoBlackHoleAppearance",
        SoundId = "rbxassetid://" .. CONFIG.BlackHoleAppearanceSoundId,
        Volume = CONFIG.BlackHoleAppearanceSoundVolume,
        Looped = false,
    })
    local expandedSound = make("Sound", SoundService, {
        Name = "HatredPhaseTwoExpandedLoop",
        SoundId = "rbxassetid://" .. CONFIG.BlackHoleExpandedSoundId,
        Volume = CONFIG.BlackHoleExpandedSoundVolume,
        Looped = true,
    })
    local endingSound = make("Sound", SoundService, {
        Name = "HatredPhaseTwoEnding",
        SoundId = "rbxassetid://" .. CONFIG.EndingSoundId,
        Volume = CONFIG.EndingSoundVolume,
        Looped = false,
    })
    State.effectSound = scaleSound
    State.appearanceSound = appearanceSound
    State.expandedSound = expandedSound
    State.endingSound = endingSound
    addConnection(appearanceSound.Ended:Connect(function()
        if State.appearanceSound == appearanceSound then
            State.appearanceSound = nil
        end
        destroy(appearanceSound)
    end))
    addConnection(endingSound.Ended:Connect(function()
        if State.endingSound == endingSound then
            State.endingSound = nil
        end
        destroy(endingSound)
    end))
    task.spawn(function()
        pcall(function()
            ContentProvider:PreloadAsync({scaleSound, appearanceSound, expandedSound, endingSound})
        end)
    end)
end

local function playCueSound(sound, label)
    if not sound or not sound.Parent then
        return
    end
    pcall(function()
        sound:Play()
    end)
end

local function startScaleSound()
    playCueSound(State.effectSound, "scale")
end

local function startAppearanceSound()
    playCueSound(State.appearanceSound, "appearance")
end

local function startExpandedSound()
    playCueSound(State.expandedSound, "expanded")
end

local function startEnding(screen, token)
    playCueSound(State.endingSound, "ending")
    local caption = makeGroup(screen.gui, {
        Name = "HatredAfterGameMessage",
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.fromScale(0.5, 0.88),
        Size = UDim2.new(0.8, 0, 0, 64),
        BackgroundTransparency = 1,
        GroupTransparency = 1,
        ZIndex = 120,
    })
    local text = make("TextLabel", caption, {
        Name = "Message",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "None of this feels real...",
        TextColor3 = Color3.fromRGB(255, 245, 242),
        TextStrokeColor3 = Color3.new(0, 0, 0),
        TextStrokeTransparency = 0.25,
        TextScaled = true,
        Font = Enum.Font.GothamMedium,
        ZIndex = 121,
    })
    make("UITextSizeConstraint", text, {MaxTextSize = 30, MinTextSize = 14})
    fadeGroup(caption, CONFIG.EndingTextFadeDuration, 0)
    task.spawn(function()
        if not waitCancelable(CONFIG.EndingTextFadeDuration + CONFIG.EndingTextHoldDuration, token) then
            return
        end
        fadeGroup(caption, CONFIG.EndingTextFadeDuration, 1)
        if not waitCancelable(CONFIG.EndingTextFadeDuration, token) then
            return
        end
        destroy(caption)
    end)
end

local function fadeSounds()
    for sound in pairs(State.sharedSounds) do
        if sound.Parent then
            playTween(sound, CONFIG.MusicFadeDuration, {Volume = 0})
        end
    end
    if State.effectSound and State.effectSound.Parent then
        playTween(State.effectSound, CONFIG.MusicFadeDuration, {Volume = 0})
    end
    if State.appearanceSound and State.appearanceSound.Parent then
        playTween(State.appearanceSound, CONFIG.MusicFadeDuration, {Volume = 0})
    end
    if State.expandedSound and State.expandedSound.Parent then
        playTween(State.expandedSound, CONFIG.MusicFadeDuration, {Volume = 0})
    end
end

local function finishSoundNaturally(sound, record)
    if not sound or not sound.Parent then
        if record.fadeInTween then
            pcall(function()
                record.fadeInTween:Cancel()
            end)
        end
        if record.owned then
            destroy(sound)
        end
        return
    end
    local entry = {connections = {}, saved = record.saved, owned = record.owned, fadeInTween = record.fadeInTween}
    PendingAudio[sound] = entry
    local function finish()
        if PendingAudio[sound] ~= entry then
            return
        end
        PendingAudio[sound] = nil
        for _, connection in ipairs(entry.connections) do
            disconnect(connection)
        end
        if entry.fadeInTween then
            pcall(function()
                entry.fadeInTween:Cancel()
            end)
        end
        pcall(function()
            sound:Pause()
        end)
        if entry.saved and not entry.owned then
            pcall(function()
                sound.Volume = entry.saved.volume
                sound.Looped = entry.saved.looped
            end)
        end
        if entry.owned then
            destroy(sound)
        end
    end
    local function connect(signal, callback)
        local ok, connection = pcall(function()
            return signal:Connect(callback)
        end)
        if ok and connection then
            table.insert(entry.connections, connection)
        end
    end
    connect(sound.Ended, finish)
    connect(sound.Stopped, finish)
    connect(sound.Paused, finish)
    pcall(function()
        connect(sound:GetPropertyChangedSignal("Playing"), function()
            if not sound.Playing then
                finish()
            end
        end)
        connect(sound:GetPropertyChangedSignal("Looped"), function()
            if PendingAudio[sound] == entry and sound.Looped then
                sound.Looped = false
            end
        end)
    end)
    pcall(function()
        sound.Looped = false
    end)
    if not sound.Playing then
        finish()
        return
    end
    task.spawn(function()
        local waitStarted = os.clock()
        while PendingAudio[sound] == entry do
            if not sound.Parent or not sound.Playing then
                finish()
                return
            end
            if not sound.IsLoaded and os.clock() - waitStarted > CONFIG.Hat2LoadTimeout then
                finish()
                return
            end
            task.wait(0.25)
        end
    end)
end

local function stopSounds(finishAfterDeath, finishEndingSound)
    local records = {}
    for sound, saved in pairs(State.sharedSounds) do
        records[sound] = {saved = saved, owned = false}
    end
    local function addOwned(sound)
        if sound then
            records[sound] = records[sound] or {}
            records[sound].owned = true
        end
    end
    for _, sound in ipairs(State.ownedSounds) do
        addOwned(sound)
    end
    addOwned(State.effectSound)
    addOwned(State.appearanceSound)
    addOwned(State.expandedSound)
    addOwned(State.endingSound)
    if finishEndingSound and State.endingSound and records[State.endingSound] then
        records[State.endingSound].finishNaturally = true
    end
    if finishAfterDeath and State.musicFadeInSound and records[State.musicFadeInSound] then
        records[State.musicFadeInSound].fadeInTween = State.musicFadeInTween
    end
    State.sharedSounds = {}
    State.ownedSounds = {}
    State.musicFadeInSound = nil
    State.musicFadeInTween = nil
    State.effectSound = nil
    State.appearanceSound = nil
    State.expandedSound = nil
    State.endingSound = nil
    for sound, record in pairs(records) do
        if finishAfterDeath or record.finishNaturally then
            finishSoundNaturally(sound, record)
        else
            pcall(function()
                sound:Stop()
                if record.saved and not record.owned then
                    sound.Volume = record.saved.volume
                    sound.Looped = record.saved.looped
                end
            end)
            if record.owned then
                destroy(sound)
            end
        end
    end
end

local function showWarning(scene, token)
    local prompt = makeGroup(scene, {
        Name = "EscapeWarning",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.38),
        Size = UDim2.new(0.86, 0, 0, 88),
        BackgroundTransparency = 1,
        GroupTransparency = 1,
        ZIndex = 35,
    })
    make("UISizeConstraint", prompt, {MaxSize = Vector2.new(930, 88)})
    local function label(text, x, width, color)
        local result = make("TextLabel", prompt, {
            Position = UDim2.fromScale(x, 0),
            Size = UDim2.fromScale(width, 1),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = color,
            TextStrokeColor3 = Color3.new(0, 0, 0),
            TextStrokeTransparency = 0.15,
            TextScaled = true,
            Font = Enum.Font.GothamBlack,
            ZIndex = 36,
        })
        make("UITextSizeConstraint", result, {MaxTextSize = 43, MinTextSize = 8})
        return result
    end
    label("Get out of ", 0, 0.38, Color3.fromRGB(255, 246, 242))
    local brand = label("HatRed", 0.38, 0.23, Color3.new(1, 1, 1))
    label(" control!!!", 0.61, 0.39, Color3.fromRGB(255, 246, 242))
    local gradient = make("UIGradient", brand, {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 28, 12)),
            ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 145, 24)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 35, 18)),
        }),
    })
    State.introBrand = brand
    State.introGradient = gradient
    fadeGroup(prompt, 0.5, 0)
    if not waitCancelable(3.3, token) then
        return false
    end
    fadeGroup(prompt, 0.5, 1)
    if not waitCancelable(0.55, token) then
        return false
    end
    State.introBrand = nil
    State.introGradient = nil
    destroy(prompt)
    return true
end

local function makeChallenge(scene)
    local group = makeGroup(scene, {
        Name = "EscapeChallenge",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.52),
        Size = UDim2.fromScale(0.88, 0.72),
        BackgroundColor3 = Color3.fromRGB(9, 4, 8),
        BackgroundTransparency = 0.09,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        ZIndex = 20,
    })
    make("UISizeConstraint", group, {MaxSize = UserInputService.TouchEnabled and Vector2.new(800, 590) or Vector2.new(640, 590)})
    rounded(group, 15)
    outline(group, Color3.fromRGB(186, 46, 35), 0.22, 2)
    local background = make("ImageLabel", group, {
        Name = "BackgroundTexture",
        BackgroundTransparency = 1,
        Image = "rbxassetid://108241048414941",
        ImageTransparency = 0.87,
        ScaleType = Enum.ScaleType.Crop,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 21,
    })
    rounded(background, 15)
    local function text(name, content, position, size, textSize, color, zIndex)
        return make("TextLabel", group, {
            Name = name,
            BackgroundTransparency = 1,
            Position = position,
            Size = size,
            Text = content,
            Font = Enum.Font.GothamBold,
            TextColor3 = color,
            TextSize = textSize,
            TextScaled = false,
            TextWrapped = true,
            ZIndex = zIndex or 23,
        })
    end
    local heading = text("Heading", "BREAK THE CONTROL", UDim2.fromScale(0.05, 0.035), UDim2.fromScale(0.9, 0.075), 20, Color3.fromRGB(255, 225, 214))
    heading.TextScaled = true
    make("UITextSizeConstraint", heading, {MaxTextSize = 22, MinTextSize = 12})
    local subheading = text("Subheading", "PRESS THE LETTER BEFORE TIME RUNS OUT", UDim2.fromScale(0.05, 0.12), UDim2.fromScale(0.9, 0.055), 13, Color3.fromRGB(185, 147, 142))
    subheading.TextScaled = true
    make("UITextSizeConstraint", subheading, {MaxTextSize = 13, MinTextSize = 8})
    local timer = text("Timer", "01:00", UDim2.fromScale(0.05, 0.2), UDim2.fromScale(0.9, 0.075), 25, Color3.fromRGB(255, 168, 128))
    timer.TextScaled = true
    make("UITextSizeConstraint", timer, {MaxTextSize = 28, MinTextSize = 12})
    local letter = text("Letter", "?", UDim2.fromScale(0.1, 0.275), UDim2.fromScale(0.8, 0.23), 80, Color3.fromRGB(255, 244, 238))
    letter.Font = Enum.Font.GothamBlack
    letter.TextScaled = true
    make("UITextSizeConstraint", letter, {MaxTextSize = 100, MinTextSize = 28})
    local letterGradient = make("UIGradient", letter, {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 94, 56)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 205, 167)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 69, 37)),
        }),
    })
    local track = make("Frame", group, {
        Name = "TimeTrack",
        BackgroundColor3 = Color3.fromRGB(52, 22, 23),
        BorderSizePixel = 0,
        Position = UDim2.fromScale(0.12, 0.515),
        Size = UDim2.fromScale(0.76, 0.016),
        ZIndex = 23,
    })
    rounded(track, 8)
    local fill = make("Frame", track, {
        Name = "Fill",
        BackgroundColor3 = Color3.fromRGB(255, 92, 49),
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 24,
    })
    rounded(fill, 8)
    local feedback = text("Feedback", "STAY FOCUSED", UDim2.fromScale(0.05, 0.55), UDim2.fromScale(0.9, 0.07), 14, Color3.fromRGB(232, 176, 157))
    feedback.TextScaled = true
    make("UITextSizeConstraint", feedback, {MaxTextSize = 16, MinTextSize = 9})
    local keyboard = make("Frame", group, {
        Name = "Keyboard",
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.07, 0.64),
        Size = UDim2.fromScale(0.86, 0.31),
        ZIndex = 24,
    })
    local buttons = {}
    local rows = {"QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"}
    local keyPitch = 0.10
    for rowIndex, letters in ipairs(rows) do
        local left = (1 - #letters * keyPitch) / 2
        for index = 1, #letters do
            local char = letters:sub(index, index)
            local button = make("TextButton", keyboard, {
                Name = "Key" .. char,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(left + (index - 0.5) * keyPitch, (rowIndex - 0.5) / 3),
                Size = UDim2.new(keyPitch, -3, 1 / 3, -4),
                BackgroundColor3 = Color3.fromRGB(48, 24, 25),
                BackgroundTransparency = 0.12,
                BorderSizePixel = 0,
                Active = true,
                Selectable = false,
                AutoButtonColor = true,
                Text = char,
                TextColor3 = Color3.fromRGB(251, 225, 218),
                Font = Enum.Font.GothamBold,
                TextScaled = true,
                ZIndex = 25,
            })
            rounded(button, 5)
            make("UITextSizeConstraint", button, {MaxTextSize = 26, MinTextSize = 8})
            buttons[char] = button
        end
    end
    return {group = group, heading = heading, subheading = subheading, timer = timer, letter = letter, gradient = letterGradient, track = track, fill = fill, feedback = feedback, keyboard = keyboard, buttons = buttons}
end

local function touchControlsPreferred()
    return UserInputService.TouchEnabled
end

local function layoutChallenge(ui, touch)
    ui.keyboard.Visible = touch
    if touch then
        ui.group.Size = UDim2.fromScale(0.96, 0.80)
        ui.group.Position = UDim2.fromScale(0.5, 0.5)
        ui.heading.Position, ui.heading.Size = UDim2.fromScale(0.05, 0.025), UDim2.fromScale(0.9, 0.075)
        ui.subheading.Position, ui.subheading.Size = UDim2.fromScale(0.05, 0.105), UDim2.fromScale(0.9, 0.06)
        ui.subheading.Text = "TAP THE LETTER BEFORE TIME RUNS OUT"
        ui.timer.Position, ui.timer.Size = UDim2.fromScale(0.05, 0.175), UDim2.fromScale(0.9, 0.075)
        ui.letter.Position, ui.letter.Size = UDim2.fromScale(0.1, 0.25), UDim2.fromScale(0.8, 0.19)
        ui.track.Position, ui.track.Size = UDim2.fromScale(0.08, 0.455), UDim2.fromScale(0.84, 0.02)
        ui.feedback.Position, ui.feedback.Size = UDim2.fromScale(0.05, 0.49), UDim2.fromScale(0.9, 0.065)
        ui.keyboard.Position = UDim2.fromScale(0.025, 0.575)
        ui.keyboard.Size = UDim2.fromScale(0.95, 0.40)
    else
        ui.group.Size = UDim2.fromScale(0.72, 0.51)
        ui.heading.Position, ui.heading.Size = UDim2.fromScale(0.05, 0.045), UDim2.fromScale(0.9, 0.12)
        ui.subheading.Position, ui.subheading.Size = UDim2.fromScale(0.05, 0.16), UDim2.fromScale(0.9, 0.08)
        ui.timer.Position, ui.timer.Size = UDim2.fromScale(0.05, 0.27), UDim2.fromScale(0.9, 0.1)
        ui.letter.Position, ui.letter.Size = UDim2.fromScale(0.1, 0.37), UDim2.fromScale(0.8, 0.32)
        ui.track.Position, ui.track.Size = UDim2.fromScale(0.12, 0.72), UDim2.fromScale(0.76, 0.018)
        ui.feedback.Position, ui.feedback.Size = UDim2.fromScale(0.05, 0.78), UDim2.fromScale(0.9, 0.1)
    end
end

local function startSuction(scene, token)
    local overlay = make("Frame", scene, {
        Name = "SuctionEffect",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 15,
    })
    State.suctionOverlay = overlay
    local streaks = {}
    for index = 1, 26 do
        local angle = (index / 26) * math.pi * 2
        local streak = make("Frame", overlay, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = index % 3 == 0 and Color3.fromRGB(255, 109, 69) or Color3.fromRGB(255, 238, 229),
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
            Rotation = math.deg(angle),
            ZIndex = 16,
        })
        rounded(streak, 4)
        table.insert(streaks, {frame = streak, angle = angle, offset = (index % 7) / 7})
    end
    local startedAt = os.clock()
    addConnection(RunService.RenderStepped:Connect(function()
        if not alive(token) or not overlay.Parent or State.ending then
            return
        end
        local elapsed = os.clock() - startedAt
        local subtle = State.cameraMode == "player"
        for _, item in ipairs(streaks) do
            local progress = (elapsed * CONFIG.SuctionStreakSpeed + item.offset) % 1
            local radius = 0.72 * (1 - progress)
            item.frame.Position = UDim2.fromScale(0.5 + math.cos(item.angle) * radius, 0.5 + math.sin(item.angle) * radius)
            item.frame.Size = UDim2.new(0.03 + 0.12 * (1 - progress), 0, 0, 2 + 5 * (1 - progress))
            item.frame.BackgroundTransparency = math.clamp((subtle and 0.45 or 0.2) + 0.45 * progress, 0, 1)
        end
    end))
end

local function startChromaticRadial(scene, token)
    local overlay = make("Frame", scene, {
        Name = "ChromaticRadial",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 17,
    })
    State.chromaticOverlay = overlay
    local colors = {
        Color3.fromRGB(255, 45, 45),
        Color3.fromRGB(55, 255, 105),
        Color3.fromRGB(55, 110, 255),
    }
    local edgeToCenter = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.48),
        NumberSequenceKeypoint.new(0.5, 0.82),
        NumberSequenceKeypoint.new(1, 1),
    })
    local centerToEdge = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.82),
        NumberSequenceKeypoint.new(1, 0.48),
    })
    local edges = {
        {name = "LeftEdge", position = UDim2.fromScale(0, 0), size = UDim2.fromScale(0.3, 1), color = colors[1], rotation = 0, fade = edgeToCenter},
        {name = "RightEdge", position = UDim2.fromScale(0.7, 0), size = UDim2.fromScale(0.3, 1), color = colors[3], rotation = 0, fade = centerToEdge},
        {name = "TopEdge", position = UDim2.fromScale(0, 0), size = UDim2.fromScale(1, 0.3), color = colors[3], rotation = 90, fade = edgeToCenter},
        {name = "BottomEdge", position = UDim2.fromScale(0, 0.7), size = UDim2.fromScale(1, 0.3), color = colors[2], rotation = 90, fade = centerToEdge},
    }
    for _, edge in ipairs(edges) do
        local frame = make("Frame", overlay, {
            Name = edge.name,
            Position = edge.position,
            Size = edge.size,
            BackgroundColor3 = edge.color,
            BackgroundTransparency = 0.8,
            BorderSizePixel = 0,
            ZIndex = 17,
        })
        make("UIGradient", frame, {Rotation = edge.rotation, Transparency = edge.fade})
    end
    local rays = {}
    local transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.22, 1),
        NumberSequenceKeypoint.new(0.55, 0.88),
        NumberSequenceKeypoint.new(0.84, 0.56),
        NumberSequenceKeypoint.new(1, 0.78),
    })
    local rayCount = UserInputService.TouchEnabled and 8 or 16
    for index = 1, rayCount do
        local baseAngle = (index - 1) * math.pi * 2 / rayCount
        for channel, color in ipairs(colors) do
            for layer = 1, 2 do
                local ray = make("Frame", overlay, {
                    Name = "Ray" .. index .. "_" .. channel .. "_" .. layer,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = color,
                    BackgroundTransparency = layer == 1 and 0.68 or 0.42,
                    BorderSizePixel = 0,
                    ZIndex = 18,
                })
                make("UIGradient", ray, {Transparency = transparency})
                table.insert(rays, {
                    frame = ray,
                    angle = baseAngle + (channel - 2) * 0.014,
                    width = layer == 1 and 28 or 5,
                    index = index,
                })
            end
        end
    end
    local startedAt = os.clock()
    local lastUpdate = -1
    addConnection(RunService.RenderStepped:Connect(function()
        if not alive(token) or not overlay.Parent then
            return
        end
        local elapsed = os.clock() - startedAt
        if lastUpdate >= 0 and elapsed - lastUpdate < 0.06 then
            return
        end
        lastUpdate = elapsed
        local viewport = State.camera and State.camera.ViewportSize
        local width = viewport and viewport.X > 1 and viewport.X or 1280
        local height = viewport and viewport.Y > 1 and viewport.Y or 720
        local length = math.sqrt(width * width + height * height) * 0.78
        for _, ray in ipairs(rays) do
            local angle = ray.angle + math.sin(elapsed * 2.1 + ray.index) * 0.009
            ray.frame.Position = UDim2.new(0.5, math.cos(angle) * length * 0.5, 0.5, math.sin(angle) * length * 0.5)
            ray.frame.Size = UDim2.fromOffset(length, ray.width)
            ray.frame.Rotation = math.deg(angle)
        end
    end))
end

local function startBlackHoleJitter(token)
    local hole = State.blackHole
    if not hole or not hole.Parent then
        return
    end
    local startedAt = os.clock()
    local lastUpdate = -math.huge
    local lastOffset = CFrame.new()
    addConnection(RunService.Heartbeat:Connect(function()
        if not alive(token) or not hole.Parent then
            return
        end
        local now = os.clock()
        if now - lastUpdate < 1 / 30 then
            return
        end
        lastUpdate = now
        local elapsed = now - startedAt
        local positionStrength = CONFIG.BlackHoleModelShakePosition
        local rotationStrength = CONFIG.BlackHoleModelShakeRotation
        local offset = CFrame.new(
            math.noise(elapsed * 13, 10, 0) * positionStrength,
            math.noise(0, elapsed * 15, 7) * positionStrength * 0.75,
            math.noise(5, 0, elapsed * 11) * positionStrength * 0.55
        ) * CFrame.Angles(
            math.rad(math.noise(elapsed * 12, 2, 0) * rotationStrength),
            math.rad(math.noise(3, elapsed * 14, 0) * rotationStrength),
            math.rad(math.noise(0, 4, elapsed * 10) * rotationStrength * 0.65)
        )
        hole:PivotTo(hole:GetPivot() * lastOffset:Inverse() * offset)
        lastOffset = offset
    end))
end

local function suctionImpact(token)
    local initial = State.cameraFrame
    local holeFrame = getWorldFrame(State.blackHole)
    local focus = holeFrame and holeFrame.Position
    local target = initial
    if focus then
        local distance = (initial.Position - focus).Magnitude
        target = viewToward(initial.Position, focus, math.max(1, distance * CONFIG.SuctionDistanceFactor))
    end
    local startingFov = State.camera.FieldOfView
    return animate(token, CONFIG.SuctionDuration, function(alpha)
        State.cameraFrame = initial:Lerp(target, alpha)
        State.camera.FieldOfView = startingFov + (CONFIG.SuctionWideFov - startingFov) * alpha
    end)
end

local function killForWrongInput(challenge)
    if not challenge.active then
        return
    end
    challenge.active = false
    challenge.failed = true
    local humanoid = State.humanoid
    local fired, err = pcall(function()
        if type(replicatesignal) ~= "function" then
            error("replicatesignal is unavailable")
        end
        replicatesignal(player.Kill)
    end)
    if not fired then
        pcall(function()
            if humanoid and humanoid.Parent then
                humanoid.Health = 0
            end
        end)
    end
    Controller.Stop("death")
end

local function runChallenge(scene, token)
    local ui = makeChallenge(scene)
    local challenge = {
        active = true,
        target = nil,
        correct = 0,
        wrong = 0,
        missed = 0,
        deadline = 0,
        window = 0,
        readyAt = 0,
        lastTarget = nil,
        isFake = false,
        fakeKey = nil,
        fakeUntil = 0,
        fakeShownAt = 0,
        revealedAt = 0,
    }
    State.challenge = challenge
    layoutChallenge(ui, touchControlsPreferred())
    -- Touch capability stays stable even when a Bluetooth keyboard is connected.
    -- The virtual keys remain available while physical keyboard input also works.
    State.mouseSnapshot = {
        behavior = UserInputService.MouseBehavior,
        icon = UserInputService.MouseIconEnabled,
    }
    pcall(function()
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        UserInputService.MouseIconEnabled = true
    end)
    fadeGroup(ui.group, 0.5, 0)
    local startedAt = os.clock()
    local finishedAt = startedAt + CONFIG.KeyboardDuration
    local promptsSinceDecoy = 0

    local function submit(char)
        if not alive(token) or not challenge.active or not challenge.target or os.clock() >= challenge.deadline then
            return
        end
        if challenge.isFake then
            challenge.wrong = challenge.wrong + 1
            killForWrongInput(challenge)
            return
        end
        if char == challenge.target then
            challenge.correct = challenge.correct + 1
            challenge.lastTarget = challenge.target
            challenge.target = nil
            challenge.readyAt = os.clock() + CONFIG.PromptGap
            ui.feedback.Text = "CORRECT"
            ui.feedback.TextColor3 = Color3.fromRGB(255, 208, 160)
        else
            challenge.wrong = challenge.wrong + 1
            killForWrongInput(challenge)
        end
    end

    for char, button in pairs(ui.buttons) do
        local key = char
        -- Touch submits on press, not release, to avoid losing time on fast prompts.
        addConnection(button.InputBegan:Connect(function(input)
            if ui.keyboard.Visible and input.UserInputType == Enum.UserInputType.Touch then
                submit(key)
            end
        end))
        -- Do not submit the same touch a second time on Activated.
        addConnection(button.Activated:Connect(function(input)
            if ui.keyboard.Visible and input and input.UserInputType ~= Enum.UserInputType.Touch then
                submit(key)
            end
        end))
    end
    local digitKeys = {
        Zero = true, One = true, Two = true, Three = true, Four = true,
        Five = true, Six = true, Seven = true, Eight = true, Nine = true,
        KeypadZero = true, KeypadOne = true, KeypadTwo = true, KeypadThree = true, KeypadFour = true,
        KeypadFive = true, KeypadSix = true, KeypadSeven = true, KeypadEight = true, KeypadNine = true,
    }
    addConnection(UserInputService.InputBegan:Connect(function(input)
        if not challenge.active or UserInputService:GetFocusedTextBox() then
            return
        end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            local keyName = input.KeyCode.Name
            if type(keyName) == "string" and keyName:match("^[A-Z]$") then
                submit(keyName)
            elseif digitKeys[keyName] then
                submit(keyName)
            end
        end
    end))

    while alive(token) and os.clock() < finishedAt do
        local now = os.clock()
        local elapsed = now - startedAt
        local remaining = math.max(0, finishedAt - now)
        local secondsShown = math.ceil(remaining)
        ui.timer.Text = string.format("%02d:%02d", math.floor(secondsShown / 60), secondsShown % 60)
        ui.gradient.Offset = Vector2.new(math.sin(now * 2.4) * 0.65, 0)
        if challenge.target and challenge.isFake and now >= challenge.fakeUntil then
            challenge.isFake = false
            challenge.fakeKey = nil
            challenge.revealedAt = now
            challenge.deadline = math.min(finishedAt, now + challenge.window)
            ui.letter.Text = challenge.target
        end
        if challenge.target and not challenge.isFake and now >= challenge.deadline then
            challenge.missed = challenge.missed + 1
            challenge.lastTarget = challenge.target
            challenge.target = nil
            challenge.readyAt = now + CONFIG.PromptGap
            ui.feedback.Text = "TOO SLOW"
            ui.feedback.TextColor3 = Color3.fromRGB(255, 87, 67)
        end
        if not challenge.target and now >= challenge.readyAt then
            local available = "ABCDEFGHIKLNOPQRSTUVWXYZ"
            local index = math.random(1, #available)
            local nextKey = available:sub(index, index)
            if nextKey == challenge.lastTarget then
                index = ((index - 1 + math.random(1, #available - 1)) % #available) + 1
                nextKey = available:sub(index, index)
            end
            challenge.target = nextKey
            local progress = math.clamp(elapsed / CONFIG.KeyboardDuration, 0, 1)
            local difficulty = progress ^ CONFIG.PromptDifficultyCurve
            challenge.window = CONFIG.PromptStartWindow + (CONFIG.PromptEndWindow - CONFIG.PromptStartWindow) * difficulty
            promptsSinceDecoy = promptsSinceDecoy + 1
            challenge.isFake = remaining > CONFIG.DecoyDuration + 0.05 and (
                promptsSinceDecoy >= CONFIG.DecoyIntervalMax
                or (promptsSinceDecoy >= CONFIG.DecoyIntervalMin and math.random() < CONFIG.DecoyChance)
            )
            if challenge.isFake then
                promptsSinceDecoy = 0
                local fakeIndex = math.random(1, #available)
                if fakeIndex == index then
                    fakeIndex = ((fakeIndex - 1 + math.random(1, #available - 1)) % #available) + 1
                end
                challenge.fakeKey = available:sub(fakeIndex, fakeIndex)
                challenge.fakeShownAt = now
                challenge.fakeUntil = now + CONFIG.DecoyDuration
                challenge.deadline = finishedAt
                ui.letter.Text = challenge.fakeKey
            else
                challenge.fakeKey = nil
                challenge.revealedAt = now
                challenge.deadline = math.min(finishedAt, now + challenge.window)
                ui.letter.Text = nextKey
            end
            ui.feedback.Text = "PRESS THE MATCHING LETTER"
            ui.feedback.TextColor3 = Color3.fromRGB(232, 176, 157)
        end
        if challenge.target and challenge.isFake then
            ui.fill.Size = UDim2.fromScale(1, 1)
        elseif challenge.target then
            local fraction = math.clamp((challenge.deadline - now) / challenge.window, 0, 1)
            ui.fill.Size = UDim2.fromScale(fraction, 1)
        else
            ui.fill.Size = UDim2.fromScale(0, 1)
        end
        task.wait(0.04)
    end
    challenge.active = false
    if not alive(token) then
        return nil
    end
    if challenge.target and not challenge.isFake and os.clock() >= challenge.deadline then
        challenge.missed = challenge.missed + 1
        challenge.target = nil
    end
    ui.keyboard.Visible = false
    ui.fill.Size = UDim2.fromScale(0, 1)
    return ui
end

local function cleanup(finishAfterDeath)
    State.running = false
    if State.challenge then
        State.challenge.active = false
    end
    for _, connection in ipairs(State.connections) do
        disconnect(connection)
    end
    State.connections = {}
    local fadeInToPreserve = finishAfterDeath and State.musicFadeInTween or nil
    for _, tween in ipairs(State.tweens) do
        if tween ~= fadeInToPreserve then
            pcall(function()
                tween:Cancel()
            end)
        end
    end
    State.tweens = {}
    stopSounds(finishAfterDeath, State.ending and not finishAfterDeath)
    restoreRooms()
    restoreCamera()
    restorePlayer()
    if State.mouseSnapshot then
        pcall(function()
            UserInputService.MouseBehavior = State.mouseSnapshot.behavior
            UserInputService.MouseIconEnabled = State.mouseSnapshot.icon
        end)
        State.mouseSnapshot = nil
    end
    destroy(State.hatred)
    destroy(State.preloadedHatred)
    destroy(State.blackHole)
    destroy(State.blur)
    destroy(State.gui)
    State.hatred = nil
    State.preloadedHatred = nil
    State.blackHole = nil
    State.blur = nil
    State.gui = nil
    State.challenge = nil
    State.suctionOverlay = nil
    State.chromaticOverlay = nil
    State.fixedCameraPosition = nil
    State.introBrand = nil
    State.introGradient = nil
    State.ending = false
end

function Controller.Stop(reason)
    if State.running then
        State.token = State.token + 1
        cleanup(reason == "death")
    end
end

local function runEvent()
    if State.running then
        return
    end
    State.running = true
    State.ending = false
    Controller.LastError = nil
    State.token = State.token + 1
    local token = State.token
    local ok, err = xpcall(function()
        local character = player.Character or player.CharacterAdded:Wait()
        local root = character:WaitForChild("HumanoidRootPart", 10)
        local humanoid = character:WaitForChild("Humanoid", 10)
        if not root or not root:IsA("BasePart") or not humanoid or not humanoid:IsA("Humanoid") then
            error("The player's HumanoidRootPart or Humanoid was not found")
        end
        local rooms, _, entrance = findRoomEntrance(token)
        if not alive(token) then
            return
        end
        local hatred = loadModel(CONFIG.HatredModelId, "HatredPhaseTwoModel")
        State.hatred = hatred
        hatred.Name = "HatredPhaseTwoEntity"
        local head = hatred:FindFirstChild("Head1", true)
        local hatsBlack = head and head:FindFirstChild("HATSBLACK", true)
        if not head or not getWorldFrame(head) or not hatsBlack or not getWorldFrame(hatsBlack) then
            error("The HATRED model must contain Head1 with a HATSBLACK descendant")
        end
        hideModelForReveal(head)
        local spawnPosition = (entrance.CFrame * CFrame.new(0, 5, -15)).Position
        local playerPosition = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position or root.Position
        local facing = Vector3.new(playerPosition.X, spawnPosition.Y, playerPosition.Z)
        if (facing - spawnPosition).Magnitude < 0.01 then
            facing = spawnPosition + Vector3.new(0, 0, -1)
        end
        hatred.Parent = Workspace
        hatred:PivotTo(CFrame.lookAt(spawnPosition, facing) * CFrame.Angles(0, math.rad(CONFIG.HatredFacingOffsetDegrees), 0))
        lockPlayer(root, humanoid)
        setupCamera(root)
        local screen = makeScreen()
        prepareCueSounds(token)
        addConnection(humanoid.Died:Connect(function()
            Controller.Stop("death")
        end))
        addConnection(player.CharacterRemoving:Connect(function(oldCharacter)
            if oldCharacter == character then
                Controller.Stop(humanoid.Health <= 0 and "death" or nil)
            end
        end))

        local hatredPosition = hatred:GetPivot().Position
        State.cameraFocus = hatredPosition
        local closeToHatred = viewToward(State.cameraFrame.Position, hatredPosition, 6)
        if not moveCamera(token, closeToHatred, CONFIG.CameraFlightDuration, 62) then
            return
        end
        startHatredMusic(token)
        if not waitCancelable(CONFIG.HatredMusicFadeIn, token) then
            return
        end

        local headFrame = getWorldFrame(head)
        local liftedHead = (headFrame + Vector3.new(0, CONFIG.HeadLift, 0)) * CFrame.Angles(0, math.rad(CONFIG.HeadRotationDegrees), 0)
        if not moveObject(token, head, liftedHead, CONFIG.HeadMoveDuration) then
            return
        end
        local blackFrame = getWorldFrame(hatsBlack)
        if not blackFrame then
            error("HATSBLACK disappeared during the scene")
        end
        State.cameraFocus = blackFrame.Position
        State.followObject = hatsBlack
        State.fixedCameraPosition = State.cameraFrame.Position
        State.cameraMode = "look_fixed"
        if not fadeModelIn(head, token) then
            return
        end
        hideRooms(rooms)

        if not moveHatsBlackWithCamera(token, hatsBlack) then
            return
        end
        shakeFor(0.09, 0.55)
        screen.whiteFlash.BackgroundTransparency = 0
        playTween(screen.whiteFlash, 0.22, {BackgroundTransparency = 1})

        local hole = loadModel(CONFIG.BlackHoleModelId, "HatredBlackHoleModel")
        State.blackHole = hole
        hole.Name = "HatredPhaseTwoBlackHole"
        hole.Parent = Workspace
        blackFrame = getWorldFrame(hatsBlack)
        hole:PivotTo(blackFrame)
        startAppearanceSound()
        local originalScale = hole:GetScale()
        local originalSize = hole:GetExtentsSize().Magnitude
        local replacement = loadModel(CONFIG.ReplacementHatredModelId, "HatredPhaseTwoReplacementModel")
        State.preloadedHatred = replacement
        replacement.Name = "HatredPhaseTwoReplacement"
        State.cameraMode = "manual"
        local holePosition = hole:GetPivot().Position
        State.cameraFocus = holePosition
        local hat2 = startHat2(token)
        if not hat2 or not alive(token) then
            return
        end
        startInitialZoom(token, viewToward(State.cameraFrame.Position, holePosition, 3.5), CONFIG.InitialZoomDuration, 38)
        if not waitForSoundPosition(token, hat2, CONFIG.BlackoutAt) then
            return
        end
        State.cameraMode = "manual"
        screen.blackout.BackgroundTransparency = 0
        holePosition = hole:GetPivot().Position
        replacement.Parent = Workspace
        replacement:PivotTo(replacementFrame(holePosition))
        destroy(State.hatred)
        State.hatred = replacement
        State.preloadedHatred = nil
        faceHatredAtPlayer()
        if not waitForSoundPosition(token, hat2, CONFIG.ScaleAt) then
            return
        end
        if CONFIG.ScaleAt <= CONFIG.BlackoutAt then
            RunService.RenderStepped:Wait()
            if not alive(token) then
                return
            end
        end

        holePosition = hole:GetPivot().Position
        local pulledBackDistance = math.clamp(originalSize * CONFIG.BlackHoleScale * CONFIG.BlackHolePullbackMultiplier, 60, 2000)
        State.cameraFrame = viewToward(State.cameraFrame.Position, holePosition, pulledBackDistance)
        State.cameraFocus = holePosition
        State.camera.FieldOfView = CONFIG.BlackHoleWideFov
        startScaleSound()
        startSuction(screen.scene, token)
        State.baseShake = CONFIG.BlackHoleImpactShake
        shakeFor(1.8, 1.2)
        playTween(screen.blackout, 0.28, {BackgroundTransparency = 1})
        if not animate(token, CONFIG.ScaleDuration, function(alpha)
            hole:ScaleTo(originalScale * (1 + (CONFIG.BlackHoleScale - 1) * alpha))
        end) then
            return
        end
        startExpandedSound()
        startBlackHoleJitter(token)
        State.baseShake = CONFIG.BlackHoleShakeStrength
        shakeFor(3, 1.6)
        screen.whiteFlash.BackgroundTransparency = 0.15
        playTween(screen.whiteFlash, 0.3, {BackgroundTransparency = 1})
        playTween(State.blur, 0.35, {Size = 0})
        startChromaticRadial(screen.scene, token)
        if not suctionImpact(token) then
            return
        end
        if not returnPlayerCamera(token, hole:GetPivot().Position) then
            return
        end
        if not showWarning(screen.scene, token) then
            return
        end
        local challengeUI = runChallenge(screen.scene, token)
        if not challengeUI or not alive(token) then
            return
        end
        Controller.LastResult = {
            correct = State.challenge.correct,
            wrong = State.challenge.wrong,
            missed = State.challenge.missed,
        }
        State.ending = true
        playTween(screen.blackout, 0.3, {BackgroundTransparency = 0})
        if not waitCancelable(0.35, token) then
            return
        end
        restoreRooms()
        destroy(State.hatred)
        destroy(State.blackHole)
        State.hatred = nil
        State.blackHole = nil
        challengeUI.group.Visible = false
        restoreCamera()
        startEnding(screen, token)
        screen.win.TextTransparency = 1
        screen.win.TextStrokeTransparency = 1
        playTween(screen.win, 0.75, {TextTransparency = 0, TextStrokeTransparency = 0.2})
        fadeGroup(screen.scene, CONFIG.ScreenFadeDuration, 1)
        playTween(State.blur, CONFIG.ScreenFadeDuration, {Size = 0})
        fadeSounds()
        if not waitCancelable(2, token) then
            return
        end
        playTween(screen.win, math.max(1, CONFIG.ScreenFadeDuration - 2), {TextTransparency = 1, TextStrokeTransparency = 1})
        if not waitCancelable(math.max(CONFIG.ScreenFadeDuration, CONFIG.MusicFadeDuration) - 2 + 0.1, token) then
            return
        end
    end, debug.traceback)
    if State.token ~= token then
        return
    end
    if not ok then
        Controller.LastError = tostring(err)
    end
    cleanup()
end

Controller.Start = runEvent
task.spawn(runEvent)
end

function entityBehaviors.Claim()
local currentLoadedRoom=workspace.CurrentRooms[game:GetService("ReplicatedStorage").GameData.LatestRoom.Value]
local eyes=game:GetObjects("rbxassetid://117078342673507")[1]
 
local num=0

if currentLoadedRoom:FindFirstChild("Nodes") then
   num = math.floor(#currentLoadedRoom.Nodes:GetChildren()/2)
end

eyes.RushNew.CFrame=(
	num==0 and currentLoadedRoom[currentLoadedRoom.Name] or currentLoadedRoom.Nodes[num]
).CFrame+Vector3.new(0,5,0)

eyes.Parent=workspace
				local function canSeeTarget(target,size)
					if killed == true then
						return
					end
					local origin = eyes.RushNew.Position
					local direction = (target.HumanoidRootPart.Position - eyes.RushNew.Position).unit * size
					local ray = Ray.new(origin, direction)

					local hit, pos = workspace:FindPartOnRay(ray, eyes.RushNew)


					if hit then
						if hit:IsDescendantOf(target) then
							killed = true
							return true
						end
					else
						return false
					end
				end
local particle = eyes.RushNew.Attachment
particle.ParticleEmitter.Enabled = false
particle.Spark.Enabled = false
    local death = Instance.new("Sound")
    death.Parent = workspace
    death.Name = "die"
    death.SoundId = "rbxassetid://5867708670"
    death.Volume = 0.7
    death.Pitch = 1
    local distort = Instance.new("DistortionSoundEffect")
    distort.Level = 0.9
    distort.Parent = death
    local cue = Instance.new("Sound")
    cue.Parent = workspace
    cue.Name = "Bubbles"
    cue.SoundId = "rbxassetid://9113601215"
    cue.Volume = 1
    cue.Pitch = 0.6
    local distort = Instance.new("DistortionSoundEffect")
    distort.Level = 0.7
    distort.Parent = cue
    cue.TimePosition = 1.25
wait(0.5)
particle.Spark.Enabled = true
cue:Play()
    wait(2)

				spawn(function()
					while eyes ~= nil do wait(0.2)
						local v = game.Players.LocalPlayer
						local parent = script.Parent
						if v.Character ~= nil and not v.Character:GetAttribute("Hiding") then
							if canSeeTarget(v.Character,50) then
								v.Character:FindFirstChildWhichIsA("Humanoid"):TakeDamage(100)
				game:GetService("ReplicatedStorage").GameStats["Player_".. game.Players.LocalPlayer.Name].Total.DeathCause.Value = "Claim"
				death:Play()
				local speaker = game.Players.LocalPlayer.Character
		for i,v in pairs(speaker:GetChildren()) do
			if v:IsA("BasePart") and
				v.Name == "Head" or
				v.Name == "RightUpperLeg" or
				v.Name == "LeftUpperLeg" or
				v.Name == "RightUpperArm" or
				v.Name == "LeftUpperArm" or
				v.Name == "RightLowerLeg" or
				v.Name == "LeftLowerLeg" or
				v.Name == "RightLowerArm" or
				v.Name == "LeftLowerArm" or
				v.Name == "RightFoot" or
				v.Name == "LeftFoot" or
				v.Name == "RightHand" or
				v.Name == "LeftHand" or
				v.Name == "UpperTorso" or
				v.Name == "LowerTorso" then
				v:Destroy()
			end
		end
		        wait(1.8)
		        loadstring(game:HttpGet("https://raw.githubusercontent.com/check78/GuidingLight/main/ClaimDie.txt"))()
							end
						end
					end
				end)
    particle.ParticleEmitter.Enabled = true
    local TweenService = game:GetService("TweenService")
    local cue2 = Instance.new("Sound")
    cue2.Parent = eyes.RushNew
    cue2.Name = "Idle"
    cue2.SoundId = "rbxassetid://8256091246"
    cue2.Volume = 1
    cue2.Pitch = 4
    local distort = Instance.new("DistortionSoundEffect")
    distort.Level = 0.9
    distort.Parent = cue2
local fl = Instance.new("FlangeSoundEffect")
fl.Depth = 0.06
fl.Mix = 0.85
fl.Rate = 5
fl.Parent = cue2
	cue2.RollOffMaxDistance = 90
	cue2.RollOffMinDistance = 5
	cue2.RollOffMode = Enum.RollOffMode.LinearSquare
    local TW = TweenService:Create(cue2, TweenInfo.new(1.5),{Pitch = 0})
    local TW2 = TweenService:Create(cue2, TweenInfo.new(1.5),{Volume = 0})
    local TW3 = TweenService:Create(cue2, TweenInfo.new(1.5),{Volume = 1})
    cue2:Play()
    TW3:Play()
    wait(7)
	eyes.RushNew.Anchored = false
	eyes.RushNew.CanCollide = false
    TW:Play()
    TW2:Play()
    wait(2)
    eyes:Destroy()
    death:Destroy()
    cue:Destroy()
end
function entityBehaviors.Honcho()
local CurrentRooms = workspace:FindFirstChild("CurrentRooms")
if not CurrentRooms then
	return
end

if workspace:FindFirstChild("SeekMovingNewClone") then
	return
end

local DEFAULTS = {
	Speed        = 70,
	Delay        = 3,
	Size         = 1.2,
	KillRange    = 40,
	Rebounds     = 0,
	Jumpscare    = true,
	Papers       = 400,
	Sync         = false,
	Debug        = false,
}

local SETTINGS = {}
for key, default in pairs(DEFAULTS) do
	local value = _G[key]
	_G[key] = nil
	if value ~= nil and type(value) ~= type(default) then
		value = nil
	end
	SETTINGS[key] = if value == nil then default else value
end

local MODEL_ID = 83984800533456

local ANIMATION_IDS = {
	Idle   = 101907348895136,
	Walk   = 100466662502744,
	Attack = 91194170893496,
}

local SOUND_IDS = {
	Scream     = 82613796053949,
}

local RITUAL_URL       = "https://raw.githubusercontent.com/bonellocristian78-lab/Gradish-Mode/main/CrucifixRitual"

local RUSH_SPEED       = 65
local MORPH_WALK_SPEED = 45
local TURN_SPEED       = 10
local CRUCIFIX_RANGE   = 40
local ENCOUNTER_RANGE  = 80
local SHAKE_RANGE      = 60
local REBOUND_DELAY    = 2
local JUMPSCARE_TIME   = 1.3
local JUMPSCARE_GAP    = 3.2
local LUNGE_TIME       = 0.18
local MAX_PAPERS       = 1500
local FAIL_GRACE       = 1.5

local DEATH = { Cause = "Honcho" }

SETTINGS.Speed     = math.max(SETTINGS.Speed, 1)
SETTINGS.Size      = math.max(SETTINGS.Size, 0.2)
SETTINGS.Delay     = math.max(SETTINGS.Delay, 0)
SETTINGS.KillRange = math.max(SETTINGS.KillRange, 0)
SETTINGS.Rebounds  = math.max(math.floor(SETTINGS.Rebounds), 0)
SETTINGS.Papers    = math.clamp(math.floor(SETTINGS.Papers), 0, MAX_PAPERS)

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService      = game:GetService("TweenService")
local ContentProvider   = game:GetService("ContentProvider")

local LocalPlayer = Players.LocalPlayer

local function log(format, ...)
	if SETTINGS.Debug then
		print("[Honcho] " .. string.format(format, ...))
	end
end

local function problem(...)
end

local function spawnSafe(label, fn, ...)
	task.spawn(function(...)
		local ok, err = xpcall(fn, debug.traceback, ...)
		if not ok then
			problem("errore in %s: %s", label, tostring(err))
		end
	end, ...)
end

log("impostazioni: Speed %s, Delay %s, Size %s, KillRange %s, Rebounds %s, Jumpscare %s, Papers %s, Sync %s",
	tostring(SETTINGS.Speed), tostring(SETTINGS.Delay), tostring(SETTINGS.Size), tostring(SETTINGS.KillRange),
	tostring(SETTINGS.Rebounds), tostring(SETTINGS.Jumpscare), tostring(SETTINGS.Papers), tostring(SETTINGS.Sync))

if _G.HonchoCleanup then
	pcall(_G.HonchoCleanup)
end

local state = {
	model       = nil,
	position    = Vector3.zero,
	rotation    = CFrame.identity,
	speed       = RUSH_SPEED * SETTINGS.Speed / 100,
	pivotHeight = 0,
	headHeight  = 0,
	boxSize     = Vector3.one,
	running     = false,
	paused      = false,
	watching    = false,
	finished    = false,
}
local body: { [string]: any } = {}
local connections = {}
local cleanupTasks = {}

local function playerAlive()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function flatUnit(vector)
	local flat = Vector3.new(vector.X, 0, vector.Z)
	if flat.Magnitude < 0.05 then
		return nil
	end
	return flat.Unit
end

local function randomUnit()
	local vector = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	if vector.Magnitude < 0.01 then
		return Vector3.yAxis
	end
	return vector.Unit
end

local function newPart(name, size, cframe, colour, material, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = colour
	part.Material = material
	part.Transparency = transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function tween(instance, duration, goals, style, direction)
	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local playing = TweenService:Create(instance, info, goals)
	playing:Play()
	return playing
end

local function flashScreen(colour, startTransparency, duration)
	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then return end

	local gui = Instance.new("ScreenGui")
	gui.Name = "HonchoFlash"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = colour
	frame.BackgroundTransparency = startTransparency
	frame.Parent = gui

	gui.Parent = playerGui
	tween(frame, duration, { BackgroundTransparency = 1 })
	task.delay(duration + 0.1, function()
		gui:Destroy()
	end)
end

local function shake(magnitude, roughness, fadeIn, fadeOut)
	pcall(function()
		local mainGame = require(LocalPlayer.PlayerGui.MainUI.Initiator.Main_Game)
		mainGame.camShaker:ShakeOnce(magnitude, roughness, fadeIn, fadeOut)
	end)
end

local function latestRoomValue()
	local gameData = ReplicatedStorage:FindFirstChild("GameData")
	return gameData and gameData:FindFirstChild("LatestRoom")
end

local function killPlayer(humanoid)
	pcall(function()
		ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = DEATH.Cause
	end)
	humanoid.Health = 0
	log("ti ha ucciso")
end

local function prepareModel()
	local ok, model = pcall(function()
		return game:GetObjects("rbxassetid://" .. MODEL_ID)[1]
	end)
	if not ok or typeof(model) ~= "Instance" or not model:IsA("Model") then
		return nil
	end

	local humanoid = model:FindFirstChildWhichIsA("Humanoid", true)
	if humanoid then
		humanoid:Destroy()
	end

	local root = model:FindFirstChild("HumanoidRootPart", true)
		or model:FindFirstChild("RootPart", true)
		or model.PrimaryPart
		or model:FindFirstChildWhichIsA("BasePart", true)
	if not (root and root:IsA("BasePart")) then
		return nil
	end
	model.PrimaryPart = root
	model.Name = "Honcho"

	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = part == root
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
		end
	end

	model:ScaleTo(SETTINGS.Size)

	local pivot = model:GetPivot().Position
	local boxCFrame, boxSize = model:GetBoundingBox()
	state.pivotHeight = pivot.Y - (boxCFrame.Position.Y - boxSize.Y / 2)
	state.boxSize = boxSize

	local head = model:FindFirstChild("Head", true)
	if head and head:IsA("BasePart") then
		state.headHeight = head.Position.Y - pivot.Y
	else
		state.headHeight = (boxCFrame.Position.Y + boxSize.Y / 2 - pivot.Y) * 0.9
	end

	return model
end

local RitualModule = nil
local ritualLoading = false

local function ritualModule()
	while ritualLoading do
		task.wait(0.1)
	end
	if RitualModule then return RitualModule end

	ritualLoading = true
	local ok, result = pcall(function()
		return loadstring(game:HttpGet(RITUAL_URL))()
	end)
	ritualLoading = false

	if ok and type(result) == "table" then
		RitualModule = result
		if SETTINGS.Debug then
			result.Debug = true
		end
	else
		problem("CrucifixRitual non si è caricato, niente rituale: %s", tostring(result))
	end
	return RitualModule
end

local function preloadRitual()
	local ritual = ritualModule()
	if ritual then
		ritual.Preload()
	end
	pcall(function()
		ContentProvider:PreloadAsync({ "rbxassetid://" .. SOUND_IDS.Scream })
	end)
	log("rituale precaricato")
end

local function loadTrack(animator, name, looped, priority)
	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://" .. ANIMATION_IDS[name]
	local track = animator:LoadAnimation(animation)
	track.Looped = looped
	track.Priority = priority
	return track
end

local function setupBody()
	local model = state.model
	local controller = model:FindFirstChildWhichIsA("AnimationController")
		or model:FindFirstChildWhichIsA("AnimationController", true)
	if not controller then
		controller = Instance.new("AnimationController")
		controller.Parent = model
	end

	local animator = controller:FindFirstChildWhichIsA("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = controller
	end

	body.idle   = loadTrack(animator, "Idle", true, Enum.AnimationPriority.Idle)
	body.walk   = loadTrack(animator, "Walk", true, Enum.AnimationPriority.Movement)
	body.attack = loadTrack(animator, "Attack", false, Enum.AnimationPriority.Action)

	body.walkRate = math.clamp(state.speed / (MORPH_WALK_SPEED * SETTINGS.Size), 0.5, 3)
	body.stepRate = math.pi * state.speed / (7 * SETTINGS.Size)

	local footsteps = model:FindFirstChild("Footsteps", true)
	if footsteps and footsteps:IsA("Sound") then
		footsteps.Looped = true
		body.footsteps = footsteps
	end

	local scream = Instance.new("Sound")
	scream.Name = "HonchoScream"
	scream.SoundId = "rbxassetid://" .. SOUND_IDS.Scream
	scream.Volume = 2
	scream.RollOffMinDistance = 20
	scream.Parent = model.PrimaryPart
	body.scream = scream

	task.delay(4, function()
		if state.finished then return end
		for name, track in pairs({ Idle = body.idle, Walk = body.walk, Attack = body.attack }) do
			if track.Length == 0 then
				problem("l'animazione %s non si è caricata", name)
			end
		end
		if not scream.IsLoaded then
			problem("il suono di Honcho non si è caricato")
		end
		body.walkBroken = body.walk.Length == 0
	end)
end

local function setMoving(moving)
	if not body.walk or body.moving == moving then return end

	if moving and state.paused then return end
	body.moving = moving

	if moving then
		body.idle:Stop(0.25)
		body.walk:Play(0.25, 1, body.walkRate)
		if body.footsteps then body.footsteps:Play() end
	else
		body.walk:Stop(0.25)
		body.idle:Play(0.25)
		if body.footsteps then body.footsteps:Stop() end
	end
end

local function render(offset)
	local cframe = CFrame.new(state.position) * state.rotation
	if offset then
		cframe *= offset
	end
	state.model:PivotTo(cframe)
end

local function walkBob()
	if not body.walkBroken or not body.moving then
		return nil
	end
	local phase = os.clock() * body.stepRate
	return CFrame.new(0, math.abs(math.sin(phase)) * 0.35 * SETTINGS.Size, 0)
		* CFrame.Angles(0, 0, math.sin(phase) * math.rad(4))
end

local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.RespectCanCollide = true

local function characters()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

local function floorAt(point, fallbackY)
	floorParams.FilterDescendantsInstances = characters()
	local hit = workspace:Raycast(point + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), floorParams)
	return if hit then hit.Position.Y else fallbackY
end

local function sortedNodePositions(folder)
	local nodes = {}
	for _, node in ipairs(folder:GetChildren()) do
		if node:IsA("BasePart") and tonumber(node.Name) then
			table.insert(nodes, node)
		end
	end
	table.sort(nodes, function(a, b)
		return (tonumber(a.Name) :: number) < (tonumber(b.Name) :: number)
	end)

	local positions = {}
	for index, node in ipairs(nodes) do
		positions[index] = node.Position
	end
	return positions
end

local nodeCache = _G.HonchoNodeCache or setmetatable({}, { __mode = "k" })
_G.HonchoNodeCache = nodeCache
if not _G.HonchoNodeWatcher then
	_G.HonchoNodeWatcher = CurrentRooms.DescendantRemoving:Connect(function(instance)
		local room = instance.Parent
		if instance.Name == "PathfindNodes" and room and room.Parent == CurrentRooms then
			nodeCache[room] = sortedNodePositions(instance)
		end
	end)
end

local function buildPath()
	local rooms = {}
	for _, room in ipairs(CurrentRooms:GetChildren()) do
		if tonumber(room.Name) then
			table.insert(rooms, room)
		end
	end
	table.sort(rooms, function(a, b)
		return (tonumber(a.Name) :: number) < (tonumber(b.Name) :: number)
	end)

	local path = {}
	local function add(room, position, fallbackY)
		local floorY = floorAt(position, fallbackY)
		table.insert(path, { room = room, position = Vector3.new(position.X, floorY, position.Z) })
	end

	for _, room in ipairs(rooms) do

		local entrance = room:FindFirstChild("RoomEntrance")
		if entrance and entrance:IsA("BasePart") then
			add(room, entrance.Position, entrance.Position.Y - 3)
		end

		local folder = room:FindFirstChild("PathfindNodes")
		local nodes = (folder and sortedNodePositions(folder)) or nodeCache[room] or {}
		for _, position in ipairs(nodes) do
			add(room, position, position.Y)
		end

		local exit = room:FindFirstChild("RoomExit")
		if exit and exit:IsA("BasePart") then
			add(room, exit.Position, exit.Position.Y - 3)
		end
	end
	return path
end

local function reversed(list)
	local copy = {}
	for index = #list, 1, -1 do
		table.insert(copy, list[index])
	end
	return copy
end

local PAPER_COLOURS = {
	Color3.fromRGB(246, 243, 235),
	Color3.fromRGB(236, 229, 212),
	Color3.fromRGB(226, 226, 226),
	Color3.fromRGB(242, 232, 204),
}
local PAPER_GRAVITY = 14
local PAPER_DRAG    = 2.2

local papers = { list = {}, folder = nil, connection = nil }

local movingParts, movingCFrames = {}, {}

local function updatePapers(deltaTime)
	table.clear(movingParts)
	table.clear(movingCFrames)
	local list = papers.list

	for index = #list, 1, -1 do
		local paper = list[index]
		paper.age += deltaTime

		if paper.age >= paper.life then
			paper.part:Destroy()
			list[index] = list[#list]
			list[#list] = nil
		else
			if not paper.landed then
				paper.velocity += Vector3.new(0, -PAPER_GRAVITY * deltaTime, 0)
				paper.velocity *= math.max(0, 1 - PAPER_DRAG * deltaTime)
				local sway = paper.swayDirection * (math.sin(paper.age * paper.swaySpeed + paper.swayPhase) * 2.5)
				paper.position += (paper.velocity + sway) * deltaTime
				paper.angle += paper.spin * deltaTime

				if paper.position.Y <= paper.floorY then

					paper.landed = true
					paper.position = Vector3.new(paper.position.X, paper.floorY, paper.position.Z)
					paper.part.CFrame = CFrame.new(paper.position) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
				else
					table.insert(movingParts, paper.part)
					table.insert(movingCFrames, CFrame.new(paper.position) * CFrame.fromAxisAngle(paper.axis, paper.angle))
				end
			end

			local remaining = paper.life - paper.age
			if remaining < 1 then
				paper.part.Transparency = 1 - remaining
			end
		end
	end

	if #movingParts > 0 then
		workspace:BulkMoveTo(movingParts, movingCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	if #list == 0 and papers.connection then
		papers.connection:Disconnect()
		papers.connection = nil
		papers.folder:Destroy()
		papers.folder = nil
	end
end

local function spawnPaper(position, floorY, velocity, life)
	if not papers.folder then
		papers.folder = Instance.new("Folder")
		papers.folder.Name = "HonchoPapers"
		papers.folder.Parent = workspace
	end

	local length = 0.7 + math.random() * 0.5
	local colour = PAPER_COLOURS[math.random(#PAPER_COLOURS)]
	local part = newPart("Paper", Vector3.new(length * 0.78, 0.02, length), CFrame.new(position), colour, Enum.Material.SmoothPlastic, 0)
	part.Parent = papers.folder

	table.insert(papers.list, {
		part          = part,
		position      = position,
		velocity      = velocity,
		axis          = randomUnit(),
		angle         = math.random() * math.pi * 2,
		spin          = (math.random() * 2 - 1) * 7,
		swayDirection = flatUnit(randomUnit()) or Vector3.xAxis,
		swaySpeed     = 3 + math.random() * 3,
		swayPhase     = math.random() * math.pi * 2,
		age           = 0,
		life          = life or (5 + math.random() * 3),
		floorY        = floorY + 0.03,
		landed        = false,
	})

	if not papers.connection then
		papers.connection = RunService.Heartbeat:Connect(updatePapers)
	end
end

local function burstFromBody(count, floorY)
	local model = state.model
	if count <= 0 or not model or not model.Parent then return end

	local boxCFrame, boxSize = model:GetBoundingBox()
	local bottom = math.max(boxCFrame.Position.Y - boxSize.Y / 2, floorY + 0.3)
	local top = math.max(boxCFrame.Position.Y + boxSize.Y / 2, bottom + 0.5)
	for _ = 1, count do
		local offset = Vector3.new((math.random() - 0.5) * boxSize.X, 0, (math.random() - 0.5) * boxSize.Z) * 0.8
		local point = boxCFrame:PointToWorldSpace(offset)
		point = Vector3.new(point.X, bottom + math.random() * (top - bottom), point.Z)
		local direction = (randomUnit() + Vector3.new(0, 0.9, 0)).Unit
		spawnPaper(point, floorY, direction * (8 + math.random() * 16))
	end
end

local function geyser(count, center, radius, floorY)
	for _ = 1, count do
		local angle = math.random() * math.pi * 2
		local distance = math.random() * radius * 0.5
		local origin = center + Vector3.new(math.cos(angle) * distance, 0.5, math.sin(angle) * distance)
		local direction = (Vector3.new(math.cos(angle) * 0.5, 1, math.sin(angle) * 0.5) + randomUnit() * 0.35).Unit
		spawnPaper(origin, floorY, direction * (16 + math.random() * 22))
	end
end

local dismiss

local function finish(reason)
	if state.finished then return end
	state.finished = true
	state.running = false
	state.watching = false
	log("fine: %s", reason)

	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)

	for _, cleanup in ipairs(cleanupTasks) do
		pcall(cleanup)
	end
	table.clear(cleanupTasks)

	if state.model then
		state.model:Destroy()
	end
	if _G.HonchoCleanup == dismiss then
		_G.HonchoCleanup = nil
	end
end

dismiss = function()
	finish("tolto da una nuova esecuzione")
end

local function jumpscare(humanoid)
	log("ti ha preso")

	if not SETTINGS.Jumpscare then
		killPlayer(humanoid)
		finish("ti ha preso")
		return
	end

	local model = state.model

	local headOffset = Vector3.new(0, state.headHeight, 0)
	local head = model:FindFirstChild("Head", true)
	if head and head:IsA("BasePart") then
		headOffset = model:GetPivot():PointToObjectSpace(head.Position)
	end

	pcall(function()
		body.walk:Stop(0.05)
		if body.footsteps then body.footsteps:Stop() end

		if not body.idle.IsPlaying then body.idle:Play(0.05) end
		body.attack:Play(0.05)
		body.scream:Play()
	end)
	shake(10, 12, 0.05, 1.5)

	local startedAt = os.clock()
	local far = JUMPSCARE_GAP * 2.5
	local flashed = false
	local stepName = "HonchoJumpscare" .. tostring(startedAt)

	RunService:BindToRenderStep(stepName, Enum.RenderPriority.Camera.Value + 1, function()
		local view = workspace.CurrentCamera.CFrame
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local forward = flatUnit(view.LookVector)
			or (root and flatUnit(root.CFrame.LookVector))
			or Vector3.new(0, 0, -1)

		local progress = math.clamp((os.clock() - startedAt) / LUNGE_TIME, 0, 1)
		local gap = far + (JUMPSCARE_GAP - far) * (1 - (1 - progress) ^ 3)
		local rotation = CFrame.lookAt(Vector3.zero, -forward)
		local facePosition = view.Position + forward * gap
		model:PivotTo(CFrame.new(facePosition - rotation:VectorToWorldSpace(headOffset)) * rotation)

		if progress >= 1 and not flashed then
			flashed = true
			flashScreen(Color3.fromRGB(150, 0, 0), 0.35, 0.5)
		end
	end)
	table.insert(cleanupTasks, function()
		RunService:UnbindFromRenderStep(stepName)
	end)

	task.wait(JUMPSCARE_TIME)
	if humanoid.Parent and humanoid.Health > 0 then
		killPlayer(humanoid)
	end

	task.wait(1)
	finish("jumpscare")
end

local LIMB_SEGMENTS = { "Shoulder", "UpperArm", "UpperWrist", "LowerWrist", "Hand", "UpperLeg", "MiddleLeg", "LowerLeg", "Ankle", "Foot" }
local TIE_SEGMENTS  = { "TieTop", "TieUpper", "TieMiddle", "TieLower", "TieBottom" }

local POSE_SPECS = {

	Whiplash = {
		Pelvis      = { -8, 0, 0, 0, 0, 0.5 },
		LowerTorso  = { 10, 0, 0 },
		MiddleTorso = { 14, 0, -4 },
		UpperTorso  = { 18, -6, -6 },
		Neck        = { 16, 0, 0 },
		Head        = { 38, 10, -12 },
		R = {
			Shoulder   = { 0, -30, 10 },
			UpperArm   = { 0, -10, 5 },
			UpperWrist = { 0, 45, 0 },
			LowerWrist = { 0, 10, 0 },
			Hand       = { 0, 0, 20 },
			UpperLeg   = { -25, 0, 6 },
			MiddleLeg  = { -20, 0, 0 },
			LowerLeg   = { -10, 0, 0 },
			Ankle      = { -20, 0, 0 },
		},
		L = {
			Shoulder   = { 0, -50, -55 },
			UpperArm   = { 0, -10, -10 },
			UpperWrist = { 0, 15, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 0, 0, -10 },
			UpperLeg   = { 10, 0, 8 },
			MiddleLeg  = { -8, 0, 0 },
			LowerLeg   = { -8, 0, 0 },
			Ankle      = { 10, 0, 0 },
		},
	},

	Cower = {
		Pelvis      = { 0, -10, 0, 0, -0.9, 0.35 },
		LowerTorso  = { -6, -6, 0 },
		MiddleTorso = { -10, -8, 4 },
		UpperTorso  = { -14, -14, 6 },
		Neck        = { -10, -10, 4 },
		Head        = { -24, -30, 12 },
		R = {
			Shoulder   = { 0, 50, 60 },
			UpperArm   = { 0, 45, 30 },
			UpperWrist = { 0, 30, 0 },
			LowerWrist = { 0, 15, 0 },
			Hand       = { 0, 10, -25 },
			UpperLeg   = { 45, 0, 10 },
			MiddleLeg  = { -35, 0, 0 },
			LowerLeg   = { -40, 0, 0 },
			Ankle      = { 30, 0, 0 },
		},
		L = {
			Shoulder   = { 0, -35, -45 },
			UpperArm   = { 0, -10, -15 },
			UpperWrist = { 0, 35, 0 },
			LowerWrist = { 0, 10, 0 },
			Hand       = { 0, 0, 20 },
			UpperLeg   = { 20, 0, 12 },
			MiddleLeg  = { -25, 0, 0 },
			LowerLeg   = { -30, 0, 0 },
			Ankle      = { 35, 0, 0 },
		},
	},

	Cower2 = {
		Pelvis      = { 0, -16, 0, 0, -0.8, 0.45 },
		LowerTorso  = { -4, -10, 2 },
		MiddleTorso = { -8, -14, 8 },
		UpperTorso  = { -8, -24, 12 },
		Neck        = { -6, -14, 8 },
		Head        = { -10, -42, 20 },
		R = {
			Shoulder   = { 0, 48, 64 },
			UpperArm   = { 0, 45, 30 },
			UpperWrist = { 0, 38, 0 },
			LowerWrist = { 0, 20, 0 },
			Hand       = { 0, 15, -30 },
			UpperLeg   = { 40, 0, 12 },
			MiddleLeg  = { -30, 0, 0 },
			LowerLeg   = { -36, 0, 0 },
			Ankle      = { 26, 0, 0 },
		},
		L = {
			Shoulder   = { 0, -55, -35 },
			UpperArm   = { 0, -15, -10 },
			UpperWrist = { 0, 25, 0 },
			LowerWrist = { 0, 10, 0 },
			Hand       = { 0, 0, 30 },
			UpperLeg   = { 24, 0, 14 },
			MiddleLeg  = { -28, 0, 0 },
			LowerLeg   = { -32, 0, 0 },
			Ankle      = { 36, 0, 0 },
		},
	},

	Limp = {
		LowerTorso  = { -6, 0, 0 },
		MiddleTorso = { -8, 0, 2 },
		UpperTorso  = { -10, 4, 4 },
		Neck        = { -15, 0, 0 },
		Head        = { -40, 6, 12 },
		R = {
			Shoulder   = { 10, 0, -82 },
			UpperArm   = { 0, 0, -4 },
			UpperWrist = { 0, 15, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 0, 0, -10 },
			UpperLeg   = { 8, 0, 3 },
			MiddleLeg  = { -10, 0, 0 },
			LowerLeg   = { -15, 0, 0 },
			Ankle      = { -45, 0, 0 },
		},
		L = {
			Shoulder   = { 16, 0, -80 },
			UpperArm   = { 0, 0, -4 },
			UpperWrist = { 0, 20, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 0, 0, -10 },
			UpperLeg   = { 3, 0, 2 },
			MiddleLeg  = { -6, 0, 0 },
			LowerLeg   = { -10, 0, 0 },
			Ankle      = { -50, 0, 0 },
		},
	},

	Jerk = {
		Pelvis      = { 0, 6, -4 },
		LowerTorso  = { 4, 4, -4 },
		MiddleTorso = { 8, 6, -6 },
		UpperTorso  = { 12, 10, -8 },
		Neck        = { 12, -8, 6 },
		Head        = { 35, -14, 12 },
		R = {
			Shoulder   = { 0, 30, 40 },
			UpperArm   = { 0, 10, 10 },
			UpperWrist = { 0, 40, 0 },
			LowerWrist = { 0, 15, 0 },
			Hand       = { 0, 0, 20 },
			UpperLeg   = { 50, 0, 10 },
			MiddleLeg  = { -45, 0, 0 },
			LowerLeg   = { -50, 0, 0 },
			Ankle      = { -30, 0, 0 },
		},
		L = {
			Shoulder   = { 0, -20, -30 },
			UpperArm   = { 0, -5, -10 },
			UpperWrist = { 0, 30, 0 },
			LowerWrist = { 0, 10, 0 },
			Hand       = { 0, 0, 25 },
			UpperLeg   = { -10, 0, 6 },
			MiddleLeg  = { -12, 0, 0 },
			LowerLeg   = { -14, 0, 0 },
			Ankle      = { -45, 0, 0 },
		},
	},

	Seized = {
		LowerTorso  = { -10, 0, 0 },
		MiddleTorso = { 14, 0, 0 },
		UpperTorso  = { 20, 0, 0 },
		Neck        = { 18, 0, 0 },
		Head        = { 45, 0, 0 },
		R = {
			Shoulder   = { -50, 0, -78 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 10, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 45, 0, -15 },
			UpperLeg   = { -12, 0, 6 },
			MiddleLeg  = { -18, 0, 0 },
			LowerLeg   = { -20, 0, 0 },
			Ankle      = { -50, 0, 0 },
		},
	},

	Scream = {
		LowerTorso  = { -10, 4, -4 },
		MiddleTorso = { 16, 6, -6 },
		UpperTorso  = { 22, 8, -10 },
		Neck        = { 20, 8, -10 },
		Head        = { 50, 15, -20 },
		R = {
			Shoulder   = { -55, 0, -70 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 15, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 50, 0, -20 },
			UpperLeg   = { 35, 0, 8 },
			MiddleLeg  = { -40, 0, 0 },
			LowerLeg   = { -45, 0, 0 },
			Ankle      = { -30, 0, 0 },
		},
		L = {
			Shoulder   = { -45, 0, -82 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 10, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 40, 0, -10 },
			UpperLeg   = { -14, 0, 5 },
			MiddleLeg  = { -16, 0, 0 },
			LowerLeg   = { -18, 0, 0 },
			Ankle      = { -50, 0, 0 },
		},
	},

	StruggleA = {
		Pelvis      = { 0, 14, -10 },
		LowerTorso  = { -6, 10, -10 },
		MiddleTorso = { 8, 16, -16 },
		UpperTorso  = { 14, 20, -22 },
		Neck        = { 10, -20, 18 },
		Head        = { 18, -42, 34 },
		R = {
			Shoulder   = { -20, 0, -45 },
			UpperArm   = { -10, 0, -5 },
			UpperWrist = { 0, 55, 0 },
			LowerWrist = { 0, 20, 0 },
			Hand       = { 60, 0, -30 },
			UpperLeg   = { 70, 0, 12 },
			MiddleLeg  = { -55, 0, 0 },
			LowerLeg   = { -60, 0, 0 },
			Ankle      = { -20, 0, 0 },
		},
		L = {
			Shoulder   = { -50, 0, -84 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 8, 0 },
			LowerWrist = { 0, 4, 0 },
			Hand       = { 30, 0, 0 },
			UpperLeg   = { -15, 0, 5 },
			MiddleLeg  = { -6, 0, 0 },
			LowerLeg   = { -10, 0, 0 },
			Ankle      = { -45, 0, 0 },
		},
	},

	StruggleC = {
		Pelvis      = { -6, -6, 6 },
		LowerTorso  = { -8, -4, 6 },
		MiddleTorso = { -12, -6, 10 },
		UpperTorso  = { -18, -10, 14 },
		Neck        = { -12, 14, 10 },
		Head        = { -30, 25, 20 },
		R = {
			Shoulder   = { -10, 0, -55 },
			UpperArm   = { -8, 0, -5 },
			UpperWrist = { 0, 40, 0 },
			LowerWrist = { 0, 15, 0 },
			Hand       = { 40, 0, -20 },
			UpperLeg   = { 55, 0, 10 },
			MiddleLeg  = { -50, 0, 0 },
			LowerLeg   = { -55, 0, 0 },
			Ankle      = { -25, 0, 0 },
		},
		L = {
			Shoulder   = { -15, 0, -60 },
			UpperArm   = { -8, 0, -5 },
			UpperWrist = { 0, 35, 0 },
			LowerWrist = { 0, 15, 0 },
			Hand       = { 40, 0, -20 },
			UpperLeg   = { 40, 0, 8 },
			MiddleLeg  = { -45, 0, 0 },
			LowerLeg   = { -50, 0, 0 },
			Ankle      = { -30, 0, 0 },
		},
	},

	Spasm = {
		Pelvis      = { 6, -6, 4 },
		LowerTorso  = { -8, -4, 4 },
		MiddleTorso = { 18, -6, 6 },
		UpperTorso  = { 26, -8, 8 },
		Neck        = { 22, 10, -8 },
		Head        = { 55, -10, 10 },
		R = {
			Shoulder   = { -58, 0, -76 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 10, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 50, 0, -20 },
			UpperLeg   = { -30, 0, 6 },
			MiddleLeg  = { -30, 0, 0 },
			LowerLeg   = { -20, 0, 0 },
			Ankle      = { -40, 0, 0 },
		},
		L = {
			Shoulder   = { -52, 0, -80 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 10, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 50, 0, -20 },
			UpperLeg   = { -24, 0, 6 },
			MiddleLeg  = { -34, 0, 0 },
			LowerLeg   = { -24, 0, 0 },
			Ankle      = { -45, 0, 0 },
		},
	},

	Strain = {
		Pelvis      = { 4, 8, 0 },
		LowerTorso  = { 4, 4, -2 },
		MiddleTorso = { 8, 6, -4 },
		UpperTorso  = { 12, 8, -6, 0, 0.15, 0 },
		Neck        = { 12, -6, 6 },
		Head        = { 40, -12, 15 },
		R = {
			Shoulder   = { -12, 0, -40 },
			UpperArm   = { -8, 0, -5 },
			UpperWrist = { 0, 60, 0 },
			LowerWrist = { 0, 20, 0 },
			Hand       = { 50, 0, -30 },
			UpperLeg   = { -10, 0, 4 },
			MiddleLeg  = { -35, 0, 0 },
			LowerLeg   = { -30, 0, 0 },
			Ankle      = { -45, 0, 0 },
		},
		L = {
			Shoulder   = { -18, 0, -44 },
			UpperArm   = { -8, 0, -5 },
			UpperWrist = { 0, 55, 0 },
			LowerWrist = { 0, 20, 0 },
			Hand       = { 50, 0, -30 },
			UpperLeg   = { -6, 0, 4 },
			MiddleLeg  = { -30, 0, 0 },
			LowerLeg   = { -34, 0, 0 },
			Ankle      = { -50, 0, 0 },
		},
	},

	Yank = {
		Pelvis      = { -10, 0, 0, 0, 0.3, 0 },
		LowerTorso  = { -14, 0, 0 },
		MiddleTorso = { -18, 0, 0 },
		UpperTorso  = { -22, 0, 0 },
		Neck        = { -15, 0, 0 },
		Head        = { -40, 0, 0 },
		R = {
			Shoulder   = { -20, 0, -88 },
			UpperArm   = { -6, 0, -4 },
			UpperWrist = { 0, 6, 0 },
			LowerWrist = { 0, 4, 0 },
			Hand       = { 30, 0, 0 },
			UpperLeg   = { 45, 0, 4 },
			MiddleLeg  = { -40, 0, 0 },
			LowerLeg   = { -45, 0, 0 },
			Ankle      = { -30, 0, 0 },
		},
	},

	Fight = {
		Pelvis      = { 0, -8, 6 },
		LowerTorso  = { 2, -8, 6 },
		MiddleTorso = { 10, -10, 8 },
		UpperTorso  = { 16, -14, 12 },
		Neck        = { 14, 12, -10 },
		Head        = { 35, 20, -18 },
		R = {
			Shoulder   = { -15, 0, -48 },
			UpperArm   = { -8, 0, -5 },
			UpperWrist = { 0, 50, 0 },
			LowerWrist = { 0, 20, 0 },
			Hand       = { 55, 0, -25 },
			UpperLeg   = { 30, 0, 6 },
			MiddleLeg  = { -32, 0, 0 },
			LowerLeg   = { -36, 0, 0 },
			Ankle      = { -30, 0, 0 },
		},
		L = {
			Shoulder   = { -40, 0, -80 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 12, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 40, 0, -10 },
			UpperLeg   = { -8, 0, 4 },
			MiddleLeg  = { -8, 0, 0 },
			LowerLeg   = { -10, 0, 0 },
			Ankle      = { -50, 0, 0 },
		},
	},

	Wrench = {
		Pelvis      = { 0, -10, 6 },
		LowerTorso  = { 2, -10, 8 },
		MiddleTorso = { 6, -14, 10 },
		UpperTorso  = { 10, -20, 15 },
		Neck        = { 10, -14, 6 },
		Head        = { 30, -30, 10 },
		R = {
			Shoulder   = { 0, 25, 60 },
			UpperArm   = { 0, 10, 10 },
			UpperWrist = { 0, 30, 0 },
			LowerWrist = { 0, 10, 0 },
			Hand       = { 0, 0, 20 },
			UpperLeg   = { 20, 0, 4 },
			MiddleLeg  = { -20, 0, 0 },
			LowerLeg   = { -24, 0, 0 },
			Ankle      = { -40, 0, 0 },
		},
		L = {
			Shoulder   = { -45, 0, -82 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 10, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 40, 0, -10 },
			UpperLeg   = { -6, 0, 4 },
			MiddleLeg  = { -8, 0, 0 },
			LowerLeg   = { -10, 0, 0 },
			Ankle      = { -50, 0, 0 },
		},
	},

	Grab = {
		Pelvis      = { 0, -10, -4 },
		LowerTorso  = { -2, -8, -4 },
		MiddleTorso = { -3, -12, -6 },
		UpperTorso  = { -5, -20, -6 },
		Neck        = { 4, -8, -6 },
		Head        = { 20, -15, -10 },
		R = {
			Shoulder   = { 0, 58, 62 },
			UpperArm   = { 0, 8, 4 },
			UpperWrist = { 0, 45, -15 },
			LowerWrist = { 0, 10, 0 },
			Hand       = { 0, 0, -45 },
			UpperLeg   = { 10, 0, 2 },
			MiddleLeg  = { -10, 0, 0 },
			LowerLeg   = { -12, 0, 0 },
			Ankle      = { -45, 0, 0 },
		},
		L = {
			Shoulder   = { -45, 0, -80 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 10, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 40, 0, -10 },
			UpperLeg   = { -6, 0, 4 },
			MiddleLeg  = { -8, 0, 0 },
			LowerLeg   = { -10, 0, 0 },
			Ankle      = { -50, 0, 0 },
		},
	},

	Pull = {
		Pelvis      = { 0, -10, -4 },
		LowerTorso  = { -3, -8, -4 },
		MiddleTorso = { -4.5, -12, -6 },
		UpperTorso  = { -7.5, -20, -6 },
		Neck        = { 10, -10, -8 },
		Head        = { 32, -18, -12 },
		R = {
			Shoulder   = { 0, 50, 68 },
			UpperArm   = { 0, 8, 4 },
			UpperWrist = { 0, 60, -10 },
			LowerWrist = { 0, 10, 0 },
			Hand       = { 0, 0, -45 },
			UpperLeg   = { 20, 0, 4 },
			MiddleLeg  = { -18, 0, 0 },
			LowerLeg   = { -20, 0, 0 },
			Ankle      = { -40, 0, 0 },
		},
		L = {
			Shoulder   = { -40, 0, -76 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 20, 0 },
			LowerWrist = { 0, 8, 0 },
			Hand       = { 50, 0, -15 },
			UpperLeg   = { -4, 0, 4 },
			MiddleLeg  = { -6, 0, 0 },
			LowerLeg   = { -8, 0, 0 },
			Ankle      = { -50, 0, 0 },
		},
	},

	Taken = {
		Pelvis      = { 0, 0, 4 },
		LowerTorso  = { 4, 0, 4 },
		MiddleTorso = { 8, -4, 8 },
		UpperTorso  = { 12, -6, 12 },
		Neck        = { 16, 6, -6 },
		Head        = { 45, 10, -12 },
		R = {
			Shoulder   = { 0, 10, 80 },
			UpperArm   = { 0, 5, 5 },
			UpperWrist = { 0, 10, 0 },
			LowerWrist = { 0, 5, 0 },
			Hand       = { 0, 0, 10 },
			UpperLeg   = { -6, 0, 2 },
			MiddleLeg  = { -4, 0, 0 },
			LowerLeg   = { -6, 0, 0 },
			Ankle      = { -55, 0, 0 },
		},
		L = {
			Shoulder   = { -40, 0, -84 },
			UpperArm   = { -10, 0, -6 },
			UpperWrist = { 0, 8, 0 },
			LowerWrist = { 0, 4, 0 },
			Hand       = { 35, 0, -5 },
			UpperLeg   = { -6, 0, 2 },
			MiddleLeg  = { -4, 0, 0 },
			LowerLeg   = { -6, 0, 0 },
			Ankle      = { -55, 0, 0 },
		},
	},
}

POSE_SPECS.Resist = {
	Pelvis      = { 6, 0, 0, 0, 0.1, 0 },
	LowerTorso  = { 6, 0, 0 },
	MiddleTorso = { 4, 0, 0 },
	UpperTorso  = { 2, 0, 0, 0, 0.1, 0 },
	Neck        = { -8, 0, 0 },
	Head        = { -18, 0, 0 },
	R = {
		Shoulder   = { -30, 0, -58 },
		UpperArm   = { -8, 0, -5 },
		UpperWrist = { 0, 75, 0 },
		LowerWrist = { 0, 25, 0 },
		Hand       = { 60, 0, -35 },
		UpperLeg   = { 12, 0, 12 },
		MiddleLeg  = { -22, 0, 0 },
		LowerLeg   = { -18, 0, 0 },
		Ankle      = { -30, 0, 0 },
	},
}

POSE_SPECS.Tear = {
	Pelvis      = { 0, 12, -6 },
	LowerTorso  = { 4, 10, -6 },
	MiddleTorso = { 10, 14, -10 },
	UpperTorso  = { 16, 18, -14, 0, 0.1, 0 },
	Neck        = { 10, 12, -8 },
	Head        = { 30, 20, -14 },
	R = {
		Shoulder   = { 10, 20, 72 },
		UpperArm   = { 0, 10, 10 },
		UpperWrist = { 0, 20, 0 },
		LowerWrist = { 0, 10, 0 },
		Hand       = { 0, 0, 30 },
		UpperLeg   = { 30, 0, 10 },
		MiddleLeg  = { -30, 0, 0 },
		LowerLeg   = { -34, 0, 0 },
		Ankle      = { -30, 0, 0 },
	},
	L = {
		Shoulder   = { -40, 0, -70 },
		UpperArm   = { -10, 0, -6 },
		UpperWrist = { 0, 60, 0 },
		LowerWrist = { 0, 20, 0 },
		Hand       = { 55, 0, -30 },
		UpperLeg   = { -10, 0, 8 },
		MiddleLeg  = { -14, 0, 0 },
		LowerLeg   = { -16, 0, 0 },
		Ankle      = { -45, 0, 0 },
	},
}

POSE_SPECS.Roar = {
	Pelvis      = { -4, 0, 0, 0, 0.2, 0 },
	LowerTorso  = { 8, 0, 0 },
	MiddleTorso = { 16, 0, 0 },
	UpperTorso  = { 24, 0, 0, 0, 0.15, 0 },
	Neck        = { 18, 0, 0 },
	Head        = { 42, 0, 0 },
	R = {
		Shoulder   = { 5, -15, 45 },
		UpperArm   = { 0, -10, 10 },
		UpperWrist = { 0, 25, 0 },
		LowerWrist = { 0, 10, 0 },
		Hand       = { 0, 0, 35 },
		UpperLeg   = { -8, 0, 22 },
		MiddleLeg  = { -12, 0, 0 },
		LowerLeg   = { -10, 0, 0 },
		Ankle      = { -30, 0, 0 },
	},
}

POSE_SPECS.Drop = {
	Pelvis      = { -6, 0, 0 },
	LowerTorso  = { -6, 0, 0 },
	MiddleTorso = { -4, 0, 0 },
	UpperTorso  = { 0, 0, 0 },
	Neck        = { 4, 0, 0 },
	Head        = { 10, 0, 0 },
	R = {
		Shoulder   = { 0, -10, 20 },
		UpperArm   = { 0, -5, 5 },
		UpperWrist = { 0, 30, 0 },
		LowerWrist = { 0, 10, 0 },
		Hand       = { 0, 0, 20 },
		UpperLeg   = { 55, 0, 10 },
		MiddleLeg  = { -55, 0, 0 },
		LowerLeg   = { -40, 0, 0 },
		Ankle      = { -10, 0, 0 },
	},
}

POSE_SPECS.Land = {
	Pelvis      = { -10, 0, 0, 0, -0.9, 0.2 },
	LowerTorso  = { -14, 0, 0 },
	MiddleTorso = { -14, 0, 0 },
	UpperTorso  = { -12, 0, 0 },
	Neck        = { 14, 0, 0 },
	Head        = { 26, 0, 0 },
	R = {
		Shoulder   = { -25, 0, -50 },
		UpperArm   = { -10, 0, -6 },
		UpperWrist = { 0, 35, 0 },
		LowerWrist = { 0, 10, 0 },
		Hand       = { 40, 0, -20 },
		UpperLeg   = { 60, 0, 14 },
		MiddleLeg  = { -65, 0, 0 },
		LowerLeg   = { -35, 0, 0 },
		Ankle      = { 20, 0, 0 },
	},
	L = {
		Shoulder   = { 10, 0, -70 },
		UpperArm   = { -6, 0, -4 },
		UpperWrist = { 0, 20, 0 },
		LowerWrist = { 0, 8, 0 },
		Hand       = { 20, 0, -10 },
		UpperLeg   = { 45, 0, 14 },
		MiddleLeg  = { -55, 0, 0 },
		LowerLeg   = { -30, 0, 0 },
		Ankle      = { 15, 0, 0 },
	},
}

POSE_SPECS.Loom = {
	Pelvis      = { 0, 0, 0 },
	LowerTorso  = { -2, 0, 0 },
	MiddleTorso = { -4, 0, 0 },
	UpperTorso  = { -6, 0, 0, 0, 0.1, 0 },
	Neck        = { -4, 0, 0 },
	Head        = { -8, 0, 0 },
	R = {
		Shoulder   = { 0, 0, -68 },
		UpperArm   = { 0, 0, -4 },
		UpperWrist = { 0, 20, 0 },
		LowerWrist = { 0, 8, 0 },
		Hand       = { 10, 0, -10 },
		UpperLeg   = { 2, 0, 8 },
		MiddleLeg  = { -4, 0, 0 },
		LowerLeg   = { -4, 0, 0 },
		Ankle      = { -2, 0, 0 },
	},
}

local function mirrorSpec(spec)
	local mirrored = { R = spec.L or spec.R, L = spec.R }
	for key, value in pairs(spec) do
		if key ~= "R" and key ~= "L" then
			mirrored[key] = { value[1], -value[2], -value[3], -(value[4] or 0), value[5], value[6] }
		end
	end
	return mirrored
end
POSE_SPECS.StruggleB = mirrorSpec(POSE_SPECS.StruggleA)
POSE_SPECS.FightB = mirrorSpec(POSE_SPECS.Fight)
POSE_SPECS.TearB = mirrorSpec(POSE_SPECS.Tear)

local function compilePose(spec)
	local pose = {}
	local function put(name, value, mirror)
		local y, z, x = value[2], value[3], value[4] or 0
		if mirror then
			y, z, x = -y, -z, -x
		end
		pose[name] = CFrame.new(Vector3.new(x, value[5] or 0, value[6] or 0) * SETTINGS.Size)
			* CFrame.Angles(math.rad(value[1]), math.rad(y), math.rad(z))
	end
	for key, value in pairs(spec) do
		if key ~= "R" and key ~= "L" then
			put(key, value, false)
		end
	end
	local left = spec.L or spec.R
	for _, segment in ipairs(LIMB_SEGMENTS) do
		if spec.R and spec.R[segment] then put("Right" .. segment, spec.R[segment], false) end
		if left and left[segment] then put("Left" .. segment, left[segment], true) end
	end
	return pose
end

local BANISH_KEYS = {
	{ 0.00, "Start" },
	{ 0.06, "Whiplash", "Out" },
	{ 0.22, "Cower", "Out" },
	{ 0.40, "Cower2", "InOut" },
	{ 0.55, "Cower", "InOut" },
	{ 0.80, "Limp", "InOut" },
	{ 0.97, "Jerk", "Out" },
	{ 1.10, "Seized", "Out" },
	{ 1.28, "Scream", "InOut" },
	{ 1.45, "StruggleA", "InOut" },
	{ 1.60, "StruggleB", "InOut" },
	{ 1.76, "StruggleC", "InOut" },
	{ 1.90, "Spasm", "Out" },
	{ 2.06, "StruggleA", "InOut" },
	{ 2.22, "StruggleB", "InOut" },
	{ 2.40, "Strain", "InOut" },
	{ 2.50, "Strain" },
	{ 2.56, "Yank", "Out" },
	{ 2.80, "Fight", "InOut" },
	{ 2.98, "StruggleC", "InOut" },
	{ 3.14, "FightB", "InOut" },
	{ 3.30, "FightB" },
	{ 3.36, "Yank", "Out" },
	{ 3.58, "FightB", "InOut" },
	{ 3.74, "StruggleA", "InOut" },
	{ 3.90, "Fight", "InOut" },
	{ 4.05, "Fight" },
	{ 4.11, "Yank", "Out" },
	{ 4.32, "Fight", "InOut" },
	{ 4.50, "StruggleB", "InOut" },
	{ 4.66, "Strain", "InOut" },
	{ 4.75, "Strain" },
	{ 4.81, "Wrench", "Out" },
	{ 4.95, "Grab", "Out" },
	{ 5.20, "Pull", "InOut" },
	{ 5.35, "Pull" },
	{ 5.55, "Taken", "Out" },
	{ 5.80, "Taken" },
}

local FAIL_KEYS = {
	{ 0.00, "Start" },
	{ 0.06, "Whiplash", "Out" },
	{ 0.22, "Cower", "Out" },
	{ 0.40, "Cower2", "InOut" },
	{ 0.55, "Cower", "InOut" },
	{ 0.80, "Limp", "InOut" },
	{ 0.97, "Jerk", "Out" },
	{ 1.10, "Seized", "Out" },
	{ 1.28, "Scream", "InOut" },
	{ 1.45, "StruggleA", "InOut" },
	{ 1.60, "StruggleB", "InOut" },
	{ 1.76, "StruggleC", "InOut" },
	{ 1.90, "Spasm", "Out" },
	{ 2.06, "StruggleA", "InOut" },
	{ 2.22, "StruggleB", "InOut" },
	{ 2.40, "Strain", "InOut" },
	{ 2.50, "Strain" },
	{ 2.56, "Yank", "Out" },
	{ 2.80, "Fight", "InOut" },
	{ 3.14, "FightB", "InOut" },
	{ 3.30, "FightB" },
	{ 3.36, "Yank", "Out" },
	{ 3.62, "Resist", "Out" },
	{ 3.88, "Resist", "InOut" },
	{ 3.95, "Tear", "Out" },
	{ 4.12, "Resist", "InOut" },
	{ 4.22, "TearB", "Out" },
	{ 4.40, "Strain", "InOut" },
	{ 4.48, "Tear", "Out" },
	{ 4.72, "Strain", "InOut" },
	{ 4.90, "Roar", "Out" },
	{ 5.25, "Roar", "InOut" },
	{ 5.45, "Drop", "InOut" },
	{ 5.62, "Land", "Out" },
	{ 6.10, "Land", "InOut" },
	{ 6.70, "Loom", "InOut" },
	{ 7.20, "Loom" },
}

local JOINT_LAG = {
	Pelvis = 0, LowerTorso = 0.01, MiddleTorso = 0.02, UpperTorso = 0.03, Neck = 0.05, Head = 0.07,
	Shoulder = 0.03, UpperArm = 0.04, UpperWrist = 0.06, LowerWrist = 0.08, Hand = 0.1,
	UpperLeg = 0.02, MiddleLeg = 0.04, LowerLeg = 0.06, Ankle = 0.08, Foot = 0.09,
	TieTop = 0.05, TieUpper = 0.07, TieMiddle = 0.09, TieLower = 0.11, TieBottom = 0.13,
}

local function jointLag(name)
	local segment = string.gsub(string.gsub(name, "^Right", ""), "^Left", "")
	return JOINT_LAG[name] or JOINT_LAG[segment] or 0.04
end

local function trembleAt(elapsed, fail)
	if fail and elapsed >= 3.36 then
		if elapsed < 4.9 then return 1.7 end
		if elapsed < 5.62 then return 2.1 end
		if elapsed < 6.3 then return 0.6 end
		return 0.15
	end
	if elapsed < 0.55 then return 0.7 end
	if elapsed < 0.97 then return 0.35 end
	if elapsed < 2.5 then return 1.1 end
	if elapsed < 4.75 then return 1.4 end
	return 1.9
end

local TREMBLE_DEGREES = {
	Head = 7, Neck = 4, UpperTorso = 3, MiddleTorso = 2, LowerTorso = 1.5, Pelvis = 1,
	RightShoulder = 3, LeftShoulder = 3, RightUpperArm = 2, LeftUpperArm = 2,
}

local GRIPPING_ARM = { RightShoulder = true, RightUpperArm = true, RightUpperWrist = true, RightLowerWrist = true, RightHand = true }

local EASING = {
	Out   = function(x) return 1 - (1 - x) ^ 3 end,
	InOut = function(x) return (1 - math.cos(x * math.pi)) / 2 end,
}

local function keyAt(keys, time)
	if time <= keys[1][1] then
		return keys[1], keys[1], 1
	end
	for index = 2, #keys do
		local key = keys[index]
		if time < key[1] then
			local previous = keys[index - 1]
			local alpha = math.clamp((time - previous[1]) / (key[1] - previous[1]), 0, 1)
			return previous, key, EASING[key[3] or "InOut"](alpha)
		end
	end
	local last = keys[#keys]
	return last, last, 1
end

local cachedFrom, cachedTo, cachedAlpha = {}, {}, {}

local function sampleBanish(poses, jointNames, lags, elapsed, into, fail)
	local keys = if fail then FAIL_KEYS else BANISH_KEYS
	local intensity = trembleAt(elapsed, fail)
	table.clear(cachedFrom)
	for index, name in ipairs(jointNames) do
		local lag = lags[name] or 0
		if not cachedFrom[lag] then
			cachedFrom[lag], cachedTo[lag], cachedAlpha[lag] = keyAt(keys, elapsed - lag)
		end
		local from, to, alpha = cachedFrom[lag], cachedTo[lag], cachedAlpha[lag]
		local cframe = (poses[from[2]][name] or CFrame.identity):Lerp(poses[to[2]][name] or CFrame.identity, alpha)
		local amount = math.rad((TREMBLE_DEGREES[name] or 2.5) * intensity)
		if not fail and GRIPPING_ARM[name] and elapsed > 4.9 and elapsed < 5.4 then
			amount *= 0.25
		end
		cframe *= CFrame.Angles(
			math.noise(index * 1.37, elapsed * 12) * 2 * amount,
			math.noise(index * 2.11, elapsed * 12 + 40) * 2 * amount,
			math.noise(index * 3.73, elapsed * 12 + 80) * 2 * amount
		)
		into[name] = cframe
	end

	local lift = if fail
		then math.clamp((elapsed - 2.5) / 1, 0, 1) * 20 * (1 - math.clamp((elapsed - 5.3) / 0.6, 0, 1))
		else math.clamp((elapsed - 2.5) / 3, 0, 1) * 30
	for index, name in ipairs(TIE_SEGMENTS) do
		if into[name] then
			local wave = math.sin(elapsed * 16 - index * 0.9) * (8 + 7 * intensity)
			into[name] *= CFrame.Angles(math.rad(lift * (if index == 1 then 1.4 else 0.5) + wave), math.rad(math.sin(elapsed * 9 + index) * 8), 0)
		end
	end
	return into
end

local function collectJoints(model)
	local joints, names, lags = {}, {}, {}
	for _, motor in ipairs(model:GetDescendants()) do
		if motor:IsA("Motor6D") and motor.Part1 then
			local name = motor.Part1.Name
			local rotation = motor.C0.Rotation
			table.insert(joints, { name = name, motor = motor, rotation = rotation, inverse = rotation:Inverse() })
			table.insert(names, name)
			lags[name] = jointLag(name)
		end
	end
	return joints, names, lags
end

local function currentPose(joints)
	local pose = {}
	for _, joint in ipairs(joints) do
		pose[joint.name] = joint.rotation * joint.motor.Transform * joint.inverse
	end
	return pose
end

local function applyPose(joints, pose)
	for _, joint in ipairs(joints) do
		joint.motor.Transform = joint.inverse * (pose[joint.name] or CFrame.identity) * joint.rotation
	end
end

local function stopTracks()
	for _, track in ipairs({ body.idle, body.walk, body.attack }) do
		pcall(function()
			track:Stop(0)
		end)
	end
	body.moving = false
	if body.footsteps then
		body.footsteps:Stop()
	end
end

local function findPart(model, name)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant.Name == name and descendant:IsA("BasePart") then
			return descendant
		end
	end
	return nil
end

local BODY_EMITTERS = { Triangles = true, ZoomParticle = true, YellowParticle = true }

local function bodyEffects(model)
	local lights, emitters, saved = {}, {}, {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("PointLight") then
			saved[descendant] = {
				Color = descendant.Color, Brightness = descendant.Brightness,
				Range = descendant.Range, Enabled = descendant.Enabled,
			}
			descendant.Brightness = 0
			descendant.Range = 16 * SETTINGS.Size
			descendant.Enabled = true
			table.insert(lights, descendant)
		elseif descendant:IsA("ParticleEmitter") and BODY_EMITTERS[descendant.Name] then
			saved[descendant] = {
				Color = descendant.Color, LightEmission = descendant.LightEmission,
				LightInfluence = descendant.LightInfluence, Enabled = descendant.Enabled,
			}
			descendant.LightEmission = 1
			descendant.LightInfluence = 0
			table.insert(emitters, descendant)
		end
	end
	return lights, emitters, saved
end

local CHAIN_TARGETS = {
	{ part = "RightHand",       angle = 35,   reach = 0.85, at = 0.95 },
	{ part = "LeftHand",        angle = 145,  reach = 0.85, at = 1.00 },
	{ part = "RightFoot",       angle = -60,  reach = 0.45, at = 1.12 },
	{ part = "LeftFoot",        angle = -120, reach = 0.45, at = 1.18 },
	{ part = "UpperTorso",      angle = -20,  reach = 0.9,  at = 1.28, offset = Vector3.new(0.9, 0.2, 0) },
	{ part = "UpperTorso",      angle = -160, reach = 0.9,  at = 1.34, offset = Vector3.new(-0.9, 0.2, 0) },
	{ part = "RightUpperWrist", angle = 5,    reach = 0.95, at = 1.44 },
	{ part = "LeftUpperWrist",  angle = 175,  reach = 0.95, at = 1.50 },
}

local function honchoBody(fail, failTimes)
	local model = state.model

	setMoving(false)
	local character = LocalPlayer.Character
	local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
	if playerRoot then
		local toPlayer = flatUnit(playerRoot.Position - state.position)
		if toPlayer then
			state.rotation = CFrame.lookAt(Vector3.zero, toPlayer)
		end
	end
	render()

	local joints, jointNames, lags = collectJoints(model)
	local poses = { Start = currentPose(joints) }
	for name, spec in pairs(POSE_SPECS) do
		poses[name] = compilePose(spec)
	end
	stopTracks()

	local basePosition = state.position
	local floorY = floorAt(state.position, state.position.Y - state.pivotHeight)
	local center = Vector3.new(state.position.X, floorY, state.position.Z)
	local radius = math.clamp(math.max(state.boxSize.X, state.boxSize.Z) / 2 + 4, 6, 16)
	local lights, emitters, saved = bodyEffects(model)

	local total = SETTINGS.Papers
	local streamBudget = math.floor(total * 0.4)
	local geyserBudget = math.floor(total * 0.35)
	local rainBudget = total - streamBudget - geyserBudget
	local joltBurst = math.floor(total * 0.025)
	local streamEnd = if fail then failTimes.Break else 5.8
	local streamLeft = streamBudget
	local streamRate = math.max(streamBudget - joltBurst * 4, 0) / (streamEnd - 1)
	local streamCarry = 0
	local lastStream = 0
	local frame = {}

	local honcho = {
		Scale      = SETTINGS.Size,
		Anchor     = center,
		Radius     = radius,

		Depth      = state.pivotHeight + state.headHeight + (5 + 2.2) * SETTINGS.Size,
		Lights     = lights,
		Emitters   = emitters,

		SnapFirst  = "RightHand",
		SnapGroups = { { "RightHand", "RightUpperWrist" }, { "LeftHand", "LeftUpperWrist" }, { "UpperTorso" } },
	}

	function honcho.Chains()
		local chains = {}
		for _, spec in ipairs(CHAIN_TARGETS) do
			local part = findPart(model, spec.part)
			if part then
				table.insert(chains, {
					part   = part,
					name   = spec.part,
					offset = (spec.offset or Vector3.zero) * SETTINGS.Size,
					angle  = spec.angle,
					reach  = spec.reach,
					at     = spec.at,
				})
			end
		end
		return chains
	end

	function honcho.Place(yOffset, offset)
		state.position = basePosition + Vector3.new(0, yOffset, 0)
		render(offset)
	end

	function honcho.Pose(elapsed, isFail)
		applyPose(joints, sampleBanish(poses, jointNames, lags, elapsed, frame, isFail))
	end

	function honcho.Step(_, elapsed, deltaTime)
		if elapsed < 1 or elapsed > streamEnd or streamLeft <= 0 then return end
		streamCarry += streamRate * deltaTime
		if elapsed - lastStream < 0.1 then return end
		lastStream = elapsed

		local count = math.min(math.floor(streamCarry), streamLeft)
		if count > 0 then
			streamCarry -= count
			streamLeft -= count
			burstFromBody(count, floorY)
		end
	end

	function honcho.Jolt()
		local burst = math.min(streamLeft, joltBurst)
		streamLeft -= burst
		burstFromBody(burst, floorY)
	end

	function honcho.Scream(_, kind)
		pcall(function()
			body.scream.PlaybackSpeed = if kind == "roar" then 0.7 else 0.85
			body.scream.Volume = if kind == "roar" then 3 else 2
			body.scream:Play()
		end)
	end

	function honcho.Vanish()
		if model.Parent then
			model:Destroy()
		end
		geyser(geyserBudget + streamLeft, center, radius, floorY)
		streamLeft = 0
	end

	function honcho.After()
		task.spawn(function()
			local area = radius * 2.4
			local rainStart = os.clock()
			local rained = 0
			while rained < rainBudget and not state.finished do
				RunService.Heartbeat:Wait()
				local due = math.floor(rainBudget * math.clamp((os.clock() - rainStart) / 2.5, 0, 1))
				for _ = rained + 1, due do
					local angle = math.random() * math.pi * 2
					local distance = math.sqrt(math.random()) * area
					local origin = center + Vector3.new(math.cos(angle) * distance, 10 + math.random() * 4, math.sin(angle) * distance)
					spawnPaper(origin, floorY, Vector3.new((math.random() - 0.5) * 2, -1 - math.random() * 2, (math.random() - 0.5) * 2), 6 + math.random() * 2)
				end
				rained = math.max(rained, due)
			end
		end)
	end

	function honcho.BreakFree()
		burstFromBody(streamLeft + math.floor(geyserBudget * 0.5), floorY)
		streamLeft = 0
	end

	function honcho.Recover()
		for instance, properties in pairs(saved) do
			if instance.Parent then
				for property, value in pairs(properties) do
					pcall(function()
						instance[property] = value
					end)
				end
			end
		end
		pcall(function()
			body.scream.PlaybackSpeed = 1
			body.scream.Volume = 2
		end)
		applyPose(joints, {})
		state.position = basePosition
		render()
	end

	return honcho
end

local function ritual(tool, removeToolAfter)
	log("rituale del crocifisso")

	local Ritual = ritualModule()
	if not Ritual then
		state.noRitual = true
		state.paused = false
		state.watching = true
		return
	end

	local ok, result = pcall(function()
		local _, fail = Ritual.Outcome(tool, false)
		return Ritual.Run({
			Model = state.model,
			Tool  = tool,
			Body  = honchoBody(fail, Ritual.FailTimes),
			Alive = function()
				return not state.finished
			end,
		})
	end)

	if removeToolAfter and tool and tool.Parent then
		pcall(function()
			tool:Destroy()
		end)
	end

	if not ok then
		error(result)
	end

	if result == "Banished" then
		finish("esorcizzato")
	elseif result == "Failed" then
		log("il crocifisso si è spezzato: riparte")
		state.paused = false
		if state.running then
			setMoving(true)
		end
		task.delay(FAIL_GRACE, function()
			if not state.finished then
				state.watching = true
			end
		end)
	end
end

local sightParams = RaycastParams.new()
sightParams.FilterType = Enum.RaycastFilterType.Exclude
sightParams.RespectCanCollide = true

local hidingSpots = CollectionService:GetTagged("HidingSpot")
local function refreshHidingSpots()
	hidingSpots = CollectionService:GetTagged("HidingSpot")
end
table.insert(connections, CollectionService:GetInstanceAddedSignal("HidingSpot"):Connect(refreshHidingSpots))
table.insert(connections, CollectionService:GetInstanceRemovedSignal("HidingSpot"):Connect(refreshHidingSpots))

local sightIgnore = {}

local function canSee(origin, target, character)

	table.clear(sightIgnore)
	table.move(hidingSpots, 1, #hidingSpots, 1, sightIgnore)
	table.insert(sightIgnore, character)
	table.insert(sightIgnore, state.model)
	sightParams.FilterDescendantsInstances = sightIgnore
	return workspace:Raycast(origin, target - origin, sightParams) == nil
end

local function heldCrucifix(character)
	if not character then return nil end

	local directTool = character:FindFirstChild("Crucifix")
	if directTool and directTool:IsA("Tool") then
		return directTool
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("Tool")
			and (descendant.Name == "Crucifix" or CollectionService:HasTag(descendant, "Crucifix")) then
			return descendant
		end
	end

	return nil
end

local otherCrucifixRayParams = RaycastParams.new()
otherCrucifixRayParams.FilterType = Enum.RaycastFilterType.Exclude
otherCrucifixRayParams.RespectCanCollide = false

local function getCharacterFromRaycastHit(hitInstance)
	local current = hitInstance
	while current and current ~= workspace do
		if current:IsA("Model") and Players:GetPlayerFromCharacter(current) then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function rayEntryDistanceToPart(origin, directionUnit, part)
	if not part or not part.Parent or not part:IsA("BasePart") then
		return nil
	end

	local localOrigin = part.CFrame:PointToObjectSpace(origin)
	local localDirection = part.CFrame:VectorToObjectSpace(directionUnit)
	local half = part.Size * 0.5
	local entry, exit = 0, math.huge

	for _, axis in ipairs({ "X", "Y", "Z" }) do
		local position = localOrigin[axis]
		local velocity = localDirection[axis]
		local extent = half[axis]

		if math.abs(velocity) < 0.00001 then
			if position < -extent or position > extent then
				return nil
			end
		else
			local near = (-extent - position) / velocity
			local far = (extent - position) / velocity
			if near > far then
				near, far = far, near
			end
			entry = math.max(entry, near)
			exit = math.min(exit, far)
			if exit < entry then
				return nil
			end
		end
	end

	return entry
end

local function scanOtherPlayerCrucifix()
	if state.noRitual or state.finished or not state.model or not state.model.Parent then
		return false
	end

	otherCrucifixRayParams.FilterDescendantsInstances = { state.model }

	for _, candidatePlayer in ipairs(Players:GetPlayers()) do
		if candidatePlayer ~= LocalPlayer then
			local character = candidatePlayer.Character
			if character and character:IsDescendantOf(workspace) and not character:GetAttribute("Hiding") then
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				local rootPart = character:FindFirstChild("HumanoidRootPart")

				if humanoid and humanoid.Health > 0 and rootPart and rootPart:IsA("BasePart")
					and (rootPart.Position - state.position).Magnitude <= CRUCIFIX_RANGE + 4 then
					local tool = heldCrucifix(character)
					if tool then
						local targets = { rootPart }
						for _, partName in ipairs({ "Head", "UpperTorso", "Torso", "LowerTorso" }) do
							local targetPart = character:FindFirstChild(partName)
							if targetPart and targetPart:IsA("BasePart") then
								table.insert(targets, targetPart)
							end
						end

						for _, targetPart in ipairs(targets) do
							if state.finished or state.paused or not state.model.Parent then
								return false
							end

							local direction = targetPart.Position - state.position
							local distance = direction.Magnitude
							if distance > 0.001 and distance <= CRUCIFIX_RANGE then
								local result = workspace:Raycast(state.position, direction, otherCrucifixRayParams)
								local hitCharacter = result and getCharacterFromRaycastHit(result.Instance) or nil

								if hitCharacter ~= character then
									local partEntry = rayEntryDistanceToPart(state.position, direction.Unit, targetPart)
									if partEntry and partEntry <= distance + 0.01
									and (not result or result.Distance > partEntry + 0.02) then
										hitCharacter = character
									end
								end

								if hitCharacter == character then
									state.paused = true
									state.watching = false
									spawnSafe("rituale altro giocatore", ritual, tool, true)
									return true
								end
							end
						end
					end
				end
			end
		end
	end

	return false
end

local lastShake = 0

local function watchPlayer()
	if not state.watching or state.paused then return end
	if scanOtherPlayerCrucifix() then return end

	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end

	local head = character:FindFirstChild("Head")
	local target = (head or root).Position
	local distance = (target - state.position).Magnitude
	if distance > ENCOUNTER_RANGE then return end

	if distance <= SHAKE_RANGE and os.clock() - lastShake > 0.1 then
		lastShake = os.clock()
		local closeness = 1 - distance / SHAKE_RANGE
		shake(1.5 * closeness, 20 * closeness, 0.1, 1)
	end

	if not canSee(state.position, target, character) then return end

	local crucifix = not state.noRitual and heldCrucifix(character)
	if crucifix and distance <= CRUCIFIX_RANGE then
		state.paused = true
		state.watching = false
		spawnSafe("rituale", ritual, crucifix)
		return
	end

	if distance <= SETTINGS.KillRange and not character:GetAttribute("Hiding") then
		state.paused = true
		state.watching = false
			spawnSafe("jumpscare", jumpscare, humanoid)
	end
end

local function moveTo(target)
	while state.running do
		local deltaTime = RunService.Heartbeat:Wait()
		if not state.running then return end

		if not state.paused then
			local offset = target - state.position
			local distance = offset.Magnitude
			if distance < 0.1 then return end

			state.position += offset.Unit * math.min(state.speed * deltaTime, distance)
			local direction = flatUnit(offset)
			if direction then
				local facing = CFrame.lookAt(Vector3.zero, direction)
				state.rotation = state.rotation:Lerp(facing, 1 - math.exp(-TURN_SPEED * deltaTime))
			end
			render(walkBob())
		end
	end
end

local function walk(points)
	local lift = Vector3.new(0, state.pivotHeight, 0)
	for _, point in ipairs(points) do
		if not state.running then return end
		moveTo(point.position + lift)
	end
end

local function waitWhileRunning(seconds)
	local deadline = os.clock() + seconds
	while state.running and os.clock() < deadline do
		RunService.Heartbeat:Wait()
	end
end

local function sinkAway()
	setMoving(false)
	local start = state.position
	local startedAt = os.clock()
	while state.running do
		local progress = (os.clock() - startedAt) / 0.9
		if progress >= 1 then break end
		state.position = start - Vector3.new(0, 20 * progress ^ 2, 0)
		render()
		RunService.Heartbeat:Wait()
	end
end

local function waitForSync()
	local latest = latestRoomValue()
	if not latest then
		problem("non trovo GameData.LatestRoom, parto subito senza sincronizzarmi")
		return
	end
	log("sincronizzato: parto alla prossima porta (ora %s)", tostring(latest.Value))
	latest.Changed:Wait()

	task.wait(0.5)
end

local function main()
	if SETTINGS.Sync then
		waitForSync()
		if state.finished then return end
	end

	local path = buildPath()
	log("percorso: %d punti", #path)
	if #path < 2 then
		problem("non trovo i nodi delle stanze in workspace.CurrentRooms")
		finish("nessun nodo")
		return
	end

	state.position = path[1].position + Vector3.new(0, state.pivotHeight, 0)
	local firstStep = flatUnit(path[2].position - path[1].position)
	if firstStep then
		state.rotation = CFrame.lookAt(Vector3.zero, firstStep)
	end
	render()
	state.model.Parent = workspace
	state.running = true

	setupBody()
	setMoving(false)

	waitWhileRunning(SETTINGS.Delay)
	if not state.running then return end

	state.watching = true
	setMoving(true)
	walk(path)

	for _ = 1, SETTINGS.Rebounds do
		if not state.running then return end
		setMoving(false)
		waitWhileRunning(REBOUND_DELAY)
		setMoving(true)
		walk(reversed(path))

		if not state.running then return end
		setMoving(false)
		waitWhileRunning(REBOUND_DELAY)

		path = buildPath()
		setMoving(true)
		walk(path)
	end
	if not state.running then return end

	state.watching = false
	sinkAway()
	finish("percorso finito")
end

local model = prepareModel()
if not model then
	problem("non riesco a caricare il modello %d", MODEL_ID)
	return
end
state.model = model
log("modello pronto: pivot %.1f stud sopra i piedi, testa %.1f sopra il pivot", state.pivotHeight, state.headHeight)

_G.HonchoCleanup = dismiss

local reportedWatchError = false
table.insert(connections, RunService.Heartbeat:Connect(function()
	local ok, err = pcall(watchPlayer)
	if not ok and not reportedWatchError then
		reportedWatchError = true
		problem("errore nel controllo del giocatore: %s", tostring(err))
	end
end))

spawnSafe("precaricamento", preloadRitual)
spawnSafe("percorso", main)
end

local entityConfig = {
    ["rbxassetid://1"]  = entityBehaviors.SA90,
    ["rbxassetid://2"]  = entityBehaviors.WH1T3,
    ["rbxassetid://3"]  = entityBehaviors.TUMA,
    ["rbxassetid://4"]  = entityBehaviors.OSAB,
    ["rbxassetid://5"]  = entityBehaviors.kITTY,
    ["rbxassetid://6"]  = entityBehaviors.Hunger,
    ["rbxassetid://7"]  = entityBehaviors.HIMS,
    ["rbxassetid://8"]  = entityBehaviors.bkeyes,
    ["rbxassetid://9"]  = entityBehaviors.dread,
    ["rbxassetid://10"]  = entityBehaviors.DEPTH1,
    ["rbxassetid://11"]  = entityBehaviors.coomon,
    ["rbxassetid://13"]  = entityBehaviors.CLCR,
    ["rbxassetid://14"]  = entityBehaviors.FLU,
    ["rbxassetid://15"]  = entityBehaviors.MOVERS,
    ["rbxassetid://16"]  = entityBehaviors.SMILEWH,
    ["rbxassetid://17"]  = entityBehaviors.SMILEWH2,
    ["rbxassetid://22"]  = entityBehaviors.Muffler1,
    ["rbxassetid://31"]  = entityBehaviors.DeerGodTWO,
    ["rbxassetid://37"]  = entityBehaviors.JEFFXZ,
    ["rbxassetid://38"]  = entityBehaviors.JEFFZR,
    ["rbxassetid://99"]  = entityBehaviors.TOUSHI,
    ["rbxassetid://888"]  = entityBehaviors.WHATTHIS,
    ["rbxassetid://580"]  = entityBehaviors.SHOOPFY,
    ["rbxassetid://085"]  = entityBehaviors.MR,
    ["rbxassetid://086"]  = entityBehaviors.MRB,
    ["rbxassetid://087"]  = entityBehaviors.MC,
    ["rbxassetid://088"]  = entityBehaviors.MT,
    ["rbxassetid://089"]  = entityBehaviors.MD,
    ["rbxassetid://080"]  = entityBehaviors.MO,
    ["rbxassetid://081"]  = entityBehaviors.MM,
    ["rbxassetid://082"]  = entityBehaviors.MS,
    ["rbxassetid://0800"]  = entityBehaviors.MH,
    ["rbxassetid://083"]  = entityBehaviors.MF,
    ["rbxassetid://0854"]  = entityBehaviors.TheBoiledOne,
    ["rbxassetid://0855"]  = entityBehaviors.Baldi,
    ["rbxassetid://0856"]  = entityBehaviors.Baldi2,
    ["rbxassetid://0857"]  = entityBehaviors.FireMeld,
    ["rbxassetid://08588"]  = entityBehaviors.JEFFDEATH,
    ["rbxassetid://09666"]  = entityBehaviors.HATRED2,
    ["rbxassetid://8324537"]  = entityBehaviors.Claim,
    ["rbxassetid://623868"]  = entityBehaviors.Honcho,
    ["rbxassetid://12"]  = entityBehaviors.munci1
}

local checkedEntities = {}

local CONTAINER_NAMES = {"############", "Scary Entity"}

local function universalCheckSound(sound)
    if not sound:IsA("Sound") then return end

    local soundId = sound.SoundId
    local targetBehavior = entityConfig[soundId]

    if targetBehavior then
        local parent = sound.Parent

        if parent and table.find(CONTAINER_NAMES, parent.Name) then
            local grandParent = parent.Parent
            if grandParent and grandParent.Name == "CustomEntity" then
                if not checkedEntities[grandParent] then
                    checkedEntities[grandParent] = true
                    targetBehavior()
                end
            end
        end
    end
end

workspace.DescendantAdded:Connect(function(obj)
    wait(0.1)
    universalCheckSound(obj)
end)

for _, entity in pairs(workspace:GetChildren()) do
    if entity.Name == "CustomEntity" then

        for _, containerName in ipairs(CONTAINER_NAMES) do
            local container = entity:FindFirstChild(containerName)
            if container then
                for _, child in pairs(container:GetChildren()) do
                    universalCheckSound(child)
                end
            end
        end
    end
end

local hint = Instance.new("Hint", Workspace)
hint.Text = "LoadingFour... Doors HardCore V10.7.2 By Mr.key & HeavenNow & Number303 :)"
game.Debris:AddItem(hint, 2)