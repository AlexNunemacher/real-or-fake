-- the four stalls. Uses the real map, but only looks at it
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Catalog, Rules, Net, Fake = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net), require(script.Parent.Fake)
	local Bus, Live, Store, Profiles, Stock, Models, Desk = require(Server.Bus), require(Server.Live), require(Server.Store), require(Server.Profiles), require(Server.Stock), require(Server.Models), require(Server.Desk)
	Store.memory()
	Models.off = true
	local hidden, tags, lying = {}, {}, {}
	Models.hide = function(x, is) if is then table.insert(hidden, x) end end
	Models.tag = function(x, price) tags[x] = price end
	Models.light = function(item, parent, cf) local m = Instance.new("Model"); m.Parent = parent; lying[m] = { item, cf }; m.Destroying:Connect(function() lying[m] = nil end) return m end
	Models.give = function() return "k" end
	Models.drop = function() end
	local Stalls = require(Server.Stalls)
	Stalls.rng = Random.new(6)
	Live.start(); Stock.start(); require(Server.Shops).start(); Desk.start(1000); Stalls.start(1000); Profiles.start()
	local now, day = 1000, 0
	local function run(seconds) for _ = 1, math.floor(seconds * 5 + 0.5) do now += 0.2; Desk.step(now); Stalls.step(now) end end
	local function morning() day += 1; Bus.fire("phase", "Shop", now + 165, day) end
	run(0.2); morning()
	local function new(name) local p = Fake.player(name); Profiles.enter(p); Profiles.get(p).coins = 50000 return p end
	local function at(name, i) return Live.stall(name)[tostring(i)]:GetAttributes() end
	local function wish(p, act, more) local q = more or {}; q.act = act return Net.call("deal", p, q) end
	local function lookAt(p, name, i) return Net.call("stall", p, { stall = name, slot = i }) end
	local function last(p, what) local v = Fake.sent(Net, p, what) return v[#v] end
	local function find(want) -- a place with something real or fake
		for _, name in Live.stalls do for i = 1, 6 do
			for _, q in lying do
				local spot = workspace.Map.Stalls["Stall " .. name]["PickSlot_" .. i]
				if q[2] == spot.CFrame and (q[1].fake ~= nil) == want then return name, i, q[1] end
			end
		end end
		return nil
	end
	local function count() local n = 0; for _ in lying do n += 1 end return n end

	t.test("the map", function()
		t.equal(#hidden, 24, "all example goods are away"); local n = 0; for x, price in tags do n += 1; t.equal(x.Name, "PriceTag"); t.ok(price > 0) end
		t.equal(n, 24); t.equal(count(), 24)
		for _, x in hidden do t.near(x:GetPivot().Position.Y, 3.8, 0.1) end
	end)
	t.test("thirty mornings", function()
		local special, fakes, levels = 0, 0, {}
		for _ = 1, 30 do
			morning(); local stars = 0
			for _, name in Live.stalls do
				local many = {}
				for i = 1, 6 do
					local q = at(name, i); local c = Catalog.items[q.Id]; local v = Rules.price(q.Id)
					many[q.Id] = (many[q.Id] or 0) + 1
					t.ok(table.find(Config.STALL.families[name], c.family), name .. " sells " .. q.Id); t.ok(c.launch ~= false); t.no(q.Sold)
					t.ok(q.Price >= v * Config.STALL.price[1] - Rules.step(v) and q.Price <= v * Config.STALL.price[2] + Rules.step(v), q.Id .. " for " .. q.Price)
					if q.Special then stars += 1; levels[c.level] = (levels[c.level] or 0) + 1; t.ok(c.level ~= "Common") else t.equal(c.level, "Common") end
				end
				for id, k in many do t.ok(k <= 2, k .. " x " .. id) end
			end
			t.equal(stars, 1); special += stars; t.equal(count(), 24, "nothing old lies there")
			for _, q in lying do if q[1].fake then fakes += 1 end; t.no(q[1].odd) end
		end
		t.log("special things in 30 days", levels); t.log("fakes of 720", fakes); t.ok(fakes > 190 and fakes < 310)
	end)
	t.test("wrong wishes", function()
		local ann = new("Ann")
		for _, name in { "Tools", "Snacks", "Everything", "", "toys" } do t.equal({ lookAt(ann, name, 1) }, { false, "unknown" }) end
		for _, i in { 0, 7, 1e9 } do t.equal({ lookAt(ann, "Toys", i) }, { false, "unknown" }) end
		t.no((lookAt(ann, "Toys", 1.5))); t.no((lookAt(ann, "Toys", -1))); t.no((Net.call("stall", ann, { stall = "Toys" })))
		t.equal({ lookAt(Fake.player("No"), "Toys", 1) }, { false, "loading" })
		ann:SetAttribute("Learning", true); t.equal({ lookAt(ann, "Toys", 1) }, { false, "Finish your first day first!" }); t.equal(Desk.deal(ann), nil); ann:SetAttribute("Learning", nil)
		t.ok((lookAt(ann, "Toys", 1))); t.equal({ lookAt(ann, "Lost", 1) }, { false, "busy" }); wish(ann, "refuse"); t.ok((lookAt(ann, "Lost", 1))); Profiles.leave(ann)
	end)
	t.test("the price stands on the tag and never moves", function()
		local ben = new("Ben"); local name, i, item = find(true)
		t.ok((lookAt(ben, name, i))); local v = last(ben, "deal")
		t.equal({ v.kind, v.ask, v.fixed, v.hearts, v.id }, { "stall", at(name, i).Price, true, 2, item.id }); t.ok(v.who)
		t.equal({ wish(ben, "offer", { price = v.ask }) }, { false, "The price is fixed!" })
		local bad; for _, what in Config.SEEN do if item.fake[what] then bad = what end end
		t.ok((wish(ben, "wrong", { what = bad }))); t.equal(last(ben, "deal").ask, v.ask)
		local before = Stock.coins(ben); t.ok((wish(ben, "stamp")))
		local over = last(ben, "deal").over; t.equal({ over.how, over.truth }, { "sent", "fake" }); t.equal(Stock.coins(ben) - before, Rules.round(Rules.price(item.id) * Config.STALL.bounty))
		t.equal(at(name, i).Sold, true); t.equal(count(), 23); t.no((lookAt(ben, name, i))); Profiles.leave(ben)
	end)
	t.test("nobody hears the truth while it stays there", function()
		morning(); local cat = new("Cat"); local name, i, item = find(false)
		t.ok((lookAt(cat, name, i))); wish(cat, "refuse"); local o = last(cat, "deal").over; t.equal({ o.how, o.truth, o.tier, o.flaws }, { "refused", nil, nil, nil })
		t.ok((lookAt(cat, name, i))); wish(cat, "wrong", { what = "count" }); t.equal(last(cat, "deal").hearts, 1); wish(cat, "refuse")
		t.ok((lookAt(cat, name, i % 6 + 1))); t.equal(last(cat, "deal").hearts, 1, "the same keeper remembers")
		Profiles.leave(cat); Profiles.enter(cat); t.ok((lookAt(cat, name, i))); t.equal(last(cat, "deal").hearts, 1, "also after leaving the server")
		Desk.close(cat); wish(cat, "buy"); t.ok((lookAt(cat, name, i))); wish(cat, "wrong", { what = "color" }); o = last(cat, "deal").over; t.equal({ o.how, o.truth }, { "left", nil })
		local ok, why = lookAt(cat, name, i); t.no(ok); t.ok(string.find(why, "omorrow"), why); t.no((lookAt(cat, name, i % 6 + 1)))
		local other = name == "Toys" and "Lost" or "Toys"; t.ok((lookAt(cat, other, 1))); t.equal(last(cat, "deal").hearts, 2); run(91); t.equal(last(cat, "deal").over.how, "time")
		t.equal(at(name, i).Sold, false); morning(); t.ok((lookAt(cat, name, i)), "a new day"); t.equal(last(cat, "deal").hearts, 2); t.ok(item); Profiles.leave(cat)
	end)
	t.test("the cross in the window: he can look at something else, the keeper remembers the hearts", function()
		morning(); local ina = new("Ina"); local name, i, item = find(false)
		t.ok((lookAt(ina, name, i))); wish(ina, "wrong", { what = "count" }); t.ok((wish(ina, "aside")))
		t.equal(last(ina, "deal"), false); t.equal(Desk.deal(ina), nil); t.equal(at(name, i).Sold, false)
		t.ok((lookAt(ina, name, i % 6 + 1))); t.equal(last(ina, "deal").hearts, 1); t.ok((wish(ina, "aside")))
		t.ok((lookAt(ina, name, i))); t.ok((wish(ina, "buy"))); t.ok(Stock.get(ina, item.uid)); Profiles.leave(ina)
	end)
	t.test("two people look at the same thing", function()
		morning(); local dan, eva = new("Dan"), new("Eva"); local name, i, item = find(false)
		t.ok((lookAt(dan, name, i))); t.ok((lookAt(eva, name, i))); wish(eva, "wrong", { what = "label" })
		t.ok((wish(dan, "buy"))); t.ok(Stock.get(dan, item.uid)); t.equal(item.from, "stall")
		t.equal(last(eva, "deal"), false); t.equal(Desk.deal(eva), nil); t.equal({ wish(eva, "buy") }, { false, "late" }); t.equal(Stock.items(eva), {}); t.equal(#Fake.sent(Net, eva, "toast"), 1)
		t.no((lookAt(eva, name, i))); t.ok((lookAt(eva, name, i % 6 + 1))); t.equal(last(eva, "deal").hearts, 1, "her heart is still gone")
		morning(); t.equal(last(eva, "deal"), false, "a new day in the middle of a talk"); t.equal(Desk.deal(eva), nil); Profiles.leave(dan); Profiles.leave(eva)
	end)
	t.test("no coins, no room", function()
		local fox = new("Fox"); Profiles.get(fox).coins = 5; lookAt(fox, "Toys", 1)
		t.equal({ wish(fox, "buy") }, { false, "Not enough coins!" }); Stock.earn(fox, 9000, "gift")
		for n = 1, 8 do Stock.add(fox, require(Server.Forge).make(Stalls.rng, { id = "boltbot" })) end
		t.equal({ wish(fox, "buy") }, { false, "Your back room is full!" }); t.equal(at("Toys", 1).Sold, false); Profiles.leave(fox)
	end)
	t.test("who walks away ends the talk", function()
		local gus = Fake.player("Gus"); local body = Instance.new("Model"); local p = Instance.new("Part"); p.Anchored = true; p.Parent = body; body.PrimaryPart = p; body.Parent = workspace.GameTest
		local spot = workspace.Map.Stalls["Stall Toys"].PickSlot_1.Position
		body:PivotTo(CFrame.new(spot + Vector3.new(0, 0, 35))); gus.Character = body; Profiles.enter(gus)
		t.equal({ lookAt(gus, "Toys", 1) }, { false, "Go to the stall first!" }); body:PivotTo(CFrame.new(spot + Vector3.new(0, 0, 6))); t.ok((lookAt(gus, "Toys", 1))); wish(gus, "wrong", { what = "worn" })
		local left = last(gus, "deal").hearts
		body:PivotTo(CFrame.new(spot + Vector3.new(0, 0, 35))); run(0.4); t.ok(Desk.deal(gus)); body:PivotTo(CFrame.new(spot + Vector3.new(0, 0, 60))); run(0.4); t.equal(Desk.deal(gus), nil)
		body:PivotTo(CFrame.new(spot)); t.ok((lookAt(gus, "Toys", 1))); t.equal(last(gus, "deal").hearts, left); Profiles.leave(gus)
	end)
	t.test("the special thing never lies in the same place as the day before", function()
		local before
		for _ = 1, 150 do
			morning(); t.breathe()
			local now
			for _, name in Live.stalls do for i = 1, 6 do if at(name, i).Special then now = name .. " " .. i end end end
			t.ok(now); t.ok(now ~= before, now); before = now
		end
	end)
	t.test("nothing secret, no trouble", function()
		for _, q in Net.log do local s = Fake.secret(q[3]); if s then t.ok(false, q[2] .. s) end end
		t.equal(Bus.errors, 0)
	end)
end
