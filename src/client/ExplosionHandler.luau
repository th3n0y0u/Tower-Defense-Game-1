Debris = game:GetService("Debris")

function Particalize(Explosion)
	Explosion.Visible = false
	
	local TypeOfExplosion
	local Part = Instance.new("Part")
	Part.Name = "ExplosionParticle"
	Part.Transparency = 1
	Part.Size = Vector3.new(.2,.2,.2)
	Part.Anchored = true
	Part.CastShadow = false
	Part.CanCollide = false
	Part.CanTouch = false
	Part.Locked = true
	Part.CFrame = CFrame.new(Explosion.Position)
	Part.Parent = game.Workspace
	
	if Explosion.Name == "ArtilleryExplosion" then
		TypeOfExplosion = script.ArtilleryExplosion:GetChildren()
	elseif Explosion.Name == "Explosion" then 
		TypeOfExplosion = script.Explosion:GetChildren()
	end
	
	for i, particle in pairs(TypeOfExplosion) do
		if particle.className == "ParticleEmitter" then
			local count = 1
			local Particle = particle:Clone()
			
			Particle.Parent = Part
			
			if Particle:FindFirstChild("EmitCount") then
				count = Particle.EmitCount.Value
			end
			
			delay(0.01,function()
				Particle:Emit(count)
				Debris:AddItem(Particle,Particle.Lifetime.Max)
			end)
		end
	end
	
	Debris:AddItem(Part, 10)
end

game.Workspace.TemporaryItems.ChildAdded:Connect(function(Explosion) 
	if Explosion.ClassName == "Explosion" and Explosion.Visible == true then
		Particalize(Explosion)
	end
end)