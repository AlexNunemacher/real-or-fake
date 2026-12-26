--[[
	What the creator page gets to hear.
	1  A whole server with eight quick players: are these more events than Roblox takes?
	2  Every number by itself. Here only Stats hears what the test tells: tell("sold", player, ...)
]]
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Fake, World = require(Game.Config), require(script.Parent.Fake), require(script.Parent.World)
	local Bus, Stats, Stock, Profiles = require(Server.Bus), require(Server.Stats), require(Server.Stock), require(Server.Profiles)
	local ears, hello = {}, nil -- what Stats listens to, and what it does when a device is ready
	local start, on, answer = Stats.start, Bus.on, Bus.hello
	function Stats.start(...)
		Bus.on = function(event, fn) ears[event] = ears[event] or {}; table.insert(ears[event], fn); return on(event, fn) end
		Bus.hello = function(key, fn) hello = fn; answer(key, fn) end
		start(...)
		Bus.on, Bus.hello = on, answer
	end
	local function tell(event, ...) for _, fn in ears[event] do fn(...) end end

	t.test("a full server: in its busiest minute less than half of what Roblox takes", function()
		local times, make, w = {}, Fake.player, nil
		Stats.send = function() table.insert(times, w.now) end
		w = World.new(t, { seed = 3 })
		Fake.player = function(...) local p = make(...); Stats.joined(p); return p end -- the world only knows people whose saved game is there
		for i = 1, Config.PLOTS do if i % 2 == 0 then w:beginner("New" .. i, World.SHARP) else w:add("Old" .. i, World.SHARP) end end
		Fake.player = make
		w:run(Config.DAY.LENGTH + 60)
		local most, first = 0, 1
		for i, when in times do
			while times[first] <= when - 60 do first += 1 end
			most = math.max(most, i - first + 1)
		end
		t.log(string.format("events of a full server: %d in its busiest minute, %d on average", most, #times / (w.now - times[1]) * 60))
		t.ok(#times > 300, "the world is asleep"); t.ok(most < (120 + 20 * Config.PLOTS) / 2, most .. " are too many")
		for _, me in table.clone(w.players) do w:leave(me) end
	end)

	local sent = {}
	local function events() local out = table.clone(sent); table.clear(sent); return out end -- everything since the last time
	Stats.send = function(kind, player, ...) table.insert(sent, { kind, player.Name, ... }) end
	local function custom(name, value, ...) -- as it has to arrive
		local fields = {}
		for i, v in { ... } do fields["CustomField0" .. i] = v end
		return { "LogCustomEvent", "Ann", name, value, fields }
	end
	local STEPS = { "joined", "ready", "serve", "pointed", "robot", "shelf", "buy", "lot", "auction", "open", "guest1", "guest2", "night" }
	local function step(name) return { "LogOnboardingFunnelStepEvent", "Ann", table.find(STEPS, name), name } end
	local function reach(ann, name) -- this happens in the game
		if name == "joined" then Stats.joined(ann) elseif name == "ready" then hello(ann)
		elseif name == "guest1" or name == "guest2" then tell("guest", ann, tonumber(string.sub(name, 6)))
		elseif name == "serve" or name == "pointed" or name == "open" or name == "night" then tell(name, ann, 1)
		else Stats.step1(ann, name) end
	end
	local function only(list) -- the steps of the first visit in it
		local out = {}
		for _, q in list do if q[1] == "LogOnboardingFunnelStepEvent" then table.insert(out, q) end end
		return out
	end
	local function come(change) -- somebody with this saved game, his device is ready
		local ann, data = Fake.player("Ann"), Profiles.new()
		if change then change(data) end
		tell("ready", ann, data); hello(ann)
		events()
		return ann
	end

	t.test("the first visit: every step once and in this order, also when things happen again", function()
		local ann = Fake.player("Ann")
		for i, name in STEPS do
			if i == 2 then tell("ready", ann, Profiles.new()) end
			reach(ann, name)
			t.equal(only(events()), { step(name) }, name)
			for k = 2, i do reach(ann, STEPS[k]) end
			t.equal(only(events()), {}, name .. " again")
		end
		ann = come(); reach(ann, "robot"); t.equal(events(), { step("robot") }); reach(ann, "pointed"); reach(ann, "serve"); t.equal(events(), {}, "a step that comes later than the next one is not told: Roblox has counted it already")
	end)
	t.test("who comes back goes on where he was", function()
		local function first(more) return function(data) data.tut = Config.LEARNED; data.first.lot, data.first.gift = 2, true; for k, v in more do data.first[k] = v end end end
		for _, q in { -- his saved game, the next step that is news
			{ function(data) data.tut = 1 end, "shelf" }, { function(data) data.tut = 2 end, "lot" }, { function(data) data.tut, data.first.lot = 2, 1 end, "auction" }, { function(data) data.tut = 4 end, "lot" }, -- 4: from the old lesson
			{ first({}), "open" }, { first({ open = true }), "guest1" }, { first({ guests = 1 }), "guest2" }, { first({ open = true, guests = 2 }), "night" },
			{ function(data) Profiles.learned(data); data.extra.nights = 3 end },
		} do
			local ann, news = come(q[1]), {}
			for i, name in STEPS do if i > 2 then reach(ann, name); for _, x in only(events()) do table.insert(news, x[4]) end end end
			t.equal(news, q[2] and table.move(STEPS, table.find(STEPS, q[2]), #STEPS, 1, {}) or {}, q[2])
		end
	end)
	t.test("how long he waits for the game, and who does not wait", function()
		local ann = Fake.player("Ann")
		Stats.joined(ann); tell("ready", ann, Profiles.new()); events(); hello(ann)
		t.equal(events(), { step("ready"), custom("Loaded", 0) }); hello(ann); Stats.gone(ann); t.equal(events(), {}, "once")
		ann = Fake.player("Ann"); Stats.joined(ann); events(); Stats.gone(ann); t.equal(events(), { custom("Gone", 0) }, "his saved game was not there yet"); Stats.gone(ann); t.equal(events(), {})
		ann = Fake.player("Ann"); Stats.joined(ann); tell("ready", ann, Profiles.new()); events()
		Stats.gone(ann); tell("leaving", ann); t.equal(events(), { custom("Gone", 0), custom("Left", 0, "fine", "joined") }, "his game was there, but not his device")
	end)
	t.test("skip, hint, card", function()
		local ann = come()
		Stats.skip(ann, "buy"); Stats.hint(ann, "bell"); tell("card", ann, true, 4, false); tell("card", ann, false, 5, true)
		t.equal(events(), { custom("Skip", 1, "buy"), custom("Hint", 1, "bell"), custom("Card", 4), custom("Card", 5) })
	end)
	t.test("back again: after how many hours, and what stands on his shelf", function()
		for _, q in { { 0, 0, "empty" }, { 3599, 0, "empty" }, { 3600, 1, "some" }, { 26 * 3600, Config.SHOP[2].slots - 1, "some" }, { 80 * 3600, Config.SHOP[2].slots, "full" }, { -500, 1, "some" } } do
			local ann, data = Fake.player("Ann"), Profiles.learned(Profiles.new())
			data.left, data.shop, data.extra.nights = Profiles.time() - q[1], 2, 1
			for i = 1, q[2] do data.items["x" .. i] = { uid = "x" .. i, id = "boltbot", at = i, price = 100 } end
			data.items.y = { uid = "y", id = "boltbot", at = "back" }
			tell("ready", ann, data)
			t.equal(events(), { custom("Back", math.max(q[1] // 3600, 0), q[3]) })
		end
		tell("ready", Fake.player("Ann"), Profiles.new()); t.equal(events(), {}, "he is here for the first time")
	end)
	t.test("talks and calls", function()
		local ann = come()
		local fake, real, odd = { id = "boltbot", fake = { tier = "Good" } }, { id = "winklo" }, { id = "winklo", odd = "count" }
		tell("over", ann, { item = fake, over = { how = "sent" } }); t.equal(events(), { custom("Talk", 1, "sent", "Good", "Common") })
		tell("called", ann, false, real, "lot"); t.equal(events(), { custom("Call", 0, "lot", "real", "Common") })
		tell("called", ann, true, odd, "daily"); t.equal(events(), { custom("Call", 1, "daily", "Factory Error", "Common") })
		tell("fooled", ann, fake, 4); tell("rank", ann, 2); t.equal(events(), { custom("Fooled", 4, "Good", "Common"), custom("Rank", 2) })
	end)
	t.test("nearly never wrong: 40 calls on one visit, at most one of them wrong. Told once", function()
		local ann = come()
		local function calls(n, wrong) -- so many more calls, the first ones wrong -> what is told
			for i = 1, n do tell("called", ann, i > wrong, { id = "boltbot" }, "lot") end
			local out = {}
			for _, q in events() do if q[3] == "NeverWrong" then table.insert(out, q) end end
			return out
		end
		local function again() tell("leaving", ann); tell("ready", ann, Profiles.new()) end
		t.equal(calls(39, 1), {}); t.equal(calls(1, 0), { custom("NeverWrong", 40) }); t.equal(calls(100, 0), {}, "only once")
		again(); t.equal(calls(39, 0), {}, "a new visit begins at 0"); t.equal(calls(1, 0), { custom("NeverWrong", 40) })
		again(); t.equal(calls(40, 2), {}); t.equal(calls(300, 0), {}, "wrong twice: a good player")
		tell("leaving", ann); t.equal(calls(50, 0), {}, "somebody who is not here")
	end)
	t.test("the evenings, what costs Robux, and who goes home", function()
		local ann = come()
		tell("offer", ann, "kit", "asked"); t.equal(events(), { custom("Offer", 1, "kit", "asked") })
		tell("night", ann, 5); t.equal(events(), { step("night"), custom("Night", 5) }); tell("night", ann, 2); t.equal(events(), { custom("Night", 2) })
		tell("leaving", ann); t.equal(events(), { custom("Left", 0, "fine", "night") }); tell("leaving", ann); t.equal(events(), {}, "nobody leaves twice")
		local fake = { id = "winklo", fake = { tier = "Good" } }
		for _, how in { "returned", "laughed", "auction", "customer" } do
			ann = come(function(data) data.tut = 1 end)
			if how == "returned" or how == "laughed" then tell(how, ann, fake) else tell("bought", ann, fake, 60, how) end
			tell("leaving", ann); t.equal(events(), { custom("Left", 0, how == "customer" and "fine" or "fooled", "robot") }, how) -- from a customer he does not know it yet
		end
	end)
	t.test("coins, with the reason", function()
		local ann = Fake.player("Ann")
		Profiles.enter(ann); events()
		Stock.earn(ann, 50, "shopper"); Stock.pay(ann, 120, "tool"); t.no(Stock.pay(ann, 9999, "tool"))
		t.equal(events(), {
			{ "LogEconomyEvent", "Ann", Enum.AnalyticsEconomyFlowType.Source, "Coins", 50, 350, "shopper" },
			{ "LogEconomyEvent", "Ann", Enum.AnalyticsEconomyFlowType.Sink, "Coins", 120, 230, "tool" },
		})
		Profiles.leave(ann)
	end)
	t.equal(Bus.errors, 0)
end
