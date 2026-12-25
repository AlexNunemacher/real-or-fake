-- (work in progress: pictures of worn things, changes nothing)
local Http = game:GetService("HttpService")
local BASE = "http://localhost:8766/Studio/"
return function(t)
	local function load(path)
		local m = Instance.new("ModuleScript")
		m.Source = Http:GetAsync(BASE .. path, true)
		return require(m)
	end
	local Items = require(game:GetService("ServerStorage").MapBuilder.Collection)
	local Make = load("Tools/MakeSpots.luau")(game:GetService("ServerStorage").MapBuilder)
	local Draw = load("Export/spots/draw.luau")
	local Spots = require(game:GetService("ReplicatedStorage").Game.Spots)
	local V = Vector3.new
	local TURN = CFrame.Angles(0, math.pi, 0)
	local function piece(parent, cf, size, color, shape)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Color, p.Shape, p.Size, p.CFrame = color, shape or Enum.PartType.Block, size, cf
		p.Parent = parent
		return p
	end
	local LIGHT, DARK = Color3.fromRGB(240, 236, 226), Color3.fromRGB(60, 56, 60)
	local MUD, EARTH = Color3.fromRGB(84, 56, 32), Color3.fromRGB(126, 92, 56)
	local LINE, SPOT = 0.12, 0.12
	local function wear(model, id, kind, seed, r, q)
		if kind == "eyes" then
			local it, d = q.it, q.d
			local head
			for i, l in it.limbs do if l.name == "Head" then head = i end end
			local joint = it.limbs[head].joint
			local to = joint * CFrame.new(0, q.up, q.out) * CFrame.Angles(0, math.rad(35), 0) * joint:Inverse()
			local function shade(a, b, c, col)
				local n = (b - a):Cross(c - a).Unit
				if n:Dot(d.focus + d.out * d.far - a) <= 0 then return end
				local k = 0.55 + 0.45 * math.max(0, n:Dot(V(-0.35, 0.62, 0.7).Unit)) + 0.1 * n:Dot(d.out)
				d:tri(a, b, c, math.min(255, math.floor((col // 65536) * k)) * 65536 + math.min(255, math.floor((col // 256 % 256) * k)) * 256 + math.min(255, math.floor((col % 256) * k)))
			end
			local function vec(x) return V(x.X or x.x, x.Y or x.y, x.Z or x.z) end
			for _, p in it.parts do
				if p.limb == head and (p.name == "dome" or p.name == "egg") and joint:PointToObjectSpace(vec(it.A[p.first])).X < 0 and math.abs(joint:PointToObjectSpace(vec(it.A[p.first])).Y - 2.7) < 0.7 then
					t.log("copied", p.name)
					for j = p.first, p.last do shade(to * vec(it.A[j]), to * vec(it.B[j]), to * vec(it.C[j]), it.col[j]) end
				end
			end
			local eye = to * joint * CFrame.new(0, 2.62, 0) * CFrame.Angles(0, math.rad(-35), 0) * CFrame.new(0, 0, 2.07)
			piece(model, TURN * eye * CFrame.new(0, 0, -0.09) * CFrame.Angles(0, math.pi / 2, 0), V(0.34, 1.48, 1.48), Color3.fromRGB(168, 164, 157), Enum.PartType.Cylinder)
			return
		end
		local at, u, rng = model:GetPivot(), model:GetAttribute("Unit"), Random.new(seed)
		local scratched = kind == "scratched"
		local places = Spots.skin(id, seed, scratched and 5 or 14)
		for i, s in places do places[i] = CFrame.lookAlong(at * (s[1] * u), at:VectorToWorldSpace(s[2])) * CFrame.Angles(0, 0, rng:NextNumber(-1, 1)) end
		for i = 0, 13 do
			local cf = places[i % #places + 1]
			if not cf then break end
			if scratched then
				local nr = i // #places
				cf *= CFrame.new((nr == 1 and 1 or nr == 2 and -1 or 0) * 0.028 * r, rng:NextNumber(-0.3, 0.3) * LINE * r, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.2, 0.2))
				piece(model, cf, V(0.015, LINE * (1 - 0.25 * nr), 0.012) * r, nr == 1 and DARK or LIGHT)
			else
				local d = SPOT * rng:NextNumber(0.35, 1)
				piece(model, cf * CFrame.Angles(0, math.pi / 2, 0), V(0.01, d, d) * r, i % 3 == 2 and EARTH or MUD, Enum.PartType.Cylinder)
			end
		end
	end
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
	local ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
	local function pack(text) -- "W H\n" + letters -> the same color many times in a row becomes one entry
		local head, body = string.match(text, "^(%d+ %d+)\n(%S+)")
		local out, i = {}, 1
		while i <= #body do
			local c, n = string.sub(body, i, i + 1), 1
			while n < 64 and string.sub(body, i + 2 * n, i + 2 * n + 1) == c do n += 1 end
			table.insert(out, c .. string.sub(ABC, n, n))
			i += 2 * n
		end
		return head .. " " .. table.concat(out)
	end
	local bytes = 0
	for _, id in { "boltbot" } do
		local it = Make.read(id, nil, {})
		for _, q in { { kind = "eyes", up = 0.28, out = 0.35, turn = 18, near = 1 }, { kind = "eyes", up = 0.28, out = 0.35, turn = -30, near = 1 }, { kind = "eyes", up = 0.28, out = 0.35, turn = 18 }, { kind = "dirty", seed = 5 }, { kind = "scratched", seed = 7 }, { kind = "scratched", seed = 8 } } do
			local model = Instance.new("Model")
			model:SetAttribute("Unit", 1)
						local s = q.near and q.kind ~= "eyes" and Spots.skin(id, q.seed, 3)[q.near]
			local yaw = (Items.info[id].yaw or 0) + (q.turn or 0)
			if q.kind == "eyes" then yaw = q.turn end
			local d = q.kind == "eyes" and q.near and Draw.new(330, 330, Make.aim(-yaw, 8), V(0, 21, 2), 0.3 * it.radius, 60) or s and Draw.new(330, 330, TURN * s[2] + V(0.25, 0.25, 0), TURN * s[1], 0.62 * it.radius, 30) or Draw.new(330, 330, Make.aim(-yaw, 15), it.mid, 1.9 * it.radius, 70)
			d:item(it)
			q.it, q.d = it, d
			if q.kind then wear(model, id, q.kind, q.seed, it.radius, q) end
			for _, p in model:GetChildren() do tris(d, p) end
			local text = "PIC " .. id .. "_" .. (q.kind or "clean") .. " " .. pack(d:text())
			bytes += #text
			t.log(text)
			model:Destroy()
			t.breathe()
		end
	end
	t.log("bytes", bytes)
end
