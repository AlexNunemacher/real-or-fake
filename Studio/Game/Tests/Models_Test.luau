-- real models: they are there at once and fill themselves later, show the right mistakes, and no word in them gives a fake away.
-- Only the four things of the tutorial are built. Two shapes are made to fail on purpose, and Models asks again after 5 seconds: that is why this test takes so long.
-- The bench also prints a warning about the item "nothing", that belongs to the test
local ServerStorage, MaterialService, Reflection, Tags = game:GetService("ServerStorage"), game:GetService("MaterialService"), game:GetService("ReflectionService"), game:GetService("CollectionService")
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Catalog, Rules, Spots, Fake = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Spots), require(script.Parent.Fake)
	local Models, MapBuilder = require(Server.Models), ServerStorage.MapBuilder
	local Shapes, Items, Kit = require(MapBuilder.Shapes), require(MapBuilder.Collection), require(MapBuilder.Kit)
	local place, IDS, HIGH = workspace.GameTest, { "boltbot", "skyhoopster1", "rubaduck", "winklo" }, CFrame.new(0, 300, 0)

	---------------------------------------------------------------- what belongs to others
	local function market() -- everything of the map that Models could change
		local out = { "map " .. #workspace.Map:GetDescendants(), "spare shops " .. #ServerStorage.ShopLevels:GetDescendants(), "hidden " .. tostring(ServerStorage:FindFirstChild("Hidden")) }
		for _, x in Tags:GetTagged("PriceTag") do table.insert(out, x:GetFullName() .. " " .. tostring(x.Position) .. " " .. x.Price.Gui.Label.Text) end
		for _, x in Tags:GetTagged("Item") do if not x:IsDescendantOf(place) then table.insert(out, x:GetFullName() .. " " .. tostring(x:GetPivot().Position)) end end
		table.sort(out)
		return out
	end
	local function news(a, b) -- lines that are only in one of the two lists
		local n, out = {}, {}
		for _, x in a do n[x] = (n[x] or 0) + 1 end
		for _, x in b do n[x] = (n[x] or 0) - 1 end
		for x, k in n do if k ~= 0 then table.insert(out, x) end end
		return out
	end
	local before, variants, wasHidden = market(), {}, ServerStorage:FindFirstChild("Hidden")
	for _, v in MaterialService:GetChildren() do variants[v] = true end
	local quick, get, borrowed, trouble = Shapes.quick, Shapes.get, true, {} -- trouble = names of shapes, see loading
	local function giveBack() -- no loops in here: when the bench stops this run it stops every loop
		if not borrowed then return end
		borrowed, Shapes.quick, Shapes.get = false, quick, get
		if trouble[1] then Shapes.failed[trouble[1]] = nil end
		local hidden = ServerStorage:FindFirstChild("Hidden")
		if hidden and not wasHidden and #hidden:GetChildren() == 0 then hidden:Destroy() end
	end
	task.delay(30, giveBack) -- when this run is stopped in the middle. After a normal end it does nothing: perhaps the next test is running by then
	Shapes.quick = true -- like in the running game: every shape comes from Roblox, nothing is drawn

	---------------------------------------------------------------- helpers
	local uid = 0
	local function item(id, fake, more) -- fake = { count = true }: these mistakes, and everything that a tool finds is wrong too
		uid += 1
		local x = { uid = "u" .. uid, id = id, at = "back", tested = {}, serial = "B-1" }
		if fake then
			x.fake, x.serial = table.clone(fake), "X-1"
			x.fake.tier, x.fake.weight, x.fake.uv, x.fake.serial = "Good", true, 1, true
		end
		for k, v in more or {} do x[k] = v end
		return x
	end
	local times = {} -- how long every step took
	local function step()
		assert(borrowed, "this test takes much too long")
		local t0 = os.clock()
		Models.step()
		table.insert(times, os.clock() - t0)
	end
	local function wait(till, frames) -- the game goes on until it is true, but not for ever
		for _ = 1, frames do
			step()
			if till() then return true end
			task.wait()
		end
		return false
	end
	local function done(m) return m:GetAttribute("Parts") ~= nil end
	local function build(kind, x) -- kind = "light" or "full". All shapes are here already
		local m = Models[kind](x, place, HIGH, 4.6, 4.6, 4.6)
		for _ = 1, 3 do step(); if done(m) then break end end
		assert(done(m), kind .. " " .. x.id .. " was not built")
		return m
	end

	-- every piece as one line: all that can be read of it, and what it hangs on. Two pieces with the same line cannot be told apart
	local NOT = { Parent = true, numExpectedDirectChildren = true, -- how many children it has
		TextBounds = true, TextFits = true, AbsolutePosition = true, AbsoluteSize = true, AbsoluteRotation = true } -- Studio calculates these later, when the letters are loaded

	local readable = {}
	local function properties(x)
		if not readable[x.ClassName] then
			local list = {}
			for _, q in Reflection:GetPropertiesOfClass(x.ClassName) do if not NOT[q.Name] and pcall(function() return x[q.Name] end) then table.insert(list, q.Name) end end
			readable[x.ClassName] = list
		end
		return readable[x.ClassName]
	end
	local function words(x) -- its name, attributes and tags
		local list = {}
		for k, v in x:GetAttributes() do table.insert(list, k .. "=" .. tostring(v)) end
		for _, tag in x:GetTags() do table.insert(list, "#" .. tag) end
		table.sort(list)
		return x.ClassName .. " " .. x.Name .. " " .. table.concat(list, ",")
	end
	local function read(model) -- -> { [line] = { pieces } }
		local out = {}
		for _, x in model:GetDescendants() do
			local list, up = { words(x), words(x.Parent) }, x.Parent
			if up == model then list[2] = "" elseif up:IsA("PVInstance") then table.insert(list, tostring(up:GetPivot())) end
			for _, k in properties(x) do table.insert(list, tostring(x[k])) end
			local line = table.concat(list, "|")
			out[line] = out[line] or {}
			table.insert(out[line], x)
		end
		return out
	end
	local function only(a, b) -- pieces of a that b does not have
		local out = {}
		for line, list in a do for i = (b[line] and #b[line] or 0) + 1, #list do table.insert(out, list[i]) end end
		return out
	end
	local function same(a, b, note)
		local x, y, what = only(a, b), only(b, a), { note or "" }
		if x[1] and y[1] and x[1].ClassName == y[1].ClassName then -- says what is different
			for _, k in properties(x[1]) do if x[1][k] ~= y[1][k] then table.insert(what, k .. " " .. tostring(x[1][k]) .. " / " .. tostring(y[1][k])) end end
		end
		t.equal({ #x, #y }, { 0, 0 }, table.concat(what, ", "))
	end
	local function touches(x, point, by) -- is this point in the box of the piece, or so near to it?
		local p = x:IsA("BasePart") and x or x:FindFirstAncestorWhichIsA("BasePart") -- words are on a sheet that nobody sees
		if not p or p == x and p.Transparency > 0.95 then return false end
		local q, s = p.CFrame:PointToObjectSpace(point), p.Size / 2 + Vector3.one * by
		return math.abs(q.X) <= s.X and math.abs(q.Y) <= s.Y and math.abs(q.Z) <= s.Z
	end
	local function spot(model, what) -- where Inspector draws the ring, and how big it is
		local s, unit = Spots.get(model:GetAttribute("Item"), what), model:GetAttribute("Unit")
		return model:GetPivot() * (s.point * unit), s.size * Items.size(model:GetAttribute("Item")).Magnitude / 4 * unit
	end

	---------------------------------------------------------------- loading
	local asked, began, came, nr = {}, {}, {}, 0 -- began[id] = as the how manyth its first own shape was asked for
	-- two shapes of winklo do not come: with the first one Roblox gives no answer, the second one ends in an error. Both work when they are asked for again
	Shapes.get = function(name, make, crease) -- no loops in here either
		local whose = string.match(name, "boltbot") or string.match(name, "winklo") or string.match(name, "skyhoopster1") or string.match(name, "rubaduck")
		if whose then nr += 1; began[whose] = began[whose] or nr end
		if #trouble < 2 and whose == "winklo" and not table.find(trouble, name) then table.insert(trouble, name) end
		local bad = table.find(trouble, name)
		if bad then
			asked[name] = (asked[name] or 0) + 1
			if asked[name] == 1 then
				if bad == 2 then error("the network is down") end
				Shapes.failed[name] = "no answer"
				return { size = Vector3.one, mid = Vector3.zero, part = Instance.new("Part") }
			end
		end
		if not came[name] then came[name] = true; task.wait() end -- it comes from far away, also when this Studio has got it before
		return get(name, make, crease)
	end
	t.test("on the bench it begins switched off", function() t.equal(Models.off, true, "or a test that forgets it changes the map") end)
	Models.off = false
	table.clear(Catalog.launch) -- or all 47 would be loaded
	local first, given, lost = {}, nil, nil
	local shelf = Instance.new("Folder"); shelf.Parent = place
	t.test("they answer at once, long before a shape is here", function()
		Models.light({ uid = "x", id = "nothing" }, place, HIGH, 3, 3, 3) -- nobody knows this thing. It must not stop the others
		Models.start()
		for _, id in IDS do
			first[id] = Models.light(item(id), place, HIGH, 2.5, 3.2, 2.8)
			t.no(Models.ready(id)); t.equal(#first[id]:GetChildren(), 0); t.no(done(first[id])); t.equal(first[id].Parent, place)
			t.equal({ first[id].Name, first[id].ModelStreamingMode }, { "Item", Enum.ModelStreamingMode.Atomic })
		end
		given = Models.full(item("boltbot"), shelf, HIGH, 3, 3, 3); lost = Models.light(item("boltbot"), place, HIGH, 3, 3, 3)
		step(); t.no(done(given), "nothing is loaded yet")
		shelf:Destroy(); lost:Destroy() -- thrown away while they wait, one of them together with its folder
	end)
	t.test("then they fill themselves, Boltbot first", function()
		t.ok(wait(function() return done(first.boltbot) and done(first.skyhoopster1) and done(first.rubaduck) end, 900), "three of the four are there")
		for _, id in IDS do t.ok(began.boltbot <= began[id], "the first customer of a new player brings Boltbot") end
		t.ok(Models.ready("boltbot"))
		t.equal({ #given:GetChildren(), #lost:GetChildren(), given.Parent, lost.Parent }, { 0, 0, nil, nil }, "nobody fills what was thrown away")
		t.equal(#trouble, 2); t.no(Models.ready("winklo")); t.equal(#first.winklo:GetChildren(), 0, "a model with missing shapes would look like a fake, so it stays empty")
	end)

	---------------------------------------------------------------- what is in a model. Everything stands inside of a t.test: an error outside of it would end the run before the last test has cleaned up
	local function check(id)
		local real, good, bad = nil, nil, {}
		t.test(id .. ": what a tool finds is not in it", function()
			real = build("full", item(id)); good = read(real)
			same(read(build("full", item(id, {}))), good); same(read(build("light", item(id, {}))), read(build("light", item(id))))
		end)
		if not good then return end
		for _, what in Config.SEEN do t.test(id .. ": the wrong " .. what .. " can be seen, and nothing else", function()
			local m = build("full", item(id, { [what] = true }))
			bad[what] = read(m)
			same(bad[what], read(build("full", item(id, nil, { odd = what }))), "a Factory Error shows the same mistake")
			local new, gone = only(bad[what], good), only(good, bad[what])
			local where, by = spot(m, what)
			local seen = false
			for _, list in { new, gone } do for _, x in list do seen = seen or touches(x, where, by) end end -- a missing rivet is only in the real one. Both stand on the same place
			t.ok(seen, "there is no difference where the ring is drawn")
			if what == "color" and id == "boltbot" then -- his left eye: the same piece in another color. The colors are in the shape, so it is another shape in the same place. And the copy for far away
				local a, b = {}, {}
				for _, q in { { new, a }, { gone, b } } do for _, x in q[1] do if x:IsA("MeshPart") and x.Name ~= "Far" then table.insert(q[2], x) end end end
				t.equal({ #a, #b }, { 1, 1 }, "only the eye"); t.near((a[1].Position - b[1].Position).Magnitude, 0, 1e-3); t.near((a[1].Size - b[1].Size).Magnitude, 0, 1e-3); t.ok(a[1].MeshId ~= b[1].MeshId)
			end
		end) end
		t.test(id .. ": a light copy only shows a wrong color", function()
			local right, wrong = read(build("light", item(id))), read(build("light", item(id, { color = true })))
			t.ok(#only(wrong, right) > 0, "the color can be seen")
			for mix = 1, 15 do
				local fake = {}
				for i, what in Config.SEEN do fake[what] = bit32.btest(mix, 2 ^ (i - 1)) or nil end
				same(read(build("light", item(id, fake))), fake.color and wrong or right, "mix " .. mix)
			end
			for _, what in Config.SEEN do same(read(build("light", item(id, nil, { odd = what }))), what == "color" and wrong or right, "odd " .. what) end
			t.breathe()
		end)
		t.test(id .. ": Parts, names, attributes and tags", function()
			for _, q in { { "light", {} }, { "light", { color = true } }, { "full", {} }, { "full", { count = true, color = true, label = true, seams = true } } } do
				local m, n = build(q[1], item(id, q[2])), 0
				for _, x in m:GetDescendants() do
					if x:IsA("BasePart") then n += 1; t.ok(x.Anchored and not x.CanCollide and not x.CanQuery and not x.CanTouch) end
					if x:IsA("PVInstance") then t.ok(x.Name == "Part" or x.Parent == m and (x.Name == "Root" or x.Name == "Far"), x.Name) end
				end
				t.equal(m:GetAttribute("Parts"), n); t.equal(m.PrimaryPart, m.Root); t.equal(m.Far.Transparency, 1); t.equal(m:GetTags(), { "Item" })
				local a = m:GetAttributes(); a.Unit, a.Parts = nil, nil
				t.equal(a, { Item = id, Family = Catalog.items[id].family, Level = Catalog.items[id].level, Yaw = Items.info[id].yaw or 0 })
				t.equal(m.Name, "Item")
			end
		end)
		t.test(id .. ": scratches and dirt", function()
			for kind in Config.WEAR.kinds do
				local function worn(seed, fake) return read(build("full", item(id, fake, { wear = { kind = kind, k = 0.8, seed = seed } }))) end
				local a = worn(5)
				local marks = only(a, good)
				t.equal({ #marks, #only(good, a) }, { kind == "dirty" and 20 or 14, 0 }, "some small parts more, nothing is gone")
				same(a, worn(5), "the same seed, the same place"); t.ok(#only(a, worn(6)) > 0)
				same(worn(5, {}), a, "they say nothing about a fake")
				same(read(build("light", item(id, nil, { wear = { kind = kind, k = 0.8, seed = 5 } }))), read(build("light", item(id))))
				if id == "rubaduck" then for _, x in marks do t.ok(x.Parent:GetAttribute("Idle"), "the duck rocks, and its dirt with it") end end
			end
			t.breathe()
		end)
		t.test(id .. ": it stands in its room and looks the right way", function()
			for _, q in { { "light", Config.ROOM.shelf[1] }, { "full", Config.ROOM.stage }, { "full", Config.ROOM.look } } do
				local cf, w, h, d = CFrame.new(40, 350, -20) * CFrame.Angles(0, 0.7, 0), q[2][1], q[2][2], q[2][3]
				local m, low = Models[q[1]](item(id), place, cf, w, h, d), math.huge
				step()
				for _, x in m:GetDescendants() do
					if x:IsA("BasePart") and x.Transparency < 1 then for i = 0, 7 do
						local corner = x.Size / 2 * Vector3.new(i % 2 * 2 - 1, i // 2 % 2 * 2 - 1, i // 4 * 2 - 1)
						local p = cf:PointToObjectSpace(x.CFrame * corner)
						t.ok(math.abs(p.X) < w / 2 + 0.02 and p.Y > -0.02 and p.Y < h + 0.02 and math.abs(p.Z) < d / 2 + 0.02, q[1] .. ": something sticks out")
						low = math.min(low, p.Y)
					end end
				end
				t.near(low, 0, 0.1, "it does not float")
				t.near((m:GetPivot().Position - cf.Position).Magnitude, 0, 1e-3)
				t.near(m:GetPivot().LookVector:Dot(cf.LookVector), math.cos(math.rad(m:GetAttribute("Yaw"))), 1e-3, "its front looks to where the marker looks, turned to its nicest side")
				m:Destroy()
			end
		end)
		for _, m in place:GetChildren() do if m ~= first.winklo then m:Destroy() end end -- a phone draws at most 500 things, and Studio is no better
		t.breathe()
	end
	for _, id in IDS do if id ~= "winklo" then check(id) end end
	t.test("boltbot: two mistakes at once are exactly these two", function()
		local good = read(build("full", item("boltbot")))
		local function changes(fake) local m = read(build("full", item("boltbot", fake))); return #only(m, good), #only(good, m) end
		local one = {}
		for _, what in Config.SEEN do one[what] = { changes({ [what] = true }) } end
		for i, a in Config.SEEN do for k = i + 1, #Config.SEEN do
			local b = Config.SEEN[k]
			t.equal({ changes({ [a] = true, [b] = true }) }, { one[a][1] + one[b][1], one[a][2] + one[b][2] }, a .. " and " .. b)
		end end
	end)
	t.test("the first robot of the tutorial has three eyes, and everything else is right", function()
		local good, m = read(build("full", item("boltbot"))), build("full", item("boltbot", { count = true, eyes = true }))
		local new = only(read(m), good)
		t.equal(#only(good, read(m)), 0, "also all rivets"); t.ok(#new > 0, "it is there")
		local where, by = spot(m, "eyes")
		for _, x in new do t.ok(touches(x, where, by), "it is in the middle of the face") end
		same(read(build("light", item("boltbot", { count = true, eyes = true }))), read(build("light", item("boltbot"))), "from far away nobody sees it")
	end)
	t.test("no item has a word in it that gives a fake away", function() -- all 47. They are only written down, so no shape is needed
		local bench = Kit.new("Bench", nil, CFrame.new())
		local function look(id, fake)
			Items.build(id, bench, CFrame.new(), 1, { record = Items.recorder(true), melted = true, fake = fake })
			local out = {}
			for _, x in bench.model:GetDescendants() do
				if x:IsA("PVInstance") then x.Name = "Part" end -- like Models does
				if x:GetAttribute("Idle") then x:SetAttribute("Idle", nil) end -- how a piece moves can be seen. When one is missing, its movement is missing too
				out[words(x)] = true
			end
			bench.model:ClearAllChildren()
			return out
		end
		local TEXT = { ["SurfaceGui SurfaceGui "] = true, ["TextLabel Label "] = true, ["UIPadding UIPadding "] = true, ["UIStroke UIStroke "] = true } -- a wrong label can be a word where a real one has a picture
		for _, id in Items.names do
			local real, all = look(id, {}), { count = true, color = true, label = true, seams = true }
			for _, fake in { { count = true }, { color = true }, { label = true }, { seams = true }, all } do
				local other = look(id, fake)
				for w in other do t.ok(real[w] or TEXT[w], id .. ": only a fake has " .. w) end
				for w in real do t.ok(other[w] or TEXT[w], id .. ": only a real one has " .. w) end
			end
			t.breathe()
		end
	end)

	---------------------------------------------------------------- one copy for one player
	t.test("a copy in the drawer of one player", function()
		local ann = Instance.new("Folder"); ann.Parent = place
		local screen = Instance.new("Folder"); screen.Name, screen.Parent = "PlayerGui", ann
		local wait1 = Models.light(item("boltbot"), place, HIGH, 3, 3, 3)
		local a, b = Models.give(ann, item("boltbot", { count = true })), Models.give(ann, item("rubaduck"))
		t.ok(type(a) == "string" and a ~= b); local box = screen.Looks
		t.equal({ box.ClassName, box.Enabled, box.ResetOnSpawn }, { "ScreenGui", false, false })
		t.ok(box[a] and box[b]); step(); t.ok(done(box[a]), "he waits for it, so it comes before the shelves"); t.no(done(box[b]), "never two big ones in one step"); t.no(done(wait1))
		step(); t.ok(done(box[b])); step(); t.ok(done(wait1))
		t.equal(#only(read(box[a]), read(build("full", item("boltbot", { count = true })))) > 0, true, "it stands somewhere else")
		t.equal(box[b]:GetAttribute("Item"), "rubaduck"); t.ok(box[a]:GetAttribute("Parts") > wait1:GetAttribute("Parts"), "every detail")
		Models.drop(ann, a); t.equal(box:FindFirstChild(a), nil); t.ok(box:FindFirstChild(b)); Models.drop(ann, a); Models.drop(ann, "k999"); Models.drop(ann, nil); t.ok(box:FindFirstChild(b))
		local late = Models.give(ann, item("boltbot")); Models.drop(ann, late); step(); t.equal(#box:GetChildren(), 1, "dropped before it was built")
		local ben = Fake.player("Ben"); local key = Models.give(ben, item("boltbot")); t.ok(type(key) == "string", "he has no screen (any more)"); Models.drop(ben, key); step()
	end)
	t.test("many at once: the server never stands still", function()
		table.clear(times)
		local all = {}
		for i = 1, 40 do all[i] = Models.light(item(IDS[i % 3 + 1]), place, HIGH, 3, 3, 3) end
		t.ok(wait(function() return done(all[40]) end, 60)); for _, m in all do t.ok(done(m)); m:Destroy() end
		table.sort(times)
		t.ok(#times > 3, "all in one go"); t.ok(times[#times - 1] < 0.05, "steps took " .. times[#times - 1] .. " seconds") -- the longest one does not count, Windows may have been busy with something else
	end)

	---------------------------------------------------------------- the map
	t.test("folders in the world", function()
		local f = Models.world("Shelves", 3)
		t.equal(f:GetFullName(), "Workspace.GameWorld.Shelves.3"); t.equal(Models.world("Shelves", "3"), f); t.equal(Models.world("Shelves"), f.Parent); t.ok(Models.world("Shelves", 4) ~= f)
		t.equal(#workspace.GameWorld.Shelves:GetChildren(), 2); t.equal(Models.world("Stage"):GetFullName(), "Workspace.GameWorld.Stage")
	end)
	local shop, tag, label, text = workspace.Map.Shops["Shop 2"], nil, nil, nil
	local goods = shop.Samples
	t.test("taking something of the map away and putting it back", function() -- without a pause, so nobody else ever sees it
		for _, x in Tags:GetTagged("PriceTag") do if x:IsDescendantOf(shop) then tag = x end end
		label = tag.Price.Gui.Label; text = label.Text
		local ok, err = pcall(function()
			local n = #workspace.Map:GetDescendants()
			Models.hide(nil, true); Models.hide(goods, false); t.equal(goods.Parent, shop, "it was not away")
			Models.hide(goods, true); Models.hide(goods, true)
			t.no(goods:IsDescendantOf(workspace)); t.equal(#workspace.Map:GetDescendants(), n - 1 - #goods:GetDescendants()); t.ok(table.find(Tags:GetTagged("Item"), goods:GetChildren()[1]), "it can still be found")
			Models.hide(goods, false); t.equal(goods.Parent, shop); Models.hide(goods, false); t.equal(#workspace.Map:GetDescendants(), n)
			for price, shown in { [120] = "$120", [1500] = "$1,500", [15300] = "$15.3K", SOLD = "SOLD", ["$?"] = "$?" } do Models.tag(tag, price); t.equal(label.Text, shown) end
			Models.tag(tag, nil); t.equal(label.Text, ""); Models.tag(nil, 5); Models.tag(shop.PrimaryPart or shop:FindFirstChildWhichIsA("BasePart"), 5)
			Models.tag(tag, text)
		end)
		local clean = goods.Parent == shop and label.Text == text
		goods.Parent, label.Text = shop, text
		if not ok then error(err, 0) end
		t.ok(clean, "Models did not put it back")
	end)
	t.test("off: all of it answers, but nothing is built or changed", function()
		Models.off = true
		local m, f = Models.light(item("boltbot"), place, HIGH, 3, 3, 3), Models.full(item("nothing"), place, HIGH, 3, 3, 3)
		t.ok(Models.ready("nothing")); t.equal({ m.Parent, f.Parent, m.ClassName }, { place, place, "Model" })
		Models.start(); Models.hide(goods, true); Models.tag(tag, 77); step()
		local where, now = goods.Parent, label.Text
		goods.Parent, label.Text = shop, text
		t.equal({ where, now, #m:GetChildren() }, { shop, text, 0 }); t.equal(type(Models.give(Fake.player("Cat"), item("boltbot"))), "string")
		Models.off = false; step(); t.no(done(m), "also not later")
		t.equal(Rules.short(15300), "$15.3K")
	end)

	---------------------------------------------------------------- the shapes that did not come
	t.test("a shape that did not come is asked for again", function()
		t.ok(wait(function() return done(first.winklo) end, 900), "it is still empty")
		for _, name in trouble do t.ok(asked[name] >= 2, name) end
		t.equal(Shapes.failed, {}); t.ok(Models.ready("winklo"))
	end)
	check("winklo")

	t.test("everything is as it was before", function()
		local hidden = ServerStorage:FindFirstChild("Hidden")
		local left = hidden and not wasHidden and #hidden:GetChildren() or 0
		giveBack() -- first clean up, then compare: the first mistake ends this function
		place:ClearAllChildren()
		local used = {} -- somebody else may be building something in Studio at this moment
		for _, where in { workspace, ServerStorage } do for _, p in where:GetDescendants() do if p:IsA("BasePart") then used[p.MaterialVariant] = true end end end
		for _, v in MaterialService:GetChildren() do if not variants[v] and not used[v.Name] then v:Destroy() end end -- stud pictures in a size that only this test needed
		t.equal(left, 0, "something of the map is still in ServerStorage.Hidden")
		t.equal(news(before, market()), {})
		t.ok(Shapes.get == get and Shapes.quick == quick)
	end)
end
