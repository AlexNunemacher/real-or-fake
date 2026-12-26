-- the places on the items (Spots) and the pictures of the hidden marks (Marks)
local Http = game:GetService("HttpService")
local Game = game:GetService("ReplicatedStorage").Game
local MapBuilder = game:GetService("ServerStorage").MapBuilder
local MISTAKES = { "count", "color", "label", "seams" }
local PLACES = { "count", "color", "label", "seams", "uv", "uvwrong" }
-- these are compared with the shapes of the item, one of every family. All 47 take 12 seconds: do that once, in two halves, after a change of many items
local CLOSE = { "boltbot", "winklo", "timberlog", "mustank", "rubaduck", "farnelflyer", "nikonaut", "bleepogrape", "royalacorn", "henryslostcrown" }
local AIR = { ["grimjaw color"] = true } -- two pieces, nothing lies between them

return function(t)
	local Spots, Marks, Catalog, Rules, Fake = require(Game.Spots), require(Game.Marks), require(Game.Catalog), require(Game.Rules), require(script.Parent.Fake)

	---------------------------------------------------------------- the places
	t.test("every item has all its places, and they can be used", function()
		for _, id in Catalog.order do
			for _, what in PLACES do
				local s, name = Spots.get(id, what), id .. " " .. what
				t.ok(s, name .. " is missing")
				t.ok(typeof(s.point) == "Vector3" and s.point.Magnitude < 60, name .. " point") -- also no nan: that is never smaller
				t.near(s.normal.Magnitude, 1, 1e-4)
				t.ok(s.normal.Y < 0.87 and s.normal.Y > -0.99, name .. " looks straight up or down")
				t.ok(s.size >= 0.2 and s.size <= 1.1, name .. " size")
				t.ok(s.zoom >= 1.2 and s.zoom <= 3.4, name .. " zoom")
				t.ok(s.lift > 0 and s.lift < 10, name .. " lift")
			end
		end
	end)
	t.test("the six rivets of Boltbot: on the chest, in front", function()
		local s = Spots.get("boltbot", "count")
		t.near(s.point.Y, 16.6, 0.3); t.near(s.point.X, 0, 0.3); t.ok(s.point.Z < -3)
		t.ok(s.normal.Z < -0.95)
	end)
	t.test("the three eyes of the first fake: in its face, and no other item has this place", function()
		for _, id in Catalog.order do t.equal(Spots.get(id, "eyes") ~= nil, id == "boltbot", id) end
		local s = Spots.get("boltbot", "eyes")
		t.near(s.point.Y, 21.2, 0.3); t.equal(s.point.X, 0); t.ok(s.point.Z < -1.8 and s.normal.Z < -0.95)
	end)
	t.test("the wrong mark: the same words are the same place", function()
		for id, q in Catalog.items do
			local right, wrong = Spots.get(id, "uv"), Spots.get(id, "uvwrong")
			for _, w in q.uv.wrong do
				if w[2] == q.uv.at then t.ok(wrong.point == right.point and wrong.normal == right.normal, id)
				elseif w[2] then t.ok((wrong.point - right.point).Magnitude > 2 or wrong.normal:Dot(right.normal) < 0, id .. ": both marks lie at the same place") end
			end
		end
	end)
	t.test("the words of the marks fit: left, right, back, bottom", function()
		local function check(id, at, s)
			if string.find(at, "left") then t.ok(s.point.X > 1, id .. " " .. at) end -- left for the one who looks at it, that is +X
			if string.find(at, "right") then t.ok(s.point.X < -1, id .. " " .. at) end
			if string.find(at, "back") or string.find(at, "heel") then t.ok(s.normal.Z > 0.1 or s.normal.X < -0.9, id .. " " .. at) end -- shoes show their side
			if at == "front" or at == "belly" and id ~= "aibark" then t.ok(s.normal.Z < -0.7, id .. " " .. at) end
			if at == "bottom" or at == "sole" or at == "under the floor" then t.ok(s.normal.Y < -0.9, id .. " " .. at) end
		end
		for id, q in Catalog.items do
			check(id, q.uv.at, Spots.get(id, "uv"))
			for _, w in q.uv.wrong do if w[2] then check(id, w[2], Spots.get(id, "uvwrong")) end end
		end
	end)
	t.test("strange questions get nothing", function()
		for _, what in { "worn", "weight", "serial", "tier", "skin", "", 0, 1e12, true, {} } do t.equal(Spots.get("boltbot", what), nil) end
		for _, id in { "nothing", "", "Boltbot", 0, 1e12, true, {} } do
			t.equal(Spots.get(id, "count"), nil)
			t.equal(Spots.skin(id, 1, 5), {})
		end
		t.equal(Spots.get(nil, "count"), nil); t.equal(Spots.get("boltbot", nil), nil); t.equal(Spots.get(nil, nil), nil)
	end)
	t.test("nobody can break the numbers of the others", function()
		t.throws(function() Spots.get("boltbot", "count").lift = 5 end)
		t.throws(function() Spots.skin("boltbot", 1, 1)[1][1] = Vector3.zero end)
		table.clear(Spots.skin("boltbot", 1, 5))
		t.equal(#Spots.skin("boltbot", 1, 5), 5)
	end)

	---------------------------------------------------------------- scratches and dirt
	t.test("dirt: as many places as wanted, never one twice", function()
		for _, id in Catalog.order do
			local all = Spots.skin(id, 1, 1e12)
			t.ok(#all >= 14 and #all <= 30, id .. " has " .. #all .. " places")
			t.equal(#Spots.skin(id, 1, 0), 0); t.equal(#Spots.skin(id, 1, 1), 1); t.equal(#Spots.skin(id, 1, 7), 7)
			local seen = {}
			for _, s in all do
				t.no(seen[s[1]], id .. ": one place twice"); seen[s[1]] = true
				t.near(s[2].Magnitude, 1, 1e-4)
				t.ok(s.line <= 0.15 and s.spot >= 0.02 and s.spot <= 0.12 and s.roll >= 0 and s.roll < math.pi, id .. ": how a scratch lies there")
			end
		end
	end)
	t.test("dirt: the same seed, the same places", function()
		local same = 0
		for seed = 1, 200 do
			local a, b, c = Spots.skin("mustank", seed, 6), Spots.skin("mustank", seed, 6), Spots.skin("mustank", seed + 1, 6)
			for i = 1, 6 do t.ok(a[i][1] == b[i][1] and a[i][2] == b[i][2]) end
			if a[1][1] == c[1][1] and a[2][1] == c[2][1] then same += 1 end
		end
		t.ok(same < 20, "another seed gives the same places " .. same .. " times")
		t.equal(#Spots.skin("mustank", 0, 6), 6); t.equal(#Spots.skin("mustank", 1e12, 6), 6)
	end)
	t.test("dirt: where a player looks first, and not in one corner", function()
		for _, id in Catalog.order do
			local behind, near, n = 0, 0, 0
			for seed = 1, 200 do
				local list = Spots.skin(id, seed, 6)
				for i, s in list do
					n += 1
					if s[2].Z > 0.35 then behind += 1 end
					for k = 1, i - 1 do if (list[k][1] - s[1]).Magnitude < 1 then near += 1; break end end
				end
			end
			t.ok(behind / n < 0.45, id .. ": too much dirt on the back, " .. behind / n)
			t.ok(near / n < 0.05, id .. ": the dirt sits too close together, " .. near / n)
			t.breathe()
		end
	end)

	---------------------------------------------------------------- compared with the shapes
	local tool = Instance.new("ModuleScript")
	tool.Source = Http:GetAsync("http://localhost:8766/Studio/Tools/MakeSpots.luau", true)
	local Make = require(tool)(MapBuilder)
	local function back(v) return Vector3.new(-v.X, v.Y, -v.Z) end -- the builder draws the front to +Z
	local function hit(it, from, dir, glass) -- how far it is to the first shape. Glass counts only with glass = true
		local A, B, C, P, parts, best = it.A, it.B, it.C, it.P, it.parts, math.huge
		for i = 1, #A do
			local a = A[i]
			local e, f = B[i] - a, C[i] - a
			local h = vector.cross(dir, f)
			local det = vector.dot(e, h)
			if math.abs(det) > 1e-9 then
				local s = from - a
				local u = vector.dot(s, h) / det
				if u >= 0 and u <= 1 then
					local q = vector.cross(s, e)
					local v = vector.dot(dir, q) / det
					if v >= 0 and u + v <= 1 then
						local far = vector.dot(f, q) / det
						if far > 0 and far < best and (glass or not parts[P[i]].glass) then best = far end
					end
				end
			end
		end
		return best
	end
	for _, id in CLOSE do
		t.test(id .. ": everything lies on it and can be seen", function()
			local it = Make.read(id, nil, {})
			local r = it.radius
			for _, what in PLACES do
				local s = Spots.get(id, what)
				local p, n = back(s.point), back(s.normal)
				local far = hit(it, p + n * 2 * r, -n) - 2 * r -- 0 = the first thing the player sees there is the place itself
				if math.abs(far) > 0.2 and what == "uvwrong" then far = hit(it, p + n * 2 * r, -n, true) - 2 * r end -- the mark on the case of bleepogrape lies on the glass
				if AIR[id .. " " .. what] then t.ok(far > 0.5, id .. " " .. what .. " is not in the air any more")
				else t.ok(math.abs(far) < 0.2, id .. " " .. what .. ": the item is " .. far .. " behind it") end
			end
			local limbs = {}
			for _, l in it.limbs do limbs[l.name] = true end
			for _, s in Spots.skin(id, 3, 8) do
				local p, n = back(s[1]), back(s[2])
				t.near(hit(it, p + n * 0.5, -n, id == "bleepogrape"), 0.5, 0.1) -- its whole case is clear, the dirt sits on that
				t.ok(not s.limb or limbs[s.limb], id .. " has no piece " .. tostring(s.limb))
			end
			for _, s in Spots.skin(id, 3, 99) do -- a scratch lies on it from end to end, and no spot hangs over an edge: that looks like a stick in the air
				local cf, n = CFrame.lookAlong(s[1], s[2]) * CFrame.Angles(0, 0, s.roll), back(s[2])
				local function far(e) return hit(it, back(cf * (e * r)) + n * 0.04 * r, -n, id == "bleepogrape") - 0.04 * r end -- something else may lie above it, like a chin above a neck
				for _, e in { Vector3.yAxis * 0.46 * s.line, Vector3.yAxis * -0.46 * s.line, Vector3.xAxis * 0.4 * s.spot, Vector3.xAxis * -0.4 * s.spot } do
					t.ok(far(e) < 0.04 * r or far(e * 0.92) < 0.04 * r, id .. ": at " .. tostring(s[1]) .. " the item is " .. far(e) / r .. " of the radius away") -- the second look: between two parts there can be a crack that nobody sees
				end
			end
			for _, s in Spots.skin(id, 3, 99) do -- dirt inside a red ring would look like a mistake
				for _, what in MISTAKES do
					local q = Spots.get(id, what)
					local off = s[1] - q.point
					if s[2]:Dot(q.normal) > 0.1 then t.ok((off - q.normal * off:Dot(q.normal)).Magnitude > 0.36 * q.size * r, id .. ": dirt in the ring of " .. what) end
				end
			end
		end)
		t.breathe()
	end
	t.test("the numbers count from the pivot of the finished model", function()
		local Items, Kit = require(MapBuilder.Collection), require(MapBuilder.Kit)
		local folder = Instance.new("Folder")
		local function draw(fake)
			local rec = Items.recorder()
			local b = Items.build("boltbot", Kit.new("Model", folder, CFrame.new()), CFrame.new(40, 9, -70) * CFrame.Angles(0.3, 2, 0), 2, { still = true, record = rec, fake = fake })
			return rec, b.model
		end
		local real, model = draw()
		local fake, found = draw({ color = true }), 0
		local where = model:GetPivot() * (Spots.get("boltbot", "color").point * model:GetAttribute("Unit"))
		for i, q in real.parts do -- the eye is the only thing that has another colour
			if q.part.Color ~= fake.parts[i].part.Color then found += 1; t.near((real.at[q.part].cf.Position - where).Magnitude, 0, 2) end
		end
		t.ok(found > 0)
		folder:Destroy()
	end)

	---------------------------------------------------------------- the marks
	t.test("every mark has a picture, and no picture is left over", function()
		local want = {}
		for id, q in Catalog.items do
			want[q.uv.mark] = true
			for _, w in q.uv.wrong do if w[1] then want[w[1]] = true end end
		end
		for name in want do t.ok(Marks[name], name .. " has no picture") end
		t.equal(Rules.uv({ mark = "fullmoon", at = "back" }), "full moon, back"); t.equal(Rules.uv(Catalog.items.boltbot.uv), "star, left foot")
		for name, rows in Marks do
			t.ok(want[name], name .. " is in no item")
			t.equal(#rows, 9, name)
			for _, row in rows do t.ok(#row == 9 and not string.find(row, "[^#%.]"), name .. ": " .. row) end
		end
	end)
	t.test("the right and the wrong mark look different", function()
		local function other(a, b) -- how many of the 81 blocks
			local n = 0
			for y = 1, 9 do for x = 1, 9 do if string.sub(Marks[a][y], x, x) ~= string.sub(Marks[b][y], x, x) then n += 1 end end end
			return n
		end
		for id, q in Catalog.items do
			for _, w in q.uv.wrong do if w[1] and w[1] ~= q.uv.mark then t.ok(other(w[1], q.uv.mark) >= 20, id .. ": " .. w[1] .. " looks like " .. q.uv.mark) end end
		end
		for a in Marks do for b in Marks do t.ok(a == b or other(a, b) >= 10, a .. " looks like " .. b) end end
	end)
	t.test("nothing secret in here", function()
		t.equal(Fake.secret(Spots.get("boltbot", "count")), nil)
		t.equal(Fake.secret(Spots.skin("boltbot", 1, 5)), nil)
	end)
end
