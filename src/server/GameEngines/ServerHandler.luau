local WaveEngine = require(game.ServerScriptService.GameEngines.EnemyHandler)
local TowerEngine = require(game.ServerScriptService.GameEngines.TowerHandler)
local Waves = require(script.Waves)
local DataManager = require(game.ServerScriptService.GameEngines.DataManager)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local EventsFolder = ReplicatedStorage:WaitForChild("Events")

local CurrentWave = workspace.WorldValues:WaitForChild("CurrentWave")
local Map = workspace.CurrentMap:FindFirstChildWhichIsA("Folder")
local OnPlaceTower = EventsFolder:WaitForChild("OnPlaceTower")
local OnUpgradeTower = EventsFolder:WaitForChild("OnUpgradeTower")
local OnSellTower = EventsFolder:WaitForChild("OnSellTower")
local OnChangeWeapon = EventsFolder:WaitForChild("OnChangeWeapon")
local OnChangePriority = EventsFolder:WaitForChild("OnChangePriority")
local OnChangeMoney = EventsFolder:WaitForChild("OnChangeMoney")
local destructionEvent = Map:FindFirstChild("DestructionEvent")
local OnEndOfRound = EventsFolder:FindFirstChild("OnEndOfRound")
local destructionAnimation = destructionEvent:FindFirstChild("DestructionAnimation")
local HP = destructionEvent:FindFirstChild("HP") 
local trackLength = destructionEvent:FindFirstChild("TrackLength")
local endParticlesTime = destructionEvent:FindFirstChild("EndParticlesTime")

local currentlyPlayingAnimation = false
local checkdebounce = false

local function setCollisionGroup(player)
	player.CharacterAdded:Connect(function(character)
		for _, descendant in pairs(character:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.CollisionGroup = "Players"
			end
		end
	end)
end

local function placeTower(player, name, cframe, weapon)
	TowerEngine.Spawn(player, name, cframe, weapon)
end

local function upgradeTower(player, object)
	TowerEngine.Upgrade(player, object)
end

local function sellTower(player, object)
	TowerEngine.Sell(player, object)
end

local function changeWeapon(player, object, weapon)
	TowerEngine.ChangeWeapon(player, object, weapon)
end

local function changePriority(player, object, weapon)
	TowerEngine.changePriority(player, object)
end

local function transferMoney(player, money, playerToTransfer)
	if player and playerToTransfer then
		if player.leaderstats.Cash.Value >= money then
			if playerToTransfer ~= player then
				player.leaderstats.Cash.Value -= money
				playerToTransfer.leaderstats.Cash.Value += money
			end
		end
	end
end

local function playSound(soundID)
	local Sound = Instance.new("Sound", game.Workspace.TemporaryItems)
	Sound.SoundId = soundID
	Sound.PlaybackSpeed = 1
	Sound.Volume = 1
	Sound:Play()
	coroutine.resume(coroutine.create(function()
		wait(Sound.TimeLength)
		Sound:Destroy()
	end) )
end

local function startGame()
	Map.StartofRoundSound:Play()
	
	while wait() do
		if workspace.Enemies:GetChildren()[1] == nil then
			local Wave = Waves["Wave"..tostring(CurrentWave.Value)]
			for i, EnemySpawns in pairs(Wave) do
				WaveEngine.Spawn(EnemySpawns["Name"], EnemySpawns["Amount"], Map.MapParts.BeginPart) 
			end
			
			if CurrentWave.Value == 1 then
				repeat wait() until #game.Workspace.Towers:GetChildren() >= #game.Players:GetPlayers()
				wait(0.25)
				
				for i = 1, 35, 1 do
					local x = math.random(Map.ArtilleryRadius.Position.X - (Map.ArtilleryRadius.Size.X / 2), Map.ArtilleryRadius.Position.X + (Map.ArtilleryRadius.Size.X / 2))
					local y = 1
					local z = math.random(Map.ArtilleryRadius.Position.Z - (Map.ArtilleryRadius.Size.Z / 2), Map.ArtilleryRadius.Position.Z + (Map.ArtilleryRadius.Size.Z / 2))
					local newCFrame = CFrame.new(x, y, z)
					local newExplosion = Instance.new("Explosion")
					newExplosion.Name = "ArtilleryExplosion"
					newExplosion.ExplosionType = Enum.ExplosionType.NoCraters
					newExplosion.BlastRadius = 20
					newExplosion.BlastPressure = 0
					newExplosion.DestroyJointRadiusPercent = 0
					newExplosion.Position = newCFrame.Position
					newExplosion.Parent = workspace.TemporaryItems
					playSound("rbxassetid://5801257793") 
					
					newExplosion.Hit:Connect(function(hit)
						if hit.Parent:IsDescendantOf(workspace.Enemies) then
							if hit.Parent:FindFirstChild("Humanoid") then
								hit.Parent.Humanoid:TakeDamage(75 * #game.Players:GetChildren()) 
								hit.Parent.LastHit.Value = nil
							end
						end
					end)
					
					wait(0.25)
				end
				
				for _, v in pairs(workspace.Enemies:GetChildren()) do
					v.Humanoid.Health = 0
				end
			end
			
			if CurrentWave.Value == 20 then
				destructionEvent.HP.Value = 0
			end
			
			if CurrentWave.Value == 40 then
				if workspace.Enemies:FindFirstChild("The Necrofiend") then
					while wait() do
						if workspace.Enemies:FindFirstChild("The Necrofiend").Humanoid.Health <= 10000 then
							Map.EndofRoundSound:Play()
							
							repeat wait() until workspace.Enemies:FindFirstChild("The Necrofiend").Humanoid.Health <= 0 
							for _, v in pairs(game.Players:GetChildren()) do 
								v.Character.HumanoidRootPart.Anchored = true 
							end
							OnEndOfRound:FireAllClients("Won") 
							break
						end
					end
				end
			end
			
			repeat wait() until workspace.Enemies:GetChildren()[1] == nil
			
			for _, player in pairs(game.Players:GetPlayers()) do
				player.leaderstats.Cash.Value += 50 + (25 * CurrentWave.Value) 
			end
			
			wait(5)
			CurrentWave.Value += 1
		end
	end
end

local function DestructionEvent()
	if currentlyPlayingAnimation == false then
		if destructionEvent then
			local animationTrack = destructionEvent.AnimationController:LoadAnimation(destructionAnimation)
			
			if HP.Value <= 0 then
				currentlyPlayingAnimation = true

				for i, parts in pairs(destructionEvent.Parts:GetChildren()) do
					if parts:FindFirstChild("ParticleEmitter") then
						parts.ParticleEmitter.Enabled = true
					end
				end
				
				destructionEvent.Block.PathfindingModifier.PassThrough = true
				animationTrack.Priority = Enum.AnimationPriority.Action4
				animationTrack:Play() 
				game.ReplicatedStorage.Events.OnDestructionEvent:FireAllClients(true)

				wait(endParticlesTime.Value)

				for i, parts in pairs(destructionEvent.Parts:GetChildren()) do
					if parts:FindFirstChild("ParticleEmitter") then
						parts.ParticleEmitter.Enabled = false
					end
				end

				wait(trackLength.Value - endParticlesTime.Value)
				game.ReplicatedStorage.Events.OnDestructionEvent:FireAllClients(false)
				animationTrack:AdjustSpeed(0)
				
				--will put a code here if there is multiple maps
			end
		end
	end
end

local function playerRemoving(player)
	for _, tower in pairs(game.Workspace.Towers:GetChildren()) do
		if tower.TowerValues.Owner.Value == player then
			tower:Destroy()
		end
	end
end

local function checkHealth()
	if checkdebounce == false then
		if Map.MapParts.EndPart.HP.Value <= 0 then
			checkdebounce = true
			OnEndOfRound:FireAllClients("Lost")
			for _, v in pairs(game.Players:GetChildren()) do 
				if v:IsA("Player") then
					v.Character.HumanoidRootPart.Anchored = true 
				end
			end 
		end 
	end
end

Map.MapParts.EndPart.HP:GetPropertyChangedSignal("Value"):Connect(checkHealth)
RunService.Heartbeat:Connect(DestructionEvent)
game.Players.PlayerAdded:Connect(setCollisionGroup) 
game.Players.PlayerRemoving:Connect(playerRemoving)
OnChangeMoney.OnServerEvent:Connect(transferMoney)
OnChangePriority.OnServerEvent:Connect(changePriority)
OnPlaceTower.OnServerEvent:Connect(placeTower)
OnUpgradeTower.OnServerEvent:Connect(upgradeTower)
OnSellTower.OnServerEvent:Connect(sellTower)
OnChangeWeapon.OnServerEvent:Connect(changeWeapon)

repeat wait(1) workspace.WorldValues.TimeRemainingUntil.Value -= 1 playSound("rbxassetid://9126031156") until workspace.WorldValues.TimeRemainingUntil.Value <= 0
startGame()