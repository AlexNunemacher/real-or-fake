-- who owns which shop, what stands in it, and how people get from place to place.
-- First with Models.off: the map stays as it is. Then real buildings are swapped on the real map, each time for one moment without a pause, and everything is put back
local ServerStorage, Tags = game:GetService("ServerStorage"), game:GetService("CollectionService")
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Catalog, Rules, Net, Fake = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net), require(script.Parent.Fake)
	local Bus, Live, Store, Forge = require(Server.Bus), require(Server.Live), require(Server.Store), require(Server.Forge)
	local Profiles, Stock, Models, Shops = require(Server.Profiles), require(Server.Stock), require(Server.Models), require(Server.Shops)
	local STREET, SPARE, STAND, FULL = workspace.Map.Shops, ServerStorage.ShopLevels, Config.STAND, "This market is full. Please join another one!"
	local BIG = Config.SHOP[2].price
	Store.memory()
	Models.off = true
	local rng, made, out, keys = Random.new(7), {}, {}, 0 -- made[model] = what Models was asked for. out[key] = the copies that somebody looks at
	Models.light = function(item, parent, cf, w, h, d)
		local m = Instance.new("Model")
		m.Parent, made[m] = parent, { item = item, cf = cf, room = { w, h, d } }
		return m
	end
	Models.give = function(player, item) keys += 1; out["k" .. keys] = { player, item } return "k" .. keys end
	Models.drop = function(player, key) assert(out[key] and out[key][1] == player, "this copy is not out: " .. tostring(key)); out[key] = nil end
	Live.start(); Stock.start(); Shops.start(); Profiles.start()

	---------------------------------------------------------------- the map, as it was found
	local houses, homes, texts, labels, attributes, plots = {}, {}, {}, {}, {}, {} -- labels[house][slot] = the words on the price tag of this place
	for _, street in { STREET, SPARE } do for _, house in street:GetChildren() do
		table.insert(houses, { house, house:GetAttribute("BuiltAt") })
		table.insert(homes, { house, street })
		if house:FindFirstChild("Samples") then table.insert(homes, { house.Samples, house }) end -- levels 3 and 4 have no example goods
		labels[house] = {}
		for _, x in house:GetDescendants() do if x:HasTag("PriceTag") then
			local label = x.Price.Gui.Label
			table.insert(texts, { label, label.Text })
			for slot = 1, Config.SHOP[house:GetAttribute("Level")].slots do -- right under the place and in front of it. (-Z = where the thing looks)
				local p = house["ShelfSlot_" .. slot].CFrame:PointToObjectSpace(x.Position)
				if math.abs(p.X) < 0.3 and p.Y < 0 and p.Y > -1 and p.Z < 0 and p.Z > -2.5 then
					assert(not labels[house][slot], house.Name .. ": two price tags at place " .. slot)
					labels[house][slot] = label
				end
			end
		end end
	end end
	for i = 1, Config.PLOTS do plots[i] = i; attributes[i] = workspace:GetAttribute("Shop" .. i) end
	local wasHidden = ServerStorage:FindFirstChild("Hidden")
	local function market(short) -- everything of the map that this test could change. short = only what Shops itself has to put back when the last player is gone.
		-- (The price tags in the store room do not belong to that: they are written anew when their building comes back)
		local list = { "map " .. #workspace.Map:GetDescendants(), "spare " .. #SPARE:GetDescendants() }
		for _, q in homes do table.insert(list, q[1]:GetFullName() .. " level " .. tostring(q[1]:GetAttribute("Level"))) end
		for _, q in texts do if not short or q[1]:IsDescendantOf(STREET) then table.insert(list, q[1]:GetFullName() .. " " .. tostring(q[1].Parent.Parent.Position) .. " " .. q[1].Text) end end
		if not short then
			table.insert(list, "hidden " .. tostring(ServerStorage:FindFirstChild("Hidden")))
			for _, q in houses do table.insert(list, q[1]:GetFullName() .. " built " .. tostring(q[1]:GetAttribute("BuiltAt"))) end
			for i in plots do table.insert(list, "level of " .. i .. ": " .. tostring(workspace:GetAttribute("Shop" .. i))) end
		end
		table.sort(list)
		return list
	end
	local function news(a, b) -- lines that are only in one of the two lists
		local n, new = {}, {}
		for _, x in a do n[x] = (n[x] or 0) + 1 end
		for _, x in b do n[x] = (n[x] or 0) - 1 end
		for x, k in n do if k ~= 0 then table.insert(new, x) end end
		return new
	end
	local before, short = market(), market(true)
	local LEVELS = {} -- the levels that stand on the map or in the store room for every shop. An older copy of the place has only the first two
	for level in Config.SHOP do
		local n = 0
		for _, q in houses do if q[1]:GetAttribute("Level") == level then n += 1 end end
		if n == Config.PLOTS then LEVELS[level] = level end
	end
	local function goods(level) -- something on the first, the last and other places of this shop
		local info, out = Config.SHOP[level], { [1] = "boltbot", [3] = "winklo" }
		out[info.slots], out[info.slots - 2] = "rubaduck", "mustank"
		for i = 1, info.stands do out[STAND + i] = i % 2 == 0 and "grimjaw" or "manxter" end
		return out
	end

	local function each(list, fn, i) -- no loop: when the bench stops this run it stops every loop, but the map has to be put back all the same
		i = i or 1
		if list[i] == nil then return end
		fn(list[i])
		each(list, fn, i + 1)
	end
	local function putBack()
		each(homes, function(q) if q[1].Parent ~= q[2] then q[1].Parent = q[2] end end)
		each(texts, function(q) if q[1].Text ~= q[2] then q[1].Text = q[2] end end)
		each(houses, function(q) q[1]:SetAttribute("BuiltAt", q[2]) end)
		each(plots, function(i) workspace:SetAttribute("Shop" .. i, attributes[i]) end)
		local hidden = ServerStorage:FindFirstChild("Hidden")
		if hidden and not wasHidden then hidden:Destroy() end
	end

	---------------------------------------------------------------- people
	local function body(at) -- an avatar: 4 wide, 5.4 high, its middle 3 over the soles
		local m, root, all = Instance.new("Model"), Instance.new("Part"), Instance.new("Part")
		root.Name, root.Size, root.Anchored, root.CanCollide, root.Parent = "HumanoidRootPart", Vector3.new(2, 2, 1), true, false, m
		all.Name, all.Size, all.CFrame, all.Anchored, all.Parent = "All", Vector3.new(4, 5.4, 2), CFrame.new(0, -0.3, 0), true, m
		m.PrimaryPart = root
		m:PivotTo(at or CFrame.new(0, 60, 150))
		m.Parent = workspace.GameTest
		return m
	end
	local here = {} -- all who have come and not left yet
	local function new(name, o) -- somebody with a saved game: { shop = 2, coins = 500, tut = 0, rep = 50, items = { [1] = "boltbot", [101] = "winklo", back = "mustank" }, body = true }
		o = o or {}
		local p, data = Fake.player(name), Profiles.new()
		table.insert(here, p)
		data.shop, data.coins, data.tut, data.rep = o.shop or 1, o.coins or 300, o.tut or Config.LEARNED, o.rep or 40
		for at, id in o.items or {} do
			local item = Forge.make(rng, { id = id })
			item.at, item.price = at, type(at) == "number" and at < STAND and Rules.price(id) or nil
			data.items[item.uid] = item
		end
		Store.open("Players_v1"):update("User_" .. p.UserId, function() return data end)
		if o.body then p.Character = o.body == true and body() or o.body end
		p.CharacterAdded = o.added
		Profiles.enter(p)
		return p
	end
	local function away(p)
		local i = table.find(here, p)
		if i then table.remove(here, i) end
		Fake.leave(p); Profiles.leave(p)
		if p.Character then p.Character:Destroy() end
	end
	local function allAway() for i = #here, 1, -1 do away(here[i]) end end
	local function test(name, fn) -- whoever is still there at the end leaves. Also when it has failed: or he would keep his shop, and the next tests fail too
		t.test(name, fn)
		Shops.nearInTests = true
		allAway()
	end
	local function soon(fn, note) -- true within two seconds
		for _ = 1, 40 do if fn() then return end task.wait(0.05) end
		t.ok(fn(), note)
	end
	local function thing(p, at) for _, item in Stock.items(p) do if item.at == at then return item end end return nil end
	local function live(plot) return Live.shop(plot):GetAttributes() end
	local function shown(plot) -- { [name] = what stands there }
		local world, list = workspace:FindFirstChild("GameWorld"), {}
		local shelves = world and world:FindFirstChild("Shelves")
		for _, m in shelves and shelves:FindFirstChild(tostring(plot)) and shelves[tostring(plot)]:GetChildren() or {} do
			t.no(list[m.Name], "two things on place " .. m.Name); list[m.Name] = made[m]
		end
		return list
	end
	local function check(plot, real) -- what has to be true for every shop at every moment. real = the buildings and price tags are changed too
		local owner, house, n = Shops.owner(plot), STREET:FindFirstChild("Shop " .. plot), 0
		local data, stands = owner and Profiles.get(owner), shown(plot)
		local level = house:GetAttribute("Level")
		if real then
			t.equal(level, data and data.shop or 2, "building of shop " .. plot)
			t.equal(house:FindFirstChild("Samples") ~= nil, owner == nil, "example goods in shop " .. plot)
		end
		for _, item in data and data.items or {} do if type(item.at) == "number" then
			local q = stands[tostring(item.at)]
			t.ok(q, "nothing stands on place " .. item.at .. " of shop " .. plot); t.equal(q.item, item); n += 1
			t.equal(q.cf, house[item.at > STAND and "PedestalSlot_" .. item.at - STAND or "ShelfSlot_" .. item.at].CFrame)
			t.equal(q.room, item.at > STAND and Config.ROOM.stand or Config.ROOM.shelf[level])
		end end
		for name in stands do n -= 1; t.ok(owner, "shop " .. plot .. " is free, but something stands on place " .. name) end
		t.equal(n, 0, "something is left over in shop " .. plot)
		for slot, label in real and labels[house] or {} do
			local item = data and thing(owner, slot)
			t.equal(label.Text, not owner and "$?" or item and Rules.short(item.price) or "", "price tag " .. slot .. " of shop " .. plot)
		end
		t.equal(live(plot), owner and { Owner = owner.UserId, Name = owner.DisplayName, Level = data.shop, Stars = Rules.stars(data.rep) } or { Owner = 0 })
	end
	local function checkAll(real) for plot = 1, Config.PLOTS do check(plot, real) end end

	---------------------------------------------------------------- the map stays as it is
	test("the map: every place has its own price tag, and no other thing stands there", function()
		for _, q in houses do
			local house, info = q[1], Config.SHOP[q[1]:GetAttribute("Level")]
			t.equal(#labels[house], info.slots, house.Name)
			for _, label in labels[house] do t.equal(label.Text, "$?", "what stands on the tags of a free shop") end
			for _, x in house:GetDescendants() do
				if x:HasTag("Item") and not (house:FindFirstChild("Samples") and x:IsDescendantOf(house.Samples)) then for slot = 1, info.slots do t.ok((x:GetPivot().Position - house["ShelfSlot_" .. slot].Position).Magnitude > 6, house.Name) end end
			end
		end
	end)
	test("eight players, eight shops, and the ninth is sent away", function()
		local list, taken = {}, {}
		checkAll()
		for i = 1, 8 do
			local p = new("P" .. i, { rep = i * 11, shop = i % 2 + 1, items = { [1] = "boltbot", [3] = "winklo", back = "rubaduck" } }); list[i] = p
			local plot = Shops.plot(p)
			t.ok(plot and plot >= 1 and plot <= 8 and plot % 1 == 0 and not taken[plot]); taken[plot] = true
			t.equal({ Shops.owner(plot), p:GetAttribute("Plot"), Bus.helloFor(p).me.plot }, { p, plot, plot })
			t.equal({ Shops.level(p), Shops.info(p) }, { i % 2 + 1, Config.SHOP[i % 2 + 1] })
			checkAll()
		end
		local nine = new("Nine"); t.equal(nine.kicked, FULL); t.equal({ Shops.plot(nine), nine:GetAttribute("Plot") }, {}); t.no(Shops.near(nine)); t.equal({ Net.call("go", nine, { to = "shop" }) }, { false, "loading" })
		checkAll(); away(nine); checkAll()
		local five = list[5]; local plot = Shops.plot(five); away(five); t.equal(Shops.owner(plot), nil); checkAll()
		local ten = new("Ten", { items = { [2] = "skyhoopster1" } }); t.equal(ten.kicked, nil); t.equal(Shops.plot(ten), plot, "the one that is free again"); checkAll()
		allAway(); checkAll()
	end)
	test("whoever leaves takes everything with him", function()
		local ann = new("Ann", { items = { [1] = "boltbot", [2] = "winklo" } }); local plot = Shops.plot(ann)
		for i = 1, 3 do local f = Live.figure(plot, { role = "shopper" }); if i > 1 then f:leave("happy") end end -- people who are still walking away when he goes
		t.ok((Net.call("look", ann, { uid = thing(ann, 1).uid }))); t.ok(next(out))
		away(ann); t.equal(live(plot), { Owner = 0 }); t.equal(#Live.shop(plot).Folk:GetChildren(), 0, "his customers"); t.equal(next(out), nil, "the copy he looked at")
		t.equal({ Shops.plot(ann), Shops.owner(plot), ann:GetAttribute("Plot") }, {}); t.equal(shown(plot), {}); t.no(Shops.near(ann)); t.no(Shops.go(ann, "shop")); t.equal(Shops.level(ann), 1)
		Live.step(workspace:GetServerTimeNow() + 60); Profiles.leave(ann)
		local ben = new("Ben"); t.equal(Shops.plot(ben), plot); check(plot); t.equal(#Live.shop(plot).Folk:GetChildren(), 0)
	end)
	test("the stars follow the reputation", function()
		local ann = new("Ann", { rep = 0 }); local plot = Shops.plot(ann); t.equal(live(plot).Stars, 0)
		for rep, stars in { [50] = 2.5, [100] = 5, [7] = 0.5 } do Profiles.get(ann).rep = rep; Shops.step(1000); t.equal(live(plot).Stars, stars) end
		away(ann); Shops.step(1001); t.equal(live(plot), { Owner = 0 })
	end)
	test("a fake on a show stand tells everybody how many people it has fooled, but only when it is proven", function()
		local ann = new("Ann", { shop = #Config.SHOP, items = { [STAND + 1] = "boltbot", [STAND + 2] = "winklo", [STAND + 3] = "grimjaw", [STAND + 4] = "manxter" } }); local plot = Shops.plot(ann)
		local function fooled() local q = live(plot) return { q.Fooled1 or 0, q.Fooled2 or 0, q.Fooled3 or 0, q.Fooled4 or 0 } end
		t.equal(fooled(), { 0, 0, 0, 0 })
		for i, o in { { state = "fake", fooled = 7 }, { state = "fake", trophy = true, fooled = 1234 }, { fooled = 5 }, { state = "fake", trophy = true, fooled = 0 } } do
			local item = thing(ann, STAND + i); t.ok((Stock.move(ann, item.uid, "back")))
			for k, v in o do item[k] = v end
			t.ok((Stock.move(ann, item.uid, STAND + i)))
		end
		t.equal(fooled(), { 7, 1234, 0, 0 }, "nothing about the third one: nobody knows yet that it is a fake")
		local seven = thing(ann, STAND + 1); Stock.move(ann, seven.uid, "back"); t.equal(fooled(), { 0, 1234, 0, 0 }, "it does not stand there any more")
		Stock.move(ann, thing(ann, STAND + 3).uid, "back"); Stock.move(ann, seven.uid, STAND + 3); t.equal(fooled(), { 0, 1234, 7, 0 }, "on another stand")
		away(ann); t.equal(live(plot), { Owner = 0 }); t.equal(Shops.plot(new("Ben")), plot); check(plot)
	end)
	test("a bigger shop", function()
		local ann, heard, paid = new("Ann", { coins = BIG - 1, items = { [4] = "boltbot" } }), {}, {}
		local stop = Bus.on("level", function(p, level) table.insert(heard, { p, level, Profiles.get(p).shop, Stock.coins(p) }) end)
		local stop2 = Bus.on("coins", function(p, by, why) if why == "upgrade" then table.insert(paid, { p, by }) end end)
		t.equal({ Net.call("upgrade", Fake.player("Nobody")) }, { false, "loading" })
		t.equal({ Net.call("upgrade", ann) }, { false, "Not enough coins!" }); t.equal({ Shops.level(ann), Stock.coins(ann), #heard }, { 1, BIG - 1, 0 })
		Stock.earn(ann, BIG + 1, "gift"); Stock.hold(ann, "auction", BIG + 1); t.equal({ Net.call("upgrade", ann) }, { false, "Some of your coins are busy. Try again in a moment!" }); Stock.hold(ann, "auction", nil); t.equal(#heard, 0)
		t.no((Stock.move(ann, thing(ann, 4).uid, 8))); table.clear(Net.log)
		local answers = {}
		for i = 1, 3 do task.spawn(function() answers[i] = { Net.call("upgrade", ann) } end) end -- pressed three times in the same moment
		t.equal(answers, { { true }, { false, "Not enough coins!" }, { false, "Not enough coins!" } })
		t.equal(Stock.coins(ann), BIG, "paid once"); t.equal(paid, { { ann, -BIG } }); t.equal(heard, { { ann, 2, 2, BIG } }, "the level is new and paid when the others hear of it")
		local told = {}; for _, q in Fake.sent(Net, ann, "me") do table.insert(told, q.shop) end; t.equal(told, { 2 })
		t.equal({ Shops.level(ann), Shops.info(ann), live(Shops.plot(ann)).Level }, { 2, Config.SHOP[2], 2 })
		t.ok((Stock.move(ann, thing(ann, 4).uid, 8))); Stock.add(ann, Forge.make(rng, { id = "winklo" })); t.ok((Stock.move(ann, thing(ann, "back").uid, STAND + 2))); check(Shops.plot(ann))
		-- and on until there is nothing bigger
		for level = 3, #Config.SHOP do
			Stock.earn(ann, Config.SHOP[level].price - Stock.coins(ann) - 1, "gift"); t.equal({ Net.call("upgrade", ann) }, { false, "Not enough coins!" })
			Stock.earn(ann, 1, "gift"); t.equal({ Net.call("upgrade", ann) }, { true }); t.equal({ Shops.level(ann), Stock.coins(ann), live(Shops.plot(ann)).Level }, { level, 0, level })
		end
		Stock.earn(ann, 1e9, "gift"); t.equal({ Net.call("upgrade", ann) }, { false, "You have the biggest shop already!" }); t.equal(Stock.coins(ann), 1e9)
		stop(); stop2(); away(ann); t.equal(Shops.level(new("Ann")), 1, "somebody new")
	end)

	---------------------------------------------------------------- walking around
	local solid, ground = OverlapParams.new(), RaycastParams.new()
	solid.RespectCanCollide, ground.RespectCanCollide, ground.FilterDescendantsInstances = true, true, { workspace.GameTest } -- (out of the box: exclude these)
	local function stands(p, note) -- not in a wall, not in somebody else, on the floor. Returns the height of the floor
		local all = p.Character.All
		for _, x in workspace:GetPartBoundsInBox(all.CFrame, all.Size - Vector3.one * 0.05, solid) do t.ok(x == all, note .. ": he stands inside of " .. x:GetFullName()) end
		local hit = workspace:Raycast(all.Position, Vector3.new(0, -8, 0), ground)
		t.ok(hit, note .. ": there is no floor"); local gap = all.Position.Y - all.Size.Y / 2 - hit.Position.Y
		t.ok(gap >= 0 and gap <= 1.5, note .. ": his feet are " .. gap .. " over the floor")
		return hit.Position.Y
	end
	local PLACES = { auction = { "Stage", "Auction stage", "ItemSlot" }, stalls = { "Landmark", "Wishing fountain", "LandmarkTop" }, tools = { "Stalls", "Stall Tools", "PickSlot_2" }, daily = { "FakeOfDay", "Fake of the Day", "DailyItem" } }
	test("eight people go to the same place", function()
		local list = {}
		for i = 1, 8 do list[i] = new("P" .. i, { body = true }) end
		for where, path in PLACES do
			local marker = workspace.Map[path[1]][path[2]][path[3]]
			for _, p in list do t.ok((Net.call("go", p, { to = where }))) end
			for _, p in list do
				local at = p.Character:GetPivot(); stands(p, where)
				local to = (marker.Position - at.Position) * Vector3.new(1, 0, 1)
				t.ok(to.Magnitude < 70 and at.LookVector:Dot(to.Unit) > 0.5, where .. ": he does not see it"); t.near(at.UpVector.Y, 1, 1e-3)
				t.no(Shops.near(p))
			end
			t.breathe()
		end
		for _, p in list do
			t.ok((Net.call("go", p, { to = "shop" })))
			local at = p.Character:GetPivot(); stands(p, "shop"); t.ok(Shops.near(p))
			t.near(((at.Position - Shops.spot(Shops.plot(p), "OwnerSpot").Position) * Vector3.new(1, 0, 1)).Magnitude, 0, 0.01)
			t.ok(at.LookVector:Dot((Shops.spot(Shops.plot(p), "CustomerSpot").Position - at.Position).Unit) > 0.7, "he looks to his customers")
		end
		for i, p in list do Shops.put(p, workspace.Map.Yard["Auction yard"]["Bid stand " .. i]["BidSpot_" .. i].CFrame); stands(p, "bid stand " .. i) end
	end)
	test("nonsense brings nobody anywhere", function()
		local ann = new("Ann", { body = true }); local at = ann.Character:GetPivot()
		for _, word in { "", "Shop", "moon", "__index", "Stage", "auction2", "1" } do t.equal({ Net.call("go", ann, { to = word }) }, { false, "unknown" }, word); t.no(Shops.go(ann, word)) end
		for _, q in { {}, { to = 5 }, { to = true }, { to = {} }, { to = "tools now" }, { to = string.rep("a", 41) } } do t.equal({ Net.call("go", ann, q) }, { false, "bad data" }) end
		t.equal({ Net.call("go", Fake.player("Nobody"), { to = "shop" }) }, { false, "loading" }); t.no(Shops.go(Fake.player("Nobody"), "tools")); t.equal(ann.Character:GetPivot(), at)
		local ben = new("Ben"); for _, where in { "shop", "auction", "stalls", "tools", "daily" } do t.equal(Shops.go(ben, where), true, "also without a character") end; Shops.put(ben, CFrame.new())
		t.equal({ Shops.spot(3, "Nothing"), Shops.spot(9, "OwnerSpot") }, {})
	end)
	test("the place is loaded first, and only the newest trip counts", function()
		local ann, asked = new("Ann", { body = true }), {}
		ann.RequestStreamAroundAsync = function(_, at, seconds) table.insert(asked, { at, seconds }); task.wait(0.15) end
		local at = ann.Character:GetPivot()
		local t0 = os.clock(); Shops.go(ann, "tools"); t.ok(os.clock() - t0 < 0.05, "nobody waits for it"); t.equal(ann.Character:GetPivot(), at, "not yet")
		task.wait(0.05); Shops.go(ann, "daily"); local cf = CFrame.new(20, 0, 60) * CFrame.Angles(0, 1, 0); task.wait(0.05); Shops.put(ann, cf); t.equal(#asked, 3); t.ok(asked[3][1] == cf.Position and asked[3][2] > 0 and asked[3][2] <= 5)
		for _ = 1, 8 do task.wait(0.05); local now = ann.Character:GetPivot(); t.ok(now == at or (now.Position - cf.Position).Magnitude < 5, "an old trip") end
		t.near((ann.Character:GetPivot().Position - cf.Position).Magnitude, 3.5, 1); t.near(ann.Character:GetPivot().LookVector:Dot(cf.LookVector), 1, 1e-4)
		local old = ann.Character; Shops.go(ann, "tools"); ann.Character = body(); task.wait(0.3); t.ok((ann.Character:GetPivot().Position - old:GetPivot().Position).Magnitude > 20, "he got a new character on the way"); old:Destroy()
		local stay = ann.Character:GetPivot(); Shops.go(ann, "shop"); Profiles.leave(ann); task.wait(0.3); t.equal(ann.Character:GetPivot(), stay, "he left on the way")
	end)
	test("somebody who sits on a bench goes alone", function()
		local ann, seat, human, weld = new("Ann", { body = true }), Instance.new("Seat"), Instance.new("Humanoid"), Instance.new("WeldConstraint")
		local root, all = ann.Character.HumanoidRootPart, ann.Character.All
		weld.Part0, weld.Part1, weld.Parent, human.Parent = root, all, root, ann.Character
		root.Anchored, all.Anchored = false, false -- like a real one. Nothing falls while Studio is not playing
		seat.Anchored, seat.CFrame, seat.Parent = true, root.CFrame - Vector3.yAxis * 3, workspace.GameTest
		local bench = seat.CFrame
		seat:Sit(human); t.equal(human.SeatPart, seat)
		Shops.go(ann, "tools"); t.equal(seat.CFrame, bench, "the bench came along"); stands(ann, "tools"); t.equal(seat:FindFirstChild("SeatWeld"), nil)
	end)
	test("the first day begins at the own counter, later everybody arrives at the gate", function()
		local ann, ben, late = new("Ann", { tut = 0, body = true }), new("Ben", { body = true }), body()
		late.Parent = nil
		local cat, gate = new("Cat", { tut = Config.LEARNED - 1, body = late }), ben.Character:GetPivot()
		soon(function() return Shops.near(ann) end, "she is learning"); stands(ann, "Ann"); task.wait(0.3); t.equal(ben.Character:GetPivot(), gate); t.equal(late:GetPivot(), gate, "she is not in the world yet")
		late.Parent = workspace.GameTest; soon(function() return Shops.near(cat) end, "now she is"); stands(cat, "Cat")
	end)
	test("the same with every new character", function() -- he fell into the water, or he comes in before his character
		local came = Instance.new("BindableEvent")
		local ann = new("Ann", { tut = 0, added = came.Event })
		local function again() local old = ann.Character; if old then old:Destroy() end; ann.Character = body(); came:Fire(ann.Character) end
		for i = 1, 2 do again(); t.no(Shops.near(ann)); soon(function() return Shops.near(ann) end, "character " .. i) end
		Profiles.get(ann).tut = Config.LEARNED; again(); local gate = ann.Character:GetPivot(); task.wait(0.4); t.equal(ann.Character:GetPivot(), gate, "he has learned it all")
		Profiles.get(ann).tut = 0; Profiles.leave(ann); again(); task.wait(0.4); t.equal(ann.Character:GetPivot(), gate, "he has left")
		came:Destroy()
	end)
	test("near: in his own shop", function()
		local ann, ben = new("Ann", { body = true }), new("Ben", { body = true }); local plot = Shops.plot(ann)
		local spot = Shops.spot(plot, "InspectSpot").Position
		for by, is in { [0] = true, [Config.CUSTOMERS.near - 1] = true, [Config.CUSTOMERS.near + 1] = false } do ann.Character:PivotTo(CFrame.new(spot + Vector3.new(0, 0, by))); t.equal(Shops.near(ann), is, by) end
		for other = 1, 8 do ann.Character:PivotTo(CFrame.new(Shops.spot(other, "OwnerSpot").Position)); t.equal(Shops.near(ann), other == plot, "in shop " .. other) end
		ann.Character:Destroy(); ann.Character = nil; t.equal(Shops.near(ann), true, "tests have no characters"); Shops.nearInTests = false; t.equal(Shops.near(ann), false)
		t.ok(Shops.near(ben) == false, "he has a character, it stands at the gate")
	end)

	---------------------------------------------------------------- looking closely
	test("looking at my own things", function()
		local ann, ben = new("Ann", { items = { [1] = "boltbot", back = "winklo" } }), new("Ben", { items = { [1] = "rubaduck" } })
		local a, b, his = thing(ann, 1), thing(ann, "back"), thing(ben, 1)
		local function count() local n = 0; for _ in out do n += 1 end return n end
		t.equal({ Net.call("look", Fake.player("Nobody"), { uid = a.uid }) }, { false, "loading" })
		for _, uid in { his.uid, "", "boltbot", "__index" } do t.equal({ Net.call("look", ann, { uid = uid }) }, { false, "gone" }, uid) end
		t.no((Net.call("look", ann, {}))); t.equal(count(), 0)
		local ok, q = Net.call("look", ann, { uid = a.uid }); t.ok(ok); t.equal(q.item, Stock.view(a)); t.equal(out[q.key], { ann, a }); t.equal(Fake.secret(q), nil)
		local _, r = Net.call("look", ann, { uid = b.uid }); t.equal(out[r.key], { ann, b }); t.equal(count(), 1, "the first copy is away")
		local _, s = Net.call("look", ann, { uid = b.uid }); t.ok(out[s.key]); t.equal(count(), 1, "the same thing again"); t.no((Net.call("look", ann, { uid = his.uid }))); t.equal(count(), 1)
		Net.call("look", ben, { uid = his.uid }); t.equal(count(), 2); t.ok((Net.call("lookDone", ann))); t.equal(count(), 1); t.ok((Net.call("lookDone", ann)), "twice"); t.ok((Net.call("lookDone", Fake.player("Nobody")))); t.equal(count(), 1)
		away(ben); t.equal(count(), 0)
	end)
	test("my own tools on my own things", function()
		local ann, ben = new("Ann", { items = { [1] = "boltbot" } }), new("Ben", { items = { [1] = "rubaduck" } })
		local data, item = Profiles.get(ann), Forge.make(rng, { id = "boltbot", fake = true, tier = "Lazy", wear = false })
		item.fake.weight, item.fake.uv, item.fake.serial = true, nil, nil; Stock.add(ann, item)
		local function test(p, uid, tool) return Net.call("lookTest", p, { uid = uid, tool = tool }) end
		t.equal({ test(Fake.player("Nobody"), item.uid, "scale") }, { false, "loading" }); t.equal({ test(ann, item.uid, "scale") }, { false, "You do not have this tool yet!" }); t.equal(item.tested, {})
		data.tools = { scale = true, book = true }
		for _, tool in { "weight", "uv", "hammer", "", "fake" } do t.equal({ test(ann, item.uid, tool) }, { false, "unknown" }, tool) end
		t.equal({ test(ann, item.uid, "lamp") }, { false, "You do not have this tool yet!" }); t.equal({ test(ann, thing(ben, 1).uid, "scale") }, { false, "gone" }); t.equal({ item.tested, thing(ben, 1).tested }, { {}, {} })
		table.clear(Net.log)
		local ok, v = test(ann, item.uid, "scale"); t.ok(ok); t.equal(v.tests, { weight = Rules.weight(Catalog.items.boltbot.weight[2]) }); t.equal({ v.state, v.flaws }, {}, "he has to find out himself what that means"); t.equal(Fake.secret(v), nil)
		t.equal(Fake.sent(Net, ann, "item"), { v }, "all his screens know it")
		local _, both = test(ann, item.uid, "book"); t.equal(both.tests, { weight = v.tests.weight, serial = item.serial }); test(ann, item.uid, "scale"); t.equal(item.tested, { weight = true, serial = true })
		local ok2, late = Net.call("look", ann, { uid = item.uid }); t.ok(ok2); t.equal(late.item.tests, both.tests, "it is still known later")
	end)
	test("Models.off: the map was not touched at all", function() t.equal(news(before, market()), {}); t.equal(shown(1), {}) end)

	---------------------------------------------------------------- the real map, always only for one moment
	local longest = 0
	local function onMap(fn) -- nothing in here may wait. So nobody ever sees it, and the bench can not stop us in the middle
		local t0 = os.clock()
		Models.off = false
		local thread = coroutine.create(function() return xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback(nil, 2) end) end)
		local _, ok, err = coroutine.resume(thread)
		local waited, own = coroutine.status(thread) ~= "dead", nil
		pcall(function() allAway(); own = news(short, market(true)) end)
		putBack()
		Models.off = true
		longest = math.max(longest, os.clock() - t0)
		if waited then error("something waits in there", 0) end
		if not ok then error(err, 0) end
		t.equal(own, {}, "Shops did not put everything back")
	end
	for round in LEVELS do test("all buildings, round " .. round, function() onMap(function()
		checkAll(true)
		for i = 1, 8 do
			local level = LEVELS[(i + round) % #LEVELS + 1]
			new("P" .. i, { shop = level, items = goods(level), body = true })
			checkAll(true)
		end
		for i, p in here do
			Shops.go(p, "shop"); t.ok(Shops.near(p)); stands(p, "shop of " .. i)
			t.equal(workspace:GetAttribute("Shop" .. Shops.plot(p)) or 2, Profiles.get(p).shop, "the camera of the devices"); t.equal(STREET["Shop " .. Shops.plot(p)]:GetAttribute("BuiltAt"), nil, "he only came back, nothing is built")
		end
		for _, i in { 3, 7, 1 } do away(here[i]); checkAll(true) end
		for i = 1, 3 do new("Q" .. i, { shop = LEVELS[i % #LEVELS + 1], items = { [2] = "splashtle" } }); checkAll(true) end
	end) end) end
	test("the bigger shop falls into place around its owner", function() onMap(function()
		local ann, ben, t0 = new("Ann", { coins = BIG, items = { [2] = "boltbot", [4] = "winklo" }, body = true }), new("Ben", { coins = BIG, body = true }), workspace:GetServerTimeNow()
		local plot = Shops.plot(ann); local small, old = STREET["Shop " .. plot], Shops.spot(plot, "ShelfSlot_2")
		t.equal({ small:GetAttribute("Level"), Shops.spot(plot, "ShelfSlot_5"), Shops.spot(plot, "PedestalSlot_1") }, { 1 })
		Shops.go(ann, "shop"); ann.Character:PivotTo(ann.Character:GetPivot() + Vector3.new(0, 0, 9)); Shops.go(ben, "auction"); local far = ben.Character:GetPivot()
		local house; for _, x in SPARE:GetChildren() do if x.Name == small.Name and x:GetAttribute("Level") == 2 then house = x end end
		house.Parent = nil; local answer = { Net.call("upgrade", ann) }; house.Parent = SPARE -- a version of the market without this building
		t.equal(answer, { false, "This shop is not ready yet!" }); t.equal({ Shops.level(ann), Stock.coins(ann) }, { 1, BIG })
		t.ok((Net.call("upgrade", ann))); t.ok((Net.call("upgrade", ben))); checkAll(true)
		local big = STREET["Shop " .. plot]; t.ok(big ~= small and small.Parent == SPARE); t.equal(workspace:GetAttribute("Shop" .. plot), 2)
		t.ok(math.abs(big:GetAttribute("BuiltAt") - t0) < 5); t.ok(Shops.spot(plot, "ShelfSlot_2") ~= old, "a new building, new places"); t.equal(Shops.spot(plot, "PedestalSlot_1"), big.PedestalSlot_1.CFrame)
		stands(ann, "Ann"); t.near((ann.Character:GetPivot().Position - Shops.spot(plot, "OwnerSpot").Position).Magnitude, 3.5, 1, "or a wall of it would stand in him"); t.equal(ben.Character:GetPivot(), far, "he was not at home")
		Shops.build(plot, 1); t.equal(STREET["Shop " .. plot], small); t.ok(small:GetAttribute("BuiltAt")); Shops.build(plot, 2); checkAll(true); Shops.build(plot, 7); checkAll(true)
		for level = 3, #LEVELS do -- and on until the biggest one, his things move along
			Stock.earn(ann, Config.SHOP[level].price, "gift"); t.ok((Net.call("upgrade", ann))); checkAll(true); stands(ann, "level " .. level)
			t.equal({ STREET["Shop " .. plot]:GetAttribute("Level"), workspace:GetAttribute("Shop" .. plot) }, { level, level }); t.ok(Shops.spot(plot, "ShelfSlot_" .. Config.SHOP[level].slots)); t.ok(Shops.spot(plot, "PedestalSlot_" .. Config.SHOP[level].stands))
		end
	end) end)
	test("a busy day: the shelves always show what Stock says", function() onMap(function()
		local seats, did, to = {}, {}, { "back", "auction" }
		for i = 1, Config.SHOP[#LEVELS].slots do table.insert(to, i) end
		for i = 1, Config.SHOP[#LEVELS].stands do table.insert(to, STAND + i) end
		for turn = 1, 260 do
			local seat = rng:NextInteger(1, 5)
			local p, what = seats[seat], rng:NextNumber()
			if not p then seats[seat] = new("T" .. turn, { shop = LEVELS[rng:NextInteger(1, #LEVELS)], coins = Config.SHOP[#LEVELS].price + 5000, items = { [1] = "boltbot", [4] = "winklo", back = "rubaduck" } }); what = "come"
			else
				local mine = {}
				for _, item in Stock.items(p) do table.insert(mine, item) end
				table.sort(mine, function(a, b) return a.uid < b.uid end)
				local item = mine[1] and mine[rng:NextInteger(1, #mine)]
				if what < 0.05 then away(p); seats[seat] = nil; what = "leave"
				elseif what < 0.08 then what = "upgrade " .. tostring((Net.call("upgrade", p)))
				elseif what < 0.25 or not item then if Stock.free(p) > 0 then Stock.add(p, Forge.make(rng, { id = Rules.one(rng, Catalog.launch) })) end; what = "add"
				elseif what < 0.65 then what = "move " .. tostring((Stock.move(p, item.uid, Rules.one(rng, to), rng:NextNumber() < 0.5 and rng:NextInteger(1, 3000) or nil)))
				elseif what < 0.72 then what = "shelve " .. tostring((Net.call("shelve", p, { uid = item.uid })))
				elseif what < 0.88 then what = "price " .. tostring((Net.call("price", p, { uid = item.uid, price = rng:NextInteger(1, 30000) })))
				elseif what < 0.95 then what = "claim " .. tostring((Net.call("claim", p, { uid = item.uid, what = Rules.one(rng, Config.SEEN) })))
				else Stock.remove(p, item.uid); what = "remove" end
			end
			did[what] = (did[what] or 0) + 1
			checkAll(true)
		end
		t.log("a busy day", did); for _, what in { "come", "leave", "upgrade true", "add", "move true", "shelve true", "price true", "claim true", "remove" } do t.ok(did[what], "it never happened: " .. what) end
	end) end)
	test("everything is as it was before", function()
		t.equal(news(before, market()), {}); t.equal(Bus.errors, 0)
		for _, q in Net.log do local s = Fake.secret(q[3]); if s then t.ok(false, q[2] .. s) end end
		t.log(string.format("the longest moment on the real map: %.2f seconds", longest))
	end)
end
