-- (work in progress: how is the dirt spread, how many triangles have the items)
local Http = game:GetService("HttpService")
local Game = game:GetService("ReplicatedStorage").Game
local BASE = "http://localhost:8766/Studio/"
return function(t)
	local Spots, Catalog = require(Game.Spots), require(Game.Catalog)
	local function pick(all, seed, n, k)
		local random, free, out = Random.new(seed), table.clone(all), {}
		for _ = 1, math.min(n, #free) do
			local best, far
			for _ = 1, 3 do
				local i, near = random:NextInteger(1, #free), 1e6
				for _, s in out do near = math.min(near, (s[1] - free[i][1]).Magnitude) end
				near *= 1 - k * free[i][2].Z
				if not best or near > far then best, far = i, near end
			end
			table.insert(out, table.remove(free, best))
		end
		return out
	end
	for _, id in Catalog.order do
		local all = Spots.skin(id, 1, 99)
		local line = {}
		for _, k in { 0, 0.4, 0.7 } do for _, n in { 4, 10 } do
			local seen, back = 0, 0
			for seed = 1, 300 do for _, s in pick(all, seed, n, k) do if s[2].Z > 0.35 then back += 1 elseif s[2].Z < -0.35 or s[2].Y > 0.7 then seen += 1 end end end
			table.insert(line, string.format("%2d/%2d", seen / 300 / n * 100, back / 300 / n * 100))
		end end
		t.log(string.format("%-20s %s", id, table.concat(line, "   ")))
		t.breathe()
	end
	local m = Instance.new("ModuleScript")
	m.Source = Http:GetAsync(BASE .. "Tools/MakeSpots.luau", true)
	local Make = require(m)(game:GetService("ServerStorage").MapBuilder)
	for _, id in { "boltbot", "winklo", "timberlog", "mustank", "rubaduck", "farnelflyer", "nikonaut", "bleepogrape", "royalacorn", "henryslostcrown", "seagull300", "discoducky" } do
		local t0 = os.clock()
		local it = Make.read(id, nil, {})
		t.log(id, #it.A, "triangles", #it.parts, "parts", os.clock() - t0)
		t.breathe()
	end
end
