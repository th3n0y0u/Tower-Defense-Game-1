local tower = {}
local TowersFolder = game.ReplicatedStorage:WaitForChild("Towers")
local TowerUpgradesFolder = game.ReplicatedStorage:WaitForChild("TowerUpgrades")

function tower.Spawn(player, name, cframe, weapon)
	if player.TowerSlots.TowerCount.Value < game.ServerScriptService.GameEngines.ServerHandler.TowerCap.Value then
		local towerExists = TowersFolder:FindFirstChild(name)
		local weaponExists = game.ReplicatedStorage.Weapons:FindFirstChild(name):FindFirstChild(weapon.Name)
		
		if towerExists and weaponExists then
			if player.leaderstats.Cash.Value >= (towerExists.TowerValues.Price.Value + weaponExists.Values.Price.Value) then
				local newTower = towerExists:Clone()
				local newWeapon = weaponExists:Clone()
				
				newTower.HumanoidRootPart.CFrame = cframe
				newTower.TowerValues.Owner.Value = player
				newTower.HumanoidRootPart.WeaponJoint.Part1 = newWeapon.MainPart
				newTower.TowerValues.Price.Value += weaponExists.Values.Price.Value
				newWeapon.Parent = newTower
				newTower.Parent = workspace.Towers
				
				player.leaderstats.Cash.Value -= (towerExists.TowerValues.Price.Value + weaponExists.Values.Price.Value)
				player.TowerSlots.TowerCount.Value += 1
			end
		end
	end
end

function tower.Sell(player, object)
	if player and object then
		if object.TowerValues.isStunned.Value == false then
			if object.TowerValues.Owner.Value == player then
				player.leaderstats.Cash.Value += (object.TowerValues.Price.Value / 3)
				player.TowerSlots.TowerCount.Value -= 1
				object:Destroy()
				workspace.TemporaryItems:ClearAllChildren()
			end
		end
	end
end

function tower.Upgrade(player, object)
	if player and object then
		if object.TowerValues.Owner.Value == player then
			local UpgradeValue = object.TowerValues.UpgradeValue
			local ObjectUpgradeFolder = TowerUpgradesFolder:FindFirstChild(object.Name)
			local Weapon = object:FindFirstChildWhichIsA("Model")
			
			if ObjectUpgradeFolder and Weapon then
				if UpgradeValue.Value == "Recruit" then
					if player.leaderstats.Cash.Value >= ObjectUpgradeFolder.Cadet.Price.Value then
						object.Humanoid.Health = ObjectUpgradeFolder.Cadet.Health.Value
						object.Humanoid.MaxHealth = ObjectUpgradeFolder.Cadet.Health.Value
						UpgradeValue.Value = "Cadet"
						Weapon.Values.Range.Value += ObjectUpgradeFolder.Cadet.Range.Value 
						player.leaderstats.Cash.Value -= ObjectUpgradeFolder.Cadet.Price.Value
						object.TowerValues.Price.Value += ObjectUpgradeFolder.Cadet.Price.Value
						
						if ObjectUpgradeFolder.Cadet:FindFirstChild("canDetectHidden") then
							local newValue = Instance.new("BoolValue")
							newValue.Name = "canDetectHidden"
							newValue.Parent = object.TowerValues
						end
					end
				elseif UpgradeValue.Value == "Cadet" then
					if player.leaderstats.Cash.Value >= ObjectUpgradeFolder.Trained.Price.Value then
						object.Humanoid.Health = ObjectUpgradeFolder.Trained.Health.Value
						object.Humanoid.MaxHealth = ObjectUpgradeFolder.Trained.Health.Value
						UpgradeValue.Value = "Trained"
						Weapon.Values.Range.Value += ObjectUpgradeFolder.Trained.Range.Value
						player.leaderstats.Cash.Value -= ObjectUpgradeFolder.Trained.Price.Value
						object.TowerValues.Price.Value += ObjectUpgradeFolder.Trained.Price.Value
						
						if ObjectUpgradeFolder.Trained:FindFirstChild("canDetectHidden") then
							local newValue = Instance.new("BoolValue")
							newValue.Name = "canDetectHidden"
							newValue.Parent = object.TowerValues
						end
					end
				elseif UpgradeValue.Value == "Trained" then
					if player.leaderstats.Cash.Value >= ObjectUpgradeFolder["Battle-Tested"].Price.Value then
						object.Humanoid.Health = ObjectUpgradeFolder["Battle-Tested"].Health.Value
						object.Humanoid.MaxHealth = ObjectUpgradeFolder["Battle-Tested"].Health.Value
						UpgradeValue.Value = "Battle-Tested"
						Weapon.Values.Range.Value += ObjectUpgradeFolder["Battle-Tested"].Range.Value
						player.leaderstats.Cash.Value -= ObjectUpgradeFolder["Battle-Tested"].Price.Value
						object.TowerValues.Price.Value += ObjectUpgradeFolder["Battle-Tested"].Price.Value
						
						if ObjectUpgradeFolder["Battle-Tested"]:FindFirstChild("canDetectHidden") then
							local newValue = Instance.new("BoolValue")
							newValue.Name = "canDetectHidden"
							newValue.Parent = object.TowerValues
						end
					end
				elseif UpgradeValue.Value == "Battle-Tested" then
					if player.leaderstats.Cash.Value >= ObjectUpgradeFolder.Seasoned.Price.Value then
						object.Humanoid.Health = ObjectUpgradeFolder.Seasoned.Health.Value
						object.Humanoid.MaxHealth = ObjectUpgradeFolder.Seasoned.Health.Value
						UpgradeValue.Value = "Seasoned"
						Weapon.Values.Range.Value += ObjectUpgradeFolder.Seasoned.Range.Value
						player.leaderstats.Cash.Value -= ObjectUpgradeFolder.Seasoned.Price.Value
						object.TowerValues.Price.Value += ObjectUpgradeFolder.Seasoned.Price.Value
						
						if ObjectUpgradeFolder.Seasoned:FindFirstChild("canDetectHidden") then
							local newValue = Instance.new("BoolValue")
							newValue.Name = "canDetectHidden"
							newValue.Parent = object.TowerValues
						end
					end
				elseif UpgradeValue.Value == "Seasoned" then
					if player.leaderstats.Cash.Value >= ObjectUpgradeFolder.Veteran.Price.Value then
						object.Humanoid.Health = ObjectUpgradeFolder.Veteran.Health.Value
						object.Humanoid.MaxHealth = ObjectUpgradeFolder.Veteran.Health.Value
						UpgradeValue.Value = "Veteran"
						Weapon.Values.Range.Value += ObjectUpgradeFolder.Veteran.Range.Value
						player.leaderstats.Cash.Value -= ObjectUpgradeFolder.Veteran.Price.Value
						object.TowerValues.Price.Value += ObjectUpgradeFolder.Veteran.Price.Value
						
						if ObjectUpgradeFolder.Veteran:FindFirstChild("canDetectHidden") then
							local newValue = Instance.new("BoolValue")
							newValue.Name = "canDetectHidden"
							newValue.Parent = object.TowerValues
						end 
					end
				end
			end
		end
	end
end

function tower.ChangeWeapon(player, object, weapon)
	if object.TowerValues.isStunned.Value == false then
		if object.TowerValues.Owner.Value == player then
			local weaponExists = game.ReplicatedStorage.Weapons:FindFirstChild(object.Name):FindFirstChild(weapon.Name)
			
			if weaponExists then
				if object:FindFirstChildWhichIsA("Model") then
					if player.leaderstats.Cash.Value >= weaponExists.Values.Price.Value then
						if weaponExists.Name ~= object:FindFirstChildWhichIsA("Model").Name then
							local newWeapon = weaponExists:Clone()
							newWeapon.Parent = object
							newWeapon.Values.Range.Value += TowerUpgradesFolder:FindFirstChild(object.Name):FindFirstChild(object.TowerValues.UpgradeValue.Value).Range.Value
							object.HumanoidRootPart.WeaponJoint.Part1 = newWeapon.MainPart 
							object:FindFirstChildWhichIsA("Model"):Destroy() 
							player.leaderstats.Cash.Value -= weaponExists.Values.Price.Value
							object.TowerValues.Price.Value += weaponExists.Values.Price.Value 
						end
					end
				end
			end
		end
	end
end

function tower.changePriority(player, object)
	if object and player then
		if object.TowerValues.Owner.Value == player then
			if object.TowerValues.CurrentPriority.Value == "Closest" then
				object.TowerValues.CurrentPriority.Value = "Farthest"
			elseif object.TowerValues.CurrentPriority.Value == "Farthest" then
				object.TowerValues.CurrentPriority.Value = "Strongest"
			elseif object.TowerValues.CurrentPriority.Value == "Strongest" then
				object.TowerValues.CurrentPriority.Value = "Weakest"
			elseif object.TowerValues.CurrentPriority.Value == "Weakest" then
				object.TowerValues.CurrentPriority.Value = "Closest"
			end
		end
	end
end

return tower
