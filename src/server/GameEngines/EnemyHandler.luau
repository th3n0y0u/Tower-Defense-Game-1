local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EnemiesFolder = ReplicatedStorage:WaitForChild("Enemies")
local map = workspace:WaitForChild("CurrentMap"):FindFirstChildWhichIsA("Folder")
local enemy = {}

function enemy.Spawn(name, quantity, spawnPart)
	local enemyExists = EnemiesFolder:FindFirstChild(name)
	
	if enemyExists then
		for i = 1, quantity do
			local newEnemy = enemyExists:Clone()
			
			newEnemy.HumanoidRootPart.CFrame = spawnPart.CFrame
			newEnemy.Humanoid.MaxHealth *= #game.Players:GetPlayers()
			newEnemy.Humanoid.Health *= #game.Players:GetPlayers() 
			newEnemy.Parent = workspace.Enemies
			
			for _, part in pairs(newEnemy:GetChildren()) do
				if part:IsA("Part") then
					part:SetNetworkOwner(nil) 
				end
			end

			wait(0.25)
		end
	else
		warn("stop hacking")
	end
end

return enemy