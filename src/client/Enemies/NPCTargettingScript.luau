local NPC = script.Parent
local Humanoid = NPC.Humanoid
local Animator = Humanoid:FindFirstChildOfClass("Animator")
local AnimationsFolder = NPC:WaitForChild("Animations")
local ValuesFolder = NPC:WaitForChild("Values")

local Damage = ValuesFolder:WaitForChild("Damage")
local SPA = ValuesFolder:WaitForChild("SPA")

local PathfindingService = game:GetService("PathfindingService")
local EndPart = workspace.CurrentMap:FindFirstChildWhichIsA("Folder").MapParts:WaitForChild("EndPart")
local HumanoidRootPart = NPC:WaitForChild("HumanoidRootPart")

local loadedAnimations = {
	Animator:LoadAnimation(AnimationsFolder.WalkAnimation),
	Animator:LoadAnimation(AnimationsFolder.DeathAnimation),
	Animator:LoadAnimation(AnimationsFolder.AttackAnimation)
}

local path = PathfindingService:CreatePath(
	{
		AgentRadius = 3;
		AgentCanJump = false;
		WaypointSpacing = 8;
	}
)

local function deathOfEnemy()
	if NPC.LastHit.Value then
		NPC.LastHit.Value.TowerValues.TotalKills.Value += 1
	end
	
	NPC["Balloon Ninja"]:Destroy()
	loadedAnimations[1]:Stop()
	loadedAnimations[3]:Stop()
	loadedAnimations[2].Priority = Enum.AnimationPriority.Action
	HumanoidRootPart.Anchored = true
	loadedAnimations[2]:Play()
	wait(loadedAnimations[2].Length - 0.1)
	loadedAnimations[2]:AdjustSpeed(0)
	wait(2)
	NPC:Destroy()
end

local function attack()
	loadedAnimations[3]:Play()
	wait(loadedAnimations[3].Length)
	loadedAnimations[3]:Stop()
	--wait animation 
	EndPart.HP.Value -= Damage.Value
end

Humanoid.Died:Connect(deathOfEnemy)

local success, errormessage = pcall(function()
	path:ComputeAsync(HumanoidRootPart.Position, EndPart.Position)
end)

if success then
	local Waypoints = path:GetWaypoints()
	loadedAnimations[1].Priority = Enum.AnimationPriority.Idle
	loadedAnimations[1]:Play()
	
	for i, waypoint in pairs(Waypoints) do
		Humanoid:MoveTo(waypoint.Position)
		Humanoid.MoveToFinished:Wait()
	end
	
	while wait(SPA.Value) do 
		if Humanoid.Health > 0 then
			if (EndPart.Position - NPC.HumanoidRootPart.Position).Magnitude < 2.5 then
				loadedAnimations[3].Priority = Enum.AnimationPriority.Action
				attack() 
			end
		end
	end
else
	warn(errormessage)
end 
