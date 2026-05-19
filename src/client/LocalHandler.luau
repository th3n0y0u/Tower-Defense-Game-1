local player = game.Players.LocalPlayer
local camera = workspace.CurrentCamera
local mouse = player:GetMouse()
local CameraShaker = require(game.ReplicatedStorage.ReplicatedEngines.CameraShaker)

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
local tweenInfo2 = TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
local tweenInfo3 = TweenInfo.new(0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
local EnemiesFolder = workspace:WaitForChild("Enemies")
local TowersFolder = ReplicatedStorage:WaitForChild("Towers")
local PlaceHolderFolder = workspace:WaitForChild("PlaceholderTowers")
local EventsFolder = ReplicatedStorage:WaitForChild("Events")
local ImagesFolder = ReplicatedStorage:WaitForChild("Images")

local OnDestructionEvent = EventsFolder:WaitForChild("OnDestructionEvent")
local OnPlaceTower = EventsFolder:WaitForChild("OnPlaceTower")
local OnSellTower = EventsFolder:WaitForChild("OnSellTower")
local OnUpgradeTower = EventsFolder:WaitForChild("OnUpgradeTower")
local OnChangeWeapon = EventsFolder:WaitForChild("OnChangeWeapon")
local OnChangePriority = EventsFolder:WaitForChild("OnChangePriority")
local OnEndOfRound = EventsFolder:WaitForChild("OnEndOfRound")
local OnChangeMoney = EventsFolder:WaitForChild("OnChangeMoney")

local GameMenuGUI = player.PlayerGui:WaitForChild("GameMenu")
local UpgradeFrame = GameMenuGUI:WaitForChild("UpgradeFrame")
local CurrentWave = workspace.WorldValues:WaitForChild("CurrentWave")
local CurrentMap = workspace.CurrentMap:FindFirstChildWhichIsA("Folder")

local camShake = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(shakeCFrame)
	camera.CFrame = camera.CFrame * shakeCFrame
end)

local towerToPlace = nil
local placeholderTowerAnimation = nil
local towerUpgradingQueue = nil
local currentlyUsingRay
local currentlySelectingWeapon
local currentlyUpgrading
local currentlySelling
local inWeaponButton
local canPlace = false
local currentDebounce = false
local transferMoneyMenuOpen = false
local playerListOpen = false
local rotationAngle = 0

local function changeAmountofEnemies()
	GameMenuGUI.Waves.CurrentAmountofEnemies.Text = #workspace.Enemies:GetChildren() 
end

local function changeAmountOfWaves()
	GameMenuGUI.Waves.WaveAmount.Text = workspace.WorldValues.TotalWaves.Value - workspace.WorldValues.CurrentWave.Value.." Waves Remaining" 
end

local function changeHealth()
	GameMenuGUI.HealthBackgroundBar.Health.Text = CurrentMap.MapParts.EndPart.HP.Value.."/".."2500"
	GameMenuGUI.HealthBackgroundBar.HealthBar:TweenSize(UDim2.new(CurrentMap.MapParts.EndPart.HP.Value / 2500, 0, 1, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
end

local function changeStats()
	GameMenuGUI.TowerCount.Text = player:WaitForChild("TowerSlots").TowerCount.Value.."/"..36
	GameMenuGUI.Money.Text = player.leaderstats.Cash.Value.."$"
end

local function openclosetransferMoney()
	if transferMoneyMenuOpen == false then
		transferMoneyMenuOpen = true
		GameMenuGUI.TransferMoney.OpenButton.Text = "↓"
		GameMenuGUI.TransferMoney:TweenPosition(UDim2.new(0.05, 0, 0.65, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.3) 
	elseif transferMoneyMenuOpen == true then
		transferMoneyMenuOpen = false
		GameMenuGUI.TransferMoney.OpenButton.Text = "↑"
		GameMenuGUI.TransferMoney:TweenPosition(UDim2.new(0.05, 0, 1, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.3) 
	end
end

local function errorMessage(text)
	local newErrorMessage = script.ErrorMessageTemplate:Clone()
	newErrorMessage.Parent = GameMenuGUI.ErrorMessages
	newErrorMessage.Text = text
	newErrorMessage:TweenPosition(UDim2.new(0.072, 0, -1.379, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 1)

	for i = 0.1, 1, 0.1 do
		newErrorMessage.TextTransparency = i
		wait(0.1)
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

local function roundDecimal(num, places)
	places = math.pow(10, places or 0)
	num = num * places

	if num >= 0 then 
		num = math.floor(num + 0.5) 
	else 
		num = math.ceil(num - 0.5) 
	end

	return num / places 
end
 
local function openPlayerList()
	if playerListOpen == false then
		playerListOpen = true
		GameMenuGUI.TransferMoney.PlayerList.Visible = true
		GameMenuGUI.TransferMoney.PlayerList:TweenSizeAndPosition(UDim2.new(0.498, 0, 1.061, 0), UDim2.new(0.178, 0, 0.359, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.3)
		GameMenuGUI.TransferMoney.OpenPlayersButton.Text = "↓"
		
		for i, v in pairs(game.Players:GetPlayers()) do
			if v.Name ~= game.Players.LocalPlayer.Name then
				local userId = v.UserId
				local thumbType = Enum.ThumbnailType.HeadShot
				local thumbSize = Enum.ThumbnailSize.Size420x420
				local content, isReady = game.Players:GetUserThumbnailAsync(userId, thumbType, thumbSize)
				local newTemplate = script.PlayerListTemplate:Clone()
				newTemplate.PlayerName.Text = v.Name
				newTemplate.PlayerImage.Image = content
				newTemplate.Parent = GameMenuGUI.TransferMoney.PlayerList
				newTemplate.Position = UDim2.new(0, 0, (0.12 * (i - 2)), 0)
				
				newTemplate.MouseButton1Up:Connect(function()
					GameMenuGUI.TransferMoney.PlayerName.Text = v.Name
					GameMenuGUI.TransferMoney.PlayerImage.Image = content
					
					playerListOpen = false
					GameMenuGUI.TransferMoney.OpenPlayersButton.Text = "↑"
					GameMenuGUI.TransferMoney.PlayerList:TweenSizeAndPosition(UDim2.new(0.498, 00.157, 0), UDim2.new(0.178, 0, 0.359, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.3)
					GameMenuGUI.TransferMoney.PlayerList:ClearAllChildren()
					GameMenuGUI.TransferMoney.PlayerList.Visible = false
				end)
			end
		end
	elseif playerListOpen == true then
		playerListOpen = false
		GameMenuGUI.TransferMoney.OpenPlayersButton.Text = "↑"
		GameMenuGUI.TransferMoney.PlayerList:TweenSizeAndPosition(UDim2.new(0.498, 00.157, 0), UDim2.new(0.178, 0, 0.359, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.3)
		GameMenuGUI.TransferMoney.PlayerList:ClearAllChildren()
		GameMenuGUI.TransferMoney.PlayerList.Visible = false
	end
end

local function transferMoney()
	local function transferMoneyErrorMessage(text)
		GameMenuGUI.TransferMoney.MoneyAmount.Text = text
		wait(0.5)
		GameMenuGUI.TransferMoney.MoneyAmount.Text = "Money Amount"
	end
	
	if tonumber(GameMenuGUI.TransferMoney.MoneyAmount.Text) and tonumber(GameMenuGUI.TransferMoney.MoneyAmount.Text) > 0 then
		if tonumber(GameMenuGUI.TransferMoney.MoneyAmount.Text) <= player.leaderstats.Cash.Value then
			if game.Players:FindFirstChild(GameMenuGUI.TransferMoney.PlayerName.Text) and GameMenuGUI.TransferMoney.PlayerName.Text ~= game.Players.LocalPlayer.Name then
				OnChangeMoney:FireServer(tonumber(GameMenuGUI.TransferMoney.MoneyAmount.Text), game.Players:FindFirstChild(GameMenuGUI.TransferMoney.PlayerName.Text)) 
				playSound("rbxassetid://13865734018") 
				GameMenuGUI.TransferMoney.MoneyAmount.Text = "Money Amount" 
			else
				transferMoneyErrorMessage("Invalid player!")
			end
		else
			transferMoneyErrorMessage("Not enough money!")
		end
	else
		transferMoneyErrorMessage("Invalid number!")
	end
end

local function startingGame()
	camShake:Start() 
	GameMenuGUI.RoundStarting.Text = "Protect the Positions"
	GameMenuGUI.RoundStarting:TweenSizeAndPosition(UDim2.new(0.224, 0, 0.106, 0), UDim2.new(0.388, 0, 0.233, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
	GameMenuGUI.Waves.Visible = true
	GameMenuGUI.PointName.Visible = true
	GameMenuGUI.PointName.Text = CurrentMap.MapParts.EndPart.PointName.Value
	GameMenuGUI.PointName:TweenSizeAndPosition(UDim2.new(0.149, 0, 0.08, 0), UDim2.new(0.425, 0, 0.356, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
	GameMenuGUI.Waves.ImageLabel1:TweenPosition(UDim2.new(0.7, 0, 0.097, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
	GameMenuGUI.Waves.CurrentAmountofEnemies:TweenPosition(UDim2.new(0.188, 0, 0.161, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
	GameMenuGUI.Waves.WaveAmount:TweenSizeAndPosition(UDim2.new(0.613, 0, 0.971, 0), UDim2.new(0.241, 0, 1.162, 0) , Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
	changeAmountOfWaves() 
	changeAmountofEnemies()
	changeHealth()
	wait(5)
	local MarkerPosition, MarkerVisible = game.Workspace.CurrentCamera:WorldToScreenPoint(CurrentMap.MapParts.EndPart.Position)
	local MarkerAbsolute = GameMenuGUI.PointName.AbsoluteSize
	local MarkerPositionX = MarkerPosition.X - MarkerAbsolute.X/2
	local MarkerPositionY = MarkerPosition.Y - MarkerAbsolute.Y/2

	GameMenuGUI.RoundStarting:TweenSizeAndPosition(UDim2.new(0.103, 0, 0.049, 0), UDim2.new(0.471, 0, 0.242, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
	GameMenuGUI.PointName:TweenPosition(UDim2.new(0, MarkerPositionX, 0, MarkerPositionY), Enum.EasingDirection.Out, Enum.EasingStyle.Sine) 
	wait(0.5) 
	CurrentMap.MapParts.EndPart.Billboard.Enabled = true
	GameMenuGUI.PointName.Visible = false
	GameMenuGUI.RoundStarting.Visible = false 
	GameMenuGUI.Waves.WaveAmount:TweenSizeAndPosition(UDim2.new(0.469, 0, 0.742, 0), UDim2.new(0.314, 0, 1.097, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
	GameMenuGUI.HealthBackgroundBar.Visible = true
	GameMenuGUI.HealthBackgroundBar:TweenSizeAndPosition(UDim2.new(0.368, 0, 0.031, 0), UDim2.new(0.328, 0, 0.14, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
	changeAmountofEnemies()
end 

local function DestructionEvent(condition)
	if (game.Workspace.DestructionEvent.PrimaryPart.Position - player.Character.HumanoidRootPart.Position).Magnitude < 25 then
		game.Workspace.DestructionEvent.DestructionEventSound:Play()
		while wait(0.25) do
			if condition == true then
				camShake:Shake(CameraShaker.Presets.Earthquake)
			elseif condition == false then
				game.Workspace.DestructionEvent.DestructionEventSound:Stop() 
				camShake:Stop()
				break
			end
		end
	end 
end

local function castRay()
	local mousePosition = UserInputService:GetMouseLocation()
	local mouseRay = camera:ViewportPointToRay(mousePosition.X, mousePosition.Y)

	local raycastResult = workspace:Raycast(mouseRay.Origin, mouseRay.Direction * 1000)

	return raycastResult
end

local function setGUIInfo()
	if #PlaceHolderFolder:GetChildren() == 0 then
		local raycastResult = castRay()
		if raycastResult and raycastResult.Instance then
			if raycastResult.Instance.Parent:FindFirstChild("Humanoid") then
				if raycastResult.Instance.Parent:IsDescendantOf(EnemiesFolder) then
					if raycastResult.Instance.Parent.Values:FindFirstChild("HasArmor") then
						GameMenuGUI.EnemyInfo.ArmorBackgroundBar.Visible = true  
						GameMenuGUI.EnemyInfo.ArmorBackgroundBar.AmountOfHealth.Text = math.floor(raycastResult.Instance.Parent.Values.ArmorHealth.Value + 0.5).."/"..raycastResult.Instance.Parent.Values.MaxArmorHealth.Value
						GameMenuGUI.EnemyInfo.ArmorBackgroundBar.HealthBar:TweenSize(UDim2.new(raycastResult.Instance.Parent.Values.ArmorHealth.Value / raycastResult.Instance.Parent.Values.MaxArmorHealth.Value, 0, 1, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
					else
						GameMenuGUI.EnemyInfo.ArmorBackgroundBar.Visible = false
					end
					GameMenuGUI.EnemyInfo.EnemyName.Text = raycastResult.Instance.Parent.Name
					GameMenuGUI.EnemyInfo.BackgroundBar.AmountOfHealth.Text = math.floor(raycastResult.Instance.Parent.Humanoid.Health + 0.5).."/"..raycastResult.Instance.Parent.Humanoid.MaxHealth
					GameMenuGUI.EnemyInfo.BackgroundBar.HealthBar:TweenSize(UDim2.new(raycastResult.Instance.Parent.Humanoid.Health / raycastResult.Instance.Parent.Humanoid.MaxHealth, 0, 1, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
					GameMenuGUI.EnemyInfo.Position = UDim2.new(0, mouse.X, 0, mouse.Y)
					GameMenuGUI.EnemyInfo.Visible = true
					GameMenuGUI.TowerInfo.Visible = false
				elseif raycastResult.Instance.Parent:IsDescendantOf(workspace.Towers) then
					if raycastResult.Instance.Name ~= "RangePart" then
						GameMenuGUI.TowerInfo.TowerName.Text = raycastResult.Instance.Parent.TowerValues.Owner.Value.Name.."'s "..raycastResult.Instance.Parent.Name.."["..raycastResult.Instance.Parent.TowerValues.UpgradeValue.Value.."]"
						GameMenuGUI.TowerInfo.Position = UDim2.new(0, mouse.X, 0, mouse.Y)
						GameMenuGUI.TowerInfo.Visible = true
						GameMenuGUI.EnemyInfo.Visible = false
					end
				else
					GameMenuGUI.EnemyInfo.Visible = false
					GameMenuGUI.TowerInfo.Visible = false 
				end
			else
				GameMenuGUI.EnemyInfo.Visible = false
				GameMenuGUI.TowerInfo.Visible = false
			end
		else
			GameMenuGUI.EnemyInfo.Visible = false
			GameMenuGUI.TowerInfo.Visible = false 
		end
	end
end

local function movePlaceHolderTower(PlaceHolderTower)
	if PlaceHolderFolder:FindFirstChild(PlaceHolderTower.Name) then
		local mousePosition = UserInputService:GetMouseLocation()
		local mouseRay = camera:ViewportPointToRay(mousePosition.X, mousePosition.Y)
		local raycastParams = RaycastParams.new()
		raycastParams.FilterType = Enum.RaycastFilterType.Include
		raycastParams.FilterDescendantsInstances = {CurrentMap.PlaceableAreas:GetChildren(), CurrentMap.Paths:GetChildren(), CurrentMap.MapParts:GetChildren(), workspace.Towers:GetChildren()}

		local raycastResult = workspace:Raycast(mouseRay.Origin, mouseRay.Direction * 1000, raycastParams)

		if raycastResult and raycastResult.Instance then
			if PlaceHolderTower and PlaceHolderTower.PrimaryPart then
				canPlace = true
				local x = raycastResult.Position.X
				local y = raycastResult.Position.Y + PlaceHolderTower["Right Leg"].Size.Y + (PlaceHolderTower.PrimaryPart.Size.Y / 2) 
				local z = raycastResult.Position.Z
				local newCFrame = CFrame.new(x, y, z)
				local goal = {CFrame = newCFrame * CFrame.Angles(0, math.rad(rotationAngle), 0)}
				local Tween = TweenService:Create(PlaceHolderTower.HumanoidRootPart, tweenInfo3, goal)
				GameMenuGUI.Instructions:TweenPosition(UDim2.new(0, mousePosition.X, 0, mousePosition.Y - 10), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.05)
				Tween:Play()
				
				--PlaceHolderTower.HumanoidRootPart.CFrame = newCFrame * CFrame.Angles(0, math.rad(rotationAngle), 0) 

				for _, part in pairs(PlaceHolderTower:GetChildren()) do
					if part:IsA("Part") then
						part.BrickColor = BrickColor.new("Steel blue")
					end
				end
				
				if not (raycastResult.Instance:IsDescendantOf(CurrentMap.PlaceableAreas)) and (raycastResult.Instance.Name ~= "RangePart") then 
					canPlace = false
				elseif (raycastResult.Instance:IsDescendantOf(CurrentMap.MapParts)) then
					canPlace = false
				end
			end
		else
			canPlace = false
		end
		
		if canPlace == false then
			for _, part in pairs(PlaceHolderTower:GetChildren()) do
				if part:IsA("Part") then
					part.BrickColor = BrickColor.new("Really red")
				end
			end 
		end
	end
end

local function setUpRestrictedAreas()
	for _, part in pairs(CurrentMap.RestrictedAreas:GetChildren()) do
		part.Transparency = 0.5
	end

	for _, tower in pairs(workspace.Towers:GetChildren()) do 
		for _, part in pairs(tower:GetChildren()) do
			if part.Name == "RestrictedArea" then
				part.Transparency = 0.5
			end
		end
	end
end

local function removeRestrictedAreas()
	for _, part in pairs(CurrentMap.RestrictedAreas:GetChildren()) do
		part.Transparency = 1
	end

	for _, tower in pairs(workspace.Towers:GetChildren()) do 
		for _, part in pairs(tower:GetChildren()) do
			if part.Name == "RestrictedArea" then
				part.Transparency = 1
			end
		end
	end
end

local function setUpPlaceHolderTower()
	PlaceHolderFolder:ClearAllChildren()
	local PlaceHolderTower = towerToPlace:Clone()
	PlaceHolderTower.NPCTargettingScript.Disabled = true
	PlaceHolderTower.Parent = workspace.PlaceholderTowers 
	GameMenuGUI.Instructions.Visible = true

	placeholderTowerAnimation = PlaceHolderTower:WaitForChild("Humanoid"):WaitForChild("Animator"):LoadAnimation(PlaceHolderTower.TowerAnimations.PlaceHolderTowerAnimation)
	placeholderTowerAnimation.Priority = Enum.AnimationPriority.Idle
	placeholderTowerAnimation:Play()

	for _, part in pairs(PlaceHolderTower:GetChildren()) do
		if part:IsA("Part") then
			if (part.Name ~= "RangePart") and (part.Name ~= "RestrictedArea") and (part.Name ~= "HumanoidRootPart") then
				part.Transparency = 0.3
			end
		end
	end
	
	for _, tower in pairs(workspace.Towers:GetChildren()) do
		tower.RangePart.Transparency = 1
	end
	
	if PlaceHolderTower.TowerValues:FindFirstChild("ShowRangeWithoutWeapon") then
		local goal = {Size = Vector3.new(0.001, PlaceHolderTower.TowerValues.ReviveRange.Value, PlaceHolderTower.TowerValues.ReviveRange.Value)}
		local tween = TweenService:Create(PlaceHolderTower.RangePart, tweenInfo, goal)
		PlaceHolderTower.RangePart.Transparency = 0.5
		tween:Play()
	end
	
	setUpRestrictedAreas()

	currentlyUsingRay = RunService.RenderStepped:Connect(function()
		movePlaceHolderTower(PlaceHolderTower)
	end) 
end

local function setUpSlots()
	repeat wait() until player:FindFirstChild("TowerSlots")
	
	local userId = game.Players.LocalPlayer.UserId
	local thumbType = Enum.ThumbnailType.HeadShot
	local thumbSize = Enum.ThumbnailSize.Size420x420
	local content, isReady = game.Players:GetUserThumbnailAsync(userId, thumbType, thumbSize)
	GameMenuGUI.TransferMoney.PlayerName.Text = game.Players.LocalPlayer.Name
	GameMenuGUI.TransferMoney.PlayerImage.Image = content
	
	if TowersFolder:FindFirstChild(player.TowerSlots.Slot1.Value) then
		GameMenuGUI.Slots.Slot1.Cost.Text = TowersFolder:FindFirstChild(player.TowerSlots.Slot1.Value).TowerValues.Price.Value.."$"
	end
	if TowersFolder:FindFirstChild(player.TowerSlots.Slot2.Value) then
		GameMenuGUI.Slots.Slot2.Cost.Text = TowersFolder:FindFirstChild(player.TowerSlots.Slot2.Value).TowerValues.Price.Value.."$"
	end
	if TowersFolder:FindFirstChild(player.TowerSlots.Slot3.Value) then
		GameMenuGUI.Slots.Slot3.Cost.Text = TowersFolder:FindFirstChild(player.TowerSlots.Slot3.Value).TowerValues.Price.Value.."$"
	end
	if TowersFolder:FindFirstChild(player.TowerSlots.Slot4.Value) then
		GameMenuGUI.Slots.Slot4.Cost.Text = TowersFolder:FindFirstChild(player.TowerSlots.Slot4.Value).TowerValues.Price.Value.."$" 
	end
	if TowersFolder:FindFirstChild(player.TowerSlots.Slot5.Value) then
		GameMenuGUI.Slots.Slot5.Cost.Text = TowersFolder:FindFirstChild(player.TowerSlots.Slot5.Value).TowerValues.Price.Value.."$"
	end
	if TowersFolder:FindFirstChild(player.TowerSlots.Slot6.Value) then
		GameMenuGUI.Slots.Slot6.Cost.Text = TowersFolder:FindFirstChild(player.TowerSlots.Slot6.Value).TowerValues.Price.Value.."$"
	end
	
	for _, button in pairs(GameMenuGUI.Slots:GetChildren()) do		
		local ViewPortFrame = ReplicatedStorage.Images.ViewportFrames.Slots:FindFirstChild(player.TowerSlots[button.Name].Value)
		
		if ViewPortFrame then
			local newViewPortFrame = ViewPortFrame:Clone()
			newViewPortFrame.Parent = button
			local newAnimation = newViewPortFrame.WorldModel:FindFirstChildOfClass("Model").Humanoid:LoadAnimation(newViewPortFrame.WorldModel:FindFirstChildOfClass("Model").TowerAnimations.PlaceHolderTowerAnimation)
			newAnimation:Play()
		end
		
		button.MouseEnter:Connect(function()
			if roundDecimal(button.Size.X.Scale, 3) == 0.043 and roundDecimal(button.Size.Y.Scale, 3) == 0.093 then
				button:TweenSizeAndPosition(UDim2.new(0.048, 0, 0.104, 0), UDim2.new(button.Position.X.Scale - 0.002, 0, button.Position.Y.Scale - 0.009), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.1)

				for _, v in pairs(GameMenuGUI.Slots:GetChildren()) do
					if v.Name ~= button.Name then
						if roundDecimal(v.Size.X.Scale, 3) == 0.048 and roundDecimal(v.Size.Y.Scale, 3) == 0.104 then
							v:TweenSizeAndPosition(UDim2.new(0.043, 0, 0.093, 0), UDim2.new(v.Position.X.Scale + 0.002, 0, v.Position.Y.Scale + 0.009), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.1)
						end	
					end
				end
				playSound("rbxassetid://9119713951") 
			end
		end)

		button.MouseLeave:Connect(function()
			for _, v in pairs(GameMenuGUI.Slots:GetChildren()) do
				if roundDecimal(v.Size.X.Scale, 3) == 0.048 and roundDecimal(v.Size.Y.Scale, 3) == 0.104 then
					v:TweenSizeAndPosition(UDim2.new(0.043, 0, 0.093, 0), UDim2.new(v.Position.X.Scale + 0.002, 0, v.Position.Y.Scale + 0.009), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.1)
				end	
			end
		end)

		button.MouseButton1Up:Connect(function()
			towerToPlace = game.ReplicatedStorage.Towers:FindFirstChild(player.TowerSlots:FindFirstChild(button.Name).Value)
			setUpPlaceHolderTower() 

			for _, v in pairs(GameMenuGUI.Slots:GetChildren()) do
				if roundDecimal(v.Size.X.Scale, 3) == 0.048 and roundDecimal(v.Size.Y.Scale, 3) == 0.104 then
					v:TweenSizeAndPosition(UDim2.new(0.043, 0, 0.093, 0), UDim2.new(v.Position.X.Scale + 0.002, 0, v.Position.Y.Scale + 0.009), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.1)
				end	
			end
		end)
	end
end

local function placeTower()
	if canPlace == true then
		if #PlaceHolderFolder:GetChildren() >= 1 then
			if GameMenuGUI.WeaponsSelectionFrame.Visible == false then
				if player.leaderstats.Cash.Value >= towerToPlace.TowerValues.Price.Value then
					local PlaceHolderTower = PlaceHolderFolder:FindFirstChildWhichIsA("Model")
					
					GameMenuGUI.Instructions.Visible = false
					GameMenuGUI.WeaponsSelectionFrame.Visible = true
					GameMenuGUI.WeaponsSelectionFrame.Position = UDim2.new(0, mouse.X, 0, mouse.Y) 
					GameMenuGUI.WeaponsSelectionFrame:TweenSize(UDim2.new(0.081, 0, 0.53, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.1)
					currentlyUsingRay:Disconnect() 

					for i, weapons in pairs(ReplicatedStorage.Weapons:FindFirstChild(PlaceHolderTower.Name):GetChildren()) do
						local idleAnimation
						local templateClone = script.WeaponTemplate2:Clone()
						templateClone.Parent = GameMenuGUI.WeaponsSelectionFrame
						templateClone.Price.Text = weapons.Values.Price.Value.."$"
						templateClone.Position = UDim2.new(0.075, 0, 0.003 + (0.015 * (i - 1)), 0)
						
						local ViewPortFrame = ReplicatedStorage.Images.ViewportFrames.Slots:FindFirstChild(weapons.Name)
						
						local newViewPortFrame = ViewPortFrame:Clone()
						newViewPortFrame.Parent = templateClone

						templateClone.MouseButton1Up:Connect(function()
							if player.leaderstats.Cash.Value >= weapons.Values.Price.Value then
								if player.TowerSlots.TowerCount.Value < 36 then
									OnPlaceTower:FireServer(PlaceHolderTower.Name, CFrame.new(PlaceHolderTower.HumanoidRootPart.Position) * CFrame.Angles(0, math.rad(rotationAngle), 0), weapons)
									PlaceHolderTower:Destroy()
									towerToPlace = nil
									removeRestrictedAreas()
									playSound("rbxassetid://13865734018") 
									GameMenuGUI.WeaponsSelectionFrame.Visible = false
									GameMenuGUI.WeaponsSelectionFrame.Size = UDim2.new(0.018, 0, 0.246, 0) 
									GameMenuGUI.WeaponInfo.Visible = false
									GameMenuGUI.WeaponsSelectionFrame:ClearAllChildren() 
								else
									errorMessage("You cannot place more towers!")
								end
							else
								errorMessage("You cannot afford this!") 
							end
						end)

						templateClone.MouseEnter:Connect(function()
							if PlaceHolderTower and GameMenuGUI.WeaponsSelectionFrame.Visible == true then
								if GameMenuGUI.EnemyInfo.Visible == false and GameMenuGUI.TowerInfo.Visible == false then
									if inWeaponButton then
										inWeaponButton:Disconnect()
									end

									local newModel = weapons:Clone()
									local goal = {Size = Vector3.new(0.001, weapons.Values.Range.Value, weapons.Values.Range.Value)}
									local tween = TweenService:Create(PlaceHolderTower.RangePart, tweenInfo, goal)
									idleAnimation = PlaceHolderTower.Humanoid.Animator:LoadAnimation(weapons.Animations.IdleAnimation)
									idleAnimation.Priority = Enum.AnimationPriority.Action4
									PlaceHolderTower.HumanoidRootPart.WeaponJoint.Part1 = newModel.MainPart
									newModel.Parent = PlaceHolderTower
									placeholderTowerAnimation:Stop()
									idleAnimation:Play()

									GameMenuGUI.WeaponInfo.Visible = true
									PlaceHolderTower.RangePart.Transparency = 0.5
									tween:Play()
									GameMenuGUI.WeaponInfo.Position = UDim2.new(0, mouse.X, 0, mouse.Y)
									GameMenuGUI.WeaponInfo.WeaponName.Text = weapons.Name
									GameMenuGUI.WeaponInfo.AmountofSPA.Text = "SPA:"..weapons.Values.SPA.Value
									GameMenuGUI.WeaponInfo.AmountofRange.Text = "Range:"..weapons.Values.Range.Value
									GameMenuGUI.WeaponInfo.AmountofDamage.Text = "Damage:"..weapons.Values.Damage.Value

									inWeaponButton = RunService.RenderStepped:Connect(function()
										GameMenuGUI.WeaponInfo.Position = UDim2.new(0, mouse.X, 0, mouse.Y)
									end)
								end
							end
						end)

						templateClone.MouseLeave:Connect(function()
							if PlaceHolderTower and GameMenuGUI.WeaponsSelectionFrame.Visible == true then
								GameMenuGUI.WeaponInfo.Visible = false
								PlaceHolderTower.RangePart.Transparency = 1

								if idleAnimation then
									placeholderTowerAnimation:Play()
									idleAnimation:Stop()
								end

								if PlaceHolderTower:FindFirstChildWhichIsA("Model") then
									PlaceHolderTower:FindFirstChildWhichIsA("Model"):Destroy()
								end

								if inWeaponButton then
									inWeaponButton:Disconnect() 
								end
							end
						end)
					end
				else
					errorMessage("You cannot afford this!")
				end
			end
		end
	else
		if #PlaceHolderFolder:GetChildren() >= 1 then
			errorMessage("You cannot place that there!")
		end
	end
end

local function rotateTower()
	local PlaceHolderTower = PlaceHolderFolder:FindFirstChildWhichIsA("Model")
	if PlaceHolderTower then
		if rotationAngle > 360 then
			rotationAngle = 0
		end

		rotationAngle += 45
	end
end

local function deleteTower()
	if towerUpgradingQueue then
		UpgradeFrame.Visible = false
		
		if towerUpgradingQueue:FindFirstChild("RangePart") then
			towerUpgradingQueue.RangePart.Transparency = 1 
			towerUpgradingQueue.RangePart.Size = Vector3.new(0.001, 0.5, 0.5)
		end
		
		towerUpgradingQueue = nil
	end
	
	GameMenuGUI.Instructions.Visible = false
	GameMenuGUI.WeaponsSelectionFrame.Visible = false
	GameMenuGUI.WeaponsSelectionFrame.Size = UDim2.new(0.018, 0, 0.246, 0) 
	GameMenuGUI.WeaponInfo.Visible = false
	GameMenuGUI.WeaponsSelectionFrame:ClearAllChildren() 
	towerToPlace = nil
	PlaceHolderFolder:ClearAllChildren() 
	removeRestrictedAreas()
end

local function upgradeGUI()
	if #PlaceHolderFolder:GetChildren() == 0 then
		local raycastResult = castRay()
		if raycastResult and raycastResult.Instance then
			if (raycastResult.Instance.Parent:IsDescendantOf(workspace.Towers)) and (raycastResult.Instance.Name ~= "RangePart") then
				if raycastResult.Instance.Parent.TowerValues.Owner.Value == player then
					local Weapon = raycastResult.Instance.Parent:FindFirstChildWhichIsA("Model")
					
					local function updateViewPort(weaponTower)
						UpgradeFrame.TowerImage:ClearAllChildren()
						local ViewPortFrame = ReplicatedStorage.Images.ViewportFrames.Upgrade:FindFirstChild(raycastResult.Instance.Parent.Name)
						
						if ViewPortFrame then
							local newViewPortFrame = ViewPortFrame:Clone()
							local newWeapon = game.ReplicatedStorage.Weapons:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild(weaponTower):Clone()
							newViewPortFrame.Parent = UpgradeFrame.TowerImage
							newWeapon.Parent = newViewPortFrame.WorldModel:FindFirstChildOfClass("Model")
							newViewPortFrame.WorldModel:FindFirstChildOfClass("Model").HumanoidRootPart.WeaponJoint.Part1 = newWeapon.MainPart 
							
							local newAnimation = newViewPortFrame.WorldModel:FindFirstChildOfClass("Model").Humanoid:LoadAnimation(newWeapon.Animations.IdleAnimation) 
							newAnimation:Play()
						end
					end
					
					if towerUpgradingQueue then
						if towerUpgradingQueue:FindFirstChild("RangePart") then
							towerUpgradingQueue.RangePart.Size = Vector3.new(0.001, 0.5, 0.5)
						end
					end
					
					for _, towers in pairs(workspace.Towers:GetChildren()) do
						towers.RangePart.Transparency = 1
					end

					if currentlySelectingWeapon then
						currentlySelectingWeapon:Disconnect()
					end

					if currentlySelling then
						currentlySelling:Disconnect()
					end

					if currentlyUpgrading then
						currentlyUpgrading:Disconnect()
					end
					
					updateViewPort(Weapon.Name)
					UpgradeFrame.Visible = true
					UpgradeFrame.WeaponsFrame.Visible = false
					UpgradeFrame.WeaponsFrame:ClearAllChildren()
					towerUpgradingQueue = raycastResult.Instance.Parent 

					local function updateText() 
						if UpgradeFrame.Visible == true and towerUpgradingQueue == raycastResult.Instance.Parent then
							Weapon = raycastResult.Instance.Parent:FindFirstChildWhichIsA("Model")  
							local goal = {Size = Vector3.new(0.001, Weapon.Values.Range.Value, Weapon.Values.Range.Value)}
							local tween = TweenService:Create(	raycastResult.Instance.Parent.RangePart, tweenInfo, goal)
							raycastResult.Instance.Parent.RangePart.Transparency = 0.5 
							tween:Play() 
							UpgradeFrame.WeaponName.Text = "Weapon: "..Weapon.Name
							UpgradeFrame.TotalDamage.Text = "Total Damage: "..math.floor(raycastResult.Instance.Parent.TowerValues.TotalDamage.Value + 0.5)
							UpgradeFrame.TotalKills.Text = "Total Kills: "..raycastResult.Instance.Parent.TowerValues.TotalKills.Value
							UpgradeFrame.AmountofSPA.Text = "SPA: "..Weapon.Values.SPA.Value
							UpgradeFrame.AmountofDamage.Text = "Damage: "..Weapon.Values.Damage.Value
							UpgradeFrame.AmountofRange.Text = "Range: "..Weapon.Values.Range.Value
							UpgradeFrame.AmountofLevels.Text = "Level: "..raycastResult.Instance.Parent.TowerValues.UpgradeValue.Value
							UpgradeFrame.SellTower.Text = "Sell Tower: "..math.floor(raycastResult.Instance.Parent.TowerValues.Price.Value / 3 + 0.5).."$"
							UpgradeFrame.ChangePriority.Text = "Priority: "..raycastResult.Instance.Parent.TowerValues.CurrentPriority.Value
							UpgradeFrame.DownedTime.Text = "Downed Time Remaining: "..raycastResult.Instance.Parent.TowerValues.TimeStunned.Value.."s"

							if raycastResult.Instance.Parent.TowerValues.UpgradeValue.Value == "Veteran" then
								UpgradeFrame.UpgradeLevel.Text = "MAXED OUT"
								UpgradeFrame.UpgradeInfo.NextUpgrade.Text = "Veteran"
								UpgradeFrame.UpgradeInfo.Range.Text = "Range: "..Weapon.Values.Range.Value
							elseif raycastResult.Instance.Parent.TowerValues.UpgradeValue.Value == "Seasoned" then
								UpgradeFrame.UpgradeLevel.Text = "Upgrade Tower: "..ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Veteran").Price.Value.."$"
								UpgradeFrame.UpgradeInfo.NextUpgrade.Text = "Seasoned --> Veteran"
								UpgradeFrame.UpgradeInfo.Range.Text = "Range: "..Weapon.Values.Range.Value.." --> "..(Weapon.Values.Range.Value + ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Veteran").Range.Value)
								
								if ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Veteran"):FindFirstChild("canDetectHidden") then
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = "+ Hidden Detection"
								else
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = ""
								end
							elseif raycastResult.Instance.Parent.TowerValues.UpgradeValue.Value == "Battle-Tested" then
								UpgradeFrame.UpgradeLevel.Text = "Upgrade Tower: "..ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Seasoned").Price.Value.."$"
								UpgradeFrame.UpgradeInfo.NextUpgrade.Text = "Battle-Tested --> Seasoned"
								UpgradeFrame.UpgradeInfo.Range.Text = "Range: "..Weapon.Values.Range.Value.." --> "..(Weapon.Values.Range.Value + ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Seasoned").Range.Value)
								
								if ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Seasoned"):FindFirstChild("canDetectHidden") then
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = "+ Hidden Detection"
								else
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = ""
								end
							elseif raycastResult.Instance.Parent.TowerValues.UpgradeValue.Value == "Trained" then
								UpgradeFrame.UpgradeLevel.Text = "Upgrade Tower: "..ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Battle-Tested").Price.Value.."$"
								UpgradeFrame.UpgradeInfo.NextUpgrade.Text = "Trained --> Battle-Tested"
								UpgradeFrame.UpgradeInfo.Range.Text = "Range: "..Weapon.Values.Range.Value.." --> "..(Weapon.Values.Range.Value + ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Battle-Tested").Range.Value)
								if ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Battle-Tested"):FindFirstChild("canDetectHidden") then
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = "+ Hidden Detection"
								else
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = ""
								end
							elseif raycastResult.Instance.Parent.TowerValues.UpgradeValue.Value == "Cadet" then
								UpgradeFrame.UpgradeInfo.NextUpgrade.Text = "Cadet".. " --> ".."Trained"
								UpgradeFrame.UpgradeInfo.Range.Text = "Range: "..Weapon.Values.Range.Value.." --> "..(Weapon.Values.Range.Value + ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Trained").Range.Value)
								UpgradeFrame.UpgradeLevel.Text = "Upgrade Tower: "..ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Trained").Price.Value.."$"
								if ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Trained"):FindFirstChild("canDetectHidden") then
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = "+ Hidden Detection"
								else
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = ""
								end
							elseif raycastResult.Instance.Parent.TowerValues.UpgradeValue.Value == "Recruit" then
								UpgradeFrame.UpgradeInfo.NextUpgrade.Text = "Recruit".. " --> ".."Cadet"
								UpgradeFrame.UpgradeInfo.Range.Text = "Range: "..Weapon.Values.Range.Value.." --> "..(Weapon.Values.Range.Value + ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Cadet").Range.Value)
								UpgradeFrame.UpgradeLevel.Text = "Upgrade Tower: "..ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Cadet").Price.Value.."$"	
								if ReplicatedStorage.TowerUpgrades:FindFirstChild(raycastResult.Instance.Parent.Name):FindFirstChild("Cadet"):FindFirstChild("canDetectHidden") then
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = "+ Hidden Detection"
								else
									UpgradeFrame.UpgradeInfo.HiddenDetection.Text = ""
								end
							end
							
							if raycastResult.Instance.Parent.TowerValues.isStunned.Value == true then
								UpgradeFrame.ChangeWeapon.isStunned.Visible = true
								UpgradeFrame.SellTower.isStunned.Visible = true
								UpgradeFrame.DownedTime.Visible = true
							elseif raycastResult.Instance.Parent.TowerValues.isStunned.Value == false then 
								UpgradeFrame.ChangeWeapon.isStunned.Visible = false 
								UpgradeFrame.SellTower.isStunned.Visible = false
								UpgradeFrame.DownedTime.Visible = false 
							end
						else
							if raycastResult.Instance.Parent then
								raycastResult.Instance.Parent.RangePart.Transparency = 1 
							end
						end
					end

					updateText()
					
					raycastResult.Instance.Parent.TowerValues.TotalDamage:GetPropertyChangedSignal("Value"):Connect(updateText)
					raycastResult.Instance.Parent.TowerValues.TotalKills:GetPropertyChangedSignal("Value"):Connect(updateText)
					raycastResult.Instance.Parent.TowerValues.CurrentPriority:GetPropertyChangedSignal("Value"):Connect(updateText)
					raycastResult.Instance.Parent.TowerValues.isStunned:GetPropertyChangedSignal("Value"):Connect(updateText)
					raycastResult.Instance.Parent.TowerValues.TimeStunned:GetPropertyChangedSignal("Value"):Connect(updateText) 

					currentlyUpgrading = UpgradeFrame.UpgradeLevel.MouseButton1Up:Connect(function()
						if towerUpgradingQueue == raycastResult.Instance.Parent then
							if currentDebounce == false and towerUpgradingQueue == raycastResult.Instance.Parent then
								currentDebounce = true
								OnUpgradeTower:FireServer(raycastResult.Instance.Parent)
								updateText()
						
								if raycastResult.Instance.Parent.TowerValues.UpgradeValue.Value ~= "Veteran" then
									playSound("rbxassetid://13865734018") 
								end
								
								wait(0.1)
								currentDebounce = false
							end
						end
					end)
					
					UpgradeFrame.UpgradeLevel.MouseEnter:Connect(function()
						UpgradeFrame.UpgradeInfo.Visible = true
					end)
					
					UpgradeFrame.UpgradeLevel.MouseLeave:Connect(function()
						UpgradeFrame.UpgradeInfo.Visible = false
					end)
					
					UpgradeFrame.ChangePriority.MouseButton1Up:Connect(function()
						OnChangePriority:FireServer(raycastResult.Instance.Parent)
						updateText()
					end)
					
					currentlySelling = UpgradeFrame.SellTower.MouseButton1Up:Connect(function()
						if towerUpgradingQueue.TowerValues.isStunned.Value == false then
							if towerUpgradingQueue == raycastResult.Instance.Parent then
								if currentDebounce == false and towerUpgradingQueue == raycastResult.Instance.Parent then 
									currentDebounce = true
									OnSellTower:FireServer(raycastResult.Instance.Parent)
									playSound("rbxassetid://9119713951") 
									UpgradeFrame.Visible = false 
									wait(0.1)
									currentDebounce = false
								end
							end
						end
					end)

					currentlySelectingWeapon = UpgradeFrame.ChangeWeapon.MouseButton1Up:Connect(function()
						if towerUpgradingQueue.TowerValues.isStunned.Value == false then
							if towerUpgradingQueue == raycastResult.Instance.Parent then
								if UpgradeFrame.WeaponsFrame.Visible == false then 
									UpgradeFrame.WeaponsFrame.Visible = true

									for i, weapons in pairs(ReplicatedStorage.Weapons:FindFirstChild(raycastResult.Instance.Parent.Name):GetChildren()) do
										local templateClone = script.WeaponTemplate:Clone()
										templateClone.Parent = UpgradeFrame.WeaponsFrame

										templateClone.Price.Text = weapons.Values.Price.Value.."$"
										templateClone.Position = UDim2.new(0.075, 0, 0.003 + (0.025 * (i - 1)), 0)
										
										local ViewPortFrame = ReplicatedStorage.Images.ViewportFrames.Slots:FindFirstChild(weapons.Name)
										local newViewPortFrame = ViewPortFrame:Clone()
										newViewPortFrame.Parent = templateClone 
										
										if towerUpgradingQueue:FindFirstChildOfClass("Model").Name == weapons.Name then
											templateClone.BackgroundColor3 = Color3.new(0.333333, 0, 0)
											templateClone.Equipped.Visible = true
											newViewPortFrame.ZIndex = 0
										end
										
										templateClone.MouseButton1Up:Connect(function()
											if player.leaderstats.Cash.Value >= weapons.Values.Price.Value then
												if towerUpgradingQueue:FindFirstChildOfClass("Model").Name ~= weapons.Name then
													OnChangeWeapon:FireServer(towerUpgradingQueue, weapons)
													UpgradeFrame.WeaponsFrame.Visible = false
													GameMenuGUI.WeaponInfo.Visible = false
													UpgradeFrame.WeaponsFrame:ClearAllChildren()
													UpgradeFrame.WeaponName.Text = "Weapon: "..weapons.Name 
													updateText() 
													updateViewPort(weapons.Name) 
													playSound("rbxassetid://13865734018") 
													wait(0.1)
												end
											end
										end)

										templateClone.MouseEnter:Connect(function()
											if GameMenuGUI.EnemyInfo.Visible == false and GameMenuGUI.TowerInfo.Visible == false then
												if inWeaponButton then
													inWeaponButton:Disconnect()
												end
												
												GameMenuGUI.WeaponInfo.Visible = true
												GameMenuGUI.WeaponInfo.WeaponName.Text = weapons.Name
												GameMenuGUI.WeaponInfo.AmountofSPA.Text = "SPA:"..weapons.Values.SPA.Value
												GameMenuGUI.WeaponInfo.AmountofRange.Text = "Range:"..weapons.Values.Range.Value
												GameMenuGUI.WeaponInfo.AmountofDamage.Text = "Damage:"..weapons.Values.Damage.Value
												
												inWeaponButton = RunService.RenderStepped:Connect(function()
													GameMenuGUI.WeaponInfo.Position = UDim2.new(0, mouse.X, 0, mouse.Y)
												end)
											end
										end)

										templateClone.MouseLeave:Connect(function()
											GameMenuGUI.WeaponInfo.Visible = false
										end)
									end
								else
									UpgradeFrame.WeaponsFrame.Visible = false
									UpgradeFrame.WeaponsFrame:ClearAllChildren()
								end
							end
						end
					end)
				end
			end
		end
	end
end

local function endofRound(result)
	GameMenuGUI.Slots.Slot1.Visible = false
	GameMenuGUI.Slots.Slot2.Visible = false
	GameMenuGUI.Slots.Slot3.Visible = false
	GameMenuGUI.Slots.Slot4.Visible = false
	GameMenuGUI.Slots.Slot5.Visible = false
	GameMenuGUI.Slots.Slot6.Visible = false
	GameMenuGUI.TowerCount.Visible = false
	GameMenuGUI.Money.Visible = false
	GameMenuGUI.HealthBackgroundBar.Visible = false
	GameMenuGUI.Waves.Visible = false
	GameMenuGUI.TowerInfo.Visible = false
	GameMenuGUI.EnemyInfo.Visible = false
	GameMenuGUI.WeaponInfo.Visible = false

	if result == "Won" then
		GameMenuGUI.RoundResult.Text = "WE WON"
		GameMenuGUI.RoundResult.Info.Text = "We successfully defended the objectives"
	elseif result == "Lost" then
		GameMenuGUI.RoundResult.Text = "WE LOST"
		GameMenuGUI.RoundResult.Info.Text = "We failed to defend the objectives"
	end
	
	GameMenuGUI.RoundResult.Visible = true
	GameMenuGUI.RoundResult:TweenSizeAndPosition(UDim2.new(0.183, 0, 0.098, 0), UDim2.new(0.408, 0, 0.213, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 5)
	CurrentMap.EndofRoundSound:Play() 
	wait(1)
	GameMenuGUI.RoundResult.Info.Visible = true
	GameMenuGUI.RoundResult.Info:TweenPosition(UDim2.new(-0.331, 0 , 0.998, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Sine)
	CurrentMap.EndofRoundSound:Play() 
	wait(4)
	camera.CameraType = Enum.CameraType.Scriptable
	local tween = TweenService:Create(camera, tweenInfo2, {CFrame = CurrentMap.Camera1.CFrame})
	CurrentMap.MapParts.EndPart.Billboard.Enabled = false
	tween:Play()
	for i = 0, 1, 0.1 do 
		GameMenuGUI.RoundResult.TextTransparency = i GameMenuGUI.RoundResult.Info.TextTransparency = i 
		wait(0.1)
	end
	wait(4)
	local point, isInBounds = camera:WorldToScreenPoint(CurrentMap.MapParts.EndPart.Position)
	GameMenuGUI.ImageLabel.Visible = true
	GameMenuGUI.ImageLabel.Position = UDim2.new(0, point.X, 0, point.Y)
	wait(2)
	if result == "Lost" then 
		GameMenuGUI.ImageLabel.ImageColor3 = Color3.new(0.258824, 0.258824, 0.258824)
		GameMenuGUI.ImageLabel.BorderColor3 = Color3.new(0.666667, 0, 0) 
	end
	wait(5)
	player:Kick("lol you used testing gun or you suck at the game")
end 

UserInputService.InputBegan:Connect(function(input, gameprocessed)
	if transferMoneyMenuOpen == false then
		repeat wait() until player:FindFirstChild("TowerSlots")
		if (input.KeyCode == Enum.KeyCode.One) or (input.KeyCode == Enum.KeyCode.Two) or (input.KeyCode == Enum.KeyCode.Three) or (input.KeyCode == Enum.KeyCode.Four) or (input.KeyCode == Enum.KeyCode.Five) or (input.KeyCode == Enum.KeyCode.Six) then 
			if currentlyUsingRay then
				PlaceHolderFolder:ClearAllChildren()
				currentlyUsingRay:Disconnect()
			end
			
			if towerToPlace then
				deleteTower()
			end
			
			if input.KeyCode == Enum.KeyCode.One then
				towerToPlace = game.ReplicatedStorage.Towers:FindFirstChild(player.TowerSlots.Slot1.Value)
			elseif input.KeyCode == Enum.KeyCode.Two then
				towerToPlace = game.ReplicatedStorage.Towers:FindFirstChild(player.TowerSlots.Slot2.Value)
			elseif input.KeyCode == Enum.KeyCode.Three then
				towerToPlace = game.ReplicatedStorage.Towers:FindFirstChild(player.TowerSlots.Slot3.Value)
			elseif input.KeyCode == Enum.KeyCode.Four then
				towerToPlace = game.ReplicatedStorage.Towers:FindFirstChild(player.TowerSlots.Slot4.Value)
			elseif input.KeyCode == Enum.KeyCode.Five then
				towerToPlace = game.ReplicatedStorage.Towers:FindFirstChild(player.TowerSlots.Slot5.Value) 
			elseif input.KeyCode == Enum.KeyCode.Six then
				towerToPlace = game.ReplicatedStorage.Towers:FindFirstChild(player.TowerSlots.Slot6.Value) 
			end
			
			if towerToPlace then
				setUpPlaceHolderTower() 
				UpgradeFrame.Visible = false
			end 
		elseif input.KeyCode == Enum.KeyCode.R then
			rotateTower()
		elseif input.KeyCode == Enum.KeyCode.X then
			deleteTower()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			placeTower()
			upgradeGUI()
		end
	end 
end)

GameMenuGUI.TransferMoney.OpenButton.MouseButton1Up:Connect(openclosetransferMoney)
GameMenuGUI.TransferMoney.OpenPlayersButton.MouseButton1Up:Connect(openPlayerList)
GameMenuGUI.TransferMoney.SendButton.MouseButton1Up:Connect(transferMoney)
OnDestructionEvent.OnClientEvent:Connect(DestructionEvent)
RunService.RenderStepped:Connect(setGUIInfo)
RunService.RenderStepped:Connect(changeStats)
CurrentMap.MapParts.EndPart.HP.Changed:Connect(changeHealth)
OnEndOfRound.OnClientEvent:Connect(endofRound)
workspace.WorldValues.CurrentWave.Changed:Connect(changeAmountOfWaves)
workspace.Enemies.ChildAdded:Connect(changeAmountofEnemies)
workspace.Enemies.ChildRemoved:Connect(changeAmountofEnemies) 

repeat wait() until player.PlayerGui:FindFirstChild("GameMenu")
setUpSlots()

repeat wait() GameMenuGUI.RoundStarting.Visible = true GameMenuGUI.RoundStarting.Text = "Round Starting: "..tostring(workspace.WorldValues.TimeRemainingUntil.Value) until workspace.WorldValues.TimeRemainingUntil.Value <= 0  
startingGame() 