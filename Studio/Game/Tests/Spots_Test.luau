-- (work in progress: runs the tool MakeSpots while it is being written)
local Http = game:GetService("HttpService")
local BASE = "http://localhost:8766/Studio/"
return function(t)
	local function load(path)
		local m = Instance.new("ModuleScript")
		m.Source = Http:GetAsync(BASE .. path, true)
		return require(m)
	end
	local Make = load("Tools/MakeSpots.luau")(game:GetService("ServerStorage").MapBuilder)
	local Draw = load("Export/spots/draw.luau")
	local W, H = 250, 206
	for id in string.gmatch(Http:GetAsync(BASE .. "Export/spots/job.txt", true), "%S+") do
		local t0 = os.clock()
		local places, real = Make.places(id)
		local t1 = os.clock()
		local list, lists = Make.skin(real, places)
		local ways, limbs, room = { 0, 0, 0, 0 }, {}, {}
		for _, p in list do
			local k = p.way <= 0.02 and 1 or p.way <= 0.4 and 2 or p.way <= 0.8 and 3 or 4
			ways[k] += 1
			if p.limb > 0 then limbs[real.limbs[p.limb].name] = (limbs[real.limbs[p.limb].name] or 0) + 1 end
		end
		local names = {}
		for n, c in limbs do table.insert(names, n .. " " .. c) end
		for k, l in lists do room[k] = #l end
		t.log(string.format("%-18s %2d points, still %d, 0.4: %d, 0.8: %d, 1.6: %d  limbs %s  room %s   %.2f + %.2f s", id, #list, ways[1], ways[2], ways[3], ways[4], table.concat(names, ","), table.concat(room, " "), t1 - t0, os.clock() - t1))
		for i, dir in { Make.aim(-(Make.Items.info[id].yaw or 0), 14), Make.aim(-42, 12), Make.aim(42, 12), Make.aim(0, 48), Make.aim(-88, 8), Make.aim(88, 8) } do
			local d = Draw.new(W, H, dir, real.mid, 2.1 * real.radius, 60)
			d:item(real)
			for _, p in list do d:dot(p.p + p.n * 0.1, 0.045 * real.radius, p.way > 0.8 and 0xFF40FF or p.way > 0.02 and 0x20FF20 or 0xFF2030) end
			for k, what in { "count", "color", "label", "seams" } do
				local s = places[what]
				local out = Make.aim(s.yaw, s.pitch)
				if out:Dot(dir) > 0.3 then d:ring(s.p + out * s.lift, out, 0.42 * s.size * real.radius, 0.432 * s.size * real.radius, 0xFFFFFF) end
			end
			Http:PostAsync(BASE .. "Export/spots/pic/" .. id .. "_s" .. i .. ".txt", d:text(), Enum.HttpContentType.TextPlain)
		end
		t.breathe()
	end
end
