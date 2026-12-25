-- (work in progress: pictures of worn things, changes nothing)
local Http = game:GetService("HttpService")
local BASE = "http://localhost:8766/Studio/"
return function(t)
	local function load(path)
		local m = Instance.new("ModuleScript")
		m.Source = Http:GetAsync(BASE .. path, true)
		return require(m)
	end
	local Make = load("Tools/MakeSpots.luau")(game:GetService("ServerStorage").MapBuilder)
	local Items = require(game:GetService("ServerStorage").MapBuilder.Collection)
	local Draw = load("Export/spots/draw.luau")
	local Spots = require(game:GetService("ReplicatedStorage").Game.Spots)
	local V = Vector3.new
	local TURN = CFrame.Angles(0, math.pi, 0)

	------------------------------------------------ the wear as it would be in Models
	local function piece(parent, cf, size, color, shape)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Color, p.Shape, p.Size, p.CFrame = color, shape or Enum.PartType.Block, size, cf
		p.Parent = parent
		return p
	end
	local LIGHT, DARK = Color3.fromRGB(238, 234, 224), Color3.fromRGB(70, 66, 70)
	local MUD, EARTH = Color3.fromRGB(84, 56, 32), Color3.fromRGB(140, 104, 64)
	local function wear(model, id, kind, seed, r, long, wide, three)
		if kind == "clean" then return end
		local at, u, rng = model:GetPivot(), model:GetAttribute("Unit"), Random.new(seed or 1)
		if kind == "scratched" then
			for k, s in Spots.skin(id, seed, three and 5 or 7) do
				local cf = CFrame.lookAlong(at * (s[1] * u), at:VectorToWorldSpace(s[2])) * CFrame.Angles(0, 0, rng:NextNumber(0.4, 1.1) * (rng:NextNumber() < 0.5 and 1 or -1))
				for i = three and -1 or 0, three and k == 5 and 0 or 1 do
					piece(model, cf * CFrame.new(i * wide * 2.2 * r, rng:NextNumber(-0.2, 0.2) * long * r, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.12, 0.12)), V(wide * r, rng:NextNumber(0.7, 1) * long * r, 0.012 * r), i == 0 and DARK or LIGHT)
				end
			end
		else
			for i, s in Spots.skin(id, seed, 10) do
				local cf = CFrame.lookAlong(at * (s[1] * u), at:VectorToWorldSpace(s[2]))
				local d = rng:NextNumber(0.5, 1) * long * r
				piece(model, cf * CFrame.Angles(0, math.pi / 2, 0), V(0.01 * r, d, d), MUD, Enum.PartType.Cylinder)
				if i <= 4 then
					local a = rng:NextNumber(0, 6.28)
					piece(model, cf * CFrame.new(math.cos(a) * d * 0.5, math.sin(a) * d * 0.5, 0) * CFrame.Angles(0, math.pi / 2, 0), V(0.014 * r, d * 0.5, d * 0.5), EARTH, Enum.PartType.Cylinder)
				end
			end
		end
	end

	------------------------------------------------ pictures
	local function tris(d, p) -- draws a part of the wear. The picture has its front at +Z
		local cf, s = TURN * p.CFrame, p.Size / 2
		local c = math.floor(p.Color.R * 255) * 65536 + math.floor(p.Color.G * 255) * 256 + math.floor(p.Color.B * 255)
		local eye = d.focus + d.out * d.far
		local function face(list, n)
			local m = cf:VectorToWorldSpace(n)
			if m:Dot(eye - cf * list[1]) <= 0 then return end
			local k = 0.55 + 0.45 * math.max(0, m:Dot(V(-0.35, 0.62, 0.7).Unit)) + 0.1 * m:Dot(d.out)
			local q = math.min(255, math.floor((c // 65536) * k)) * 65536 + math.min(255, math.floor((c // 256 % 256) * k)) * 256 + math.min(255, math.floor((c % 256) * k))
			for i = 2, #list - 1 do d:tri(cf * list[1], cf * list[i], cf * list[i + 1], q) end
		end
		if p.Shape == Enum.PartType.Cylinder then
			for _, x in { -s.X, s.X } do
				local ring = {}
				for i = 0, 15 do local a = math.pi * i / 8; table.insert(ring, V(x, math.cos(a) * s.Y, math.sin(a) * s.Z)) end
				face(ring, V(x > 0 and 1 or -1, 0, 0))
			end
		else
			for _, z in { -s.Z, s.Z } do face({ V(-s.X, -s.Y, z), V(s.X, -s.Y, z), V(s.X, s.Y, z), V(-s.X, s.Y, z) }, V(0, 0, z > 0 and 1 or -1)) end
			for _, x in { -s.X, s.X } do face({ V(x, -s.Y, -s.Z), V(x, s.Y, -s.Z), V(x, s.Y, s.Z), V(x, -s.Y, s.Z) }, V(x > 0 and 1 or -1, 0, 0)) end
		end
	end
	local W, H = 165, 165
	for _, id in { "boltbot", "rubaduck" } do
		local it = Make.read(id, nil, {})
		local yaw = Items.info[id].yaw or 0
		for _, q in { { "scratched", 11, 0.13, 0.02, true }, { "scratched", 12, 0.15, 0.022, true }, { "scratched", 11, 0.15, 0.024, false }, { "dirty", 12, 0.15 } } do for _, near in { false, true } do
			q[6] = near
			local model = Instance.new("Model")
			model:SetAttribute("Unit", 1)
			wear(model, id, q[1], q[2], it.radius, q[3], q[4], q[5])
			local s = q[6] and Spots.skin(id, q[2], 1)[1]
			local d = s and Draw.new(W, H, TURN * s[2] + V(0.25, 0.25, 0), TURN * s[1], 0.62 * it.radius, 30) or Draw.new(W, H, Make.aim(-yaw, 15), it.mid, 1.9 * it.radius, 70)
			d:item(it)
			for _, p in model:GetChildren() do tris(d, p) end
			t.log("PIC " .. id .. "_" .. q[1] .. (q[2] or "") .. " " .. string.gsub(d:text(), "\n", " "))
			model:Destroy()
			t.breathe()
		end end
		it = nil
	end
end
