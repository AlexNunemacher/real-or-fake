-- the door for testing does what it says on the real server, and is shut when nobody plays
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Net, Fake, World = require(Game.Config), require(Game.Net), require(script.Parent.Fake), require(script.Parent.World)
	local Door, Profiles, Stock, Offers = require(Server.Door), require(Server.Profiles), require(Server.Stock), require(Server.Offers)
	function Offers.owns() return false end -- nobody asks Roblox here
	local w = World.new(t, { seed = 2 })
	t.test("nobody is here", function() t.equal(Door.open("coins 5"), "nobody is here") end)
	local me = w:beginner("Ann", World.KID)
	me.busy = math.huge -- he does nothing by himself
	local ann, data = me.player, me.data
	local function sent(name) local list = Fake.sent(Net, ann, name) return list[#list] end -- what he has heard since the last step
	local function seller() -- who stands at his counter or goes there
		for _, f in w.m.Live.shop(w.m.Shops.plot(ann)).Folk:GetChildren() do
			if f:GetAttribute("Role") == "seller" and f:GetAttribute("Spot") ~= "out" then return f:GetAttribute("Look") end
		end
		return nil
	end
	w:run(2)

	t.test("coins and things", function()
		t.equal(Door.open("coins 700"), "Ann: done"); t.equal(Stock.coins(ann), Config.START.coins + 700)
		Door.open("coins"); t.equal(Stock.coins(ann), Config.START.coins + 1700)
		Door.open("item boltbot"); Door.open("item winklo Good")
		local real, fake = 0, 0
		for _, item in Stock.items(ann) do if item.fake then fake += 1; t.equal({ item.id, item.fake.tier }, { "winklo", "Good" }) else real += 1; t.equal(item.id, "boltbot") end end
		t.equal({ real, fake }, { 1, 1 })
		t.equal(Door.open("item nothing"), "Ann: there is no such thing"); t.equal(Door.open("item boltbot Super"), "Ann: there is no such thing")
	end)
	t.test("tools and shops", function()
		Door.open("tools"); for _, q in Config.TOOLS do t.ok(data.tools[q.id], q.id) end
		Door.open("shop"); t.equal(data.shop, 2)
	end)
	t.test("wishes with fields", function()
		local got
		Net.handle("echo", { act = "word", price = "int" }, function(_, x) got = x return true, 5 end)
		t.equal(Door.open('wish echo {"act": "offer", "price": 7}'), "Ann: true 5"); t.equal(got, { act = "offer", price = 7 })
		t.equal(Door.open("wish echo {x"), "Ann: the fields are no JSON")
	end)
	t.test("offers without paying", function()
		t.equal(Door.open("offer coins"), "Ann: there is no such offer"); t.equal(Door.open("offer kit"), "Ann: done"); t.ok(Offers.has(ann, "kit"))
		Door.open("offer thunder"); t.equal(Offers.look(ann, "fx"), "thunder"); Door.open("offer throws5"); t.equal(data.extra.throws, 10)
	end)
	t.test("an order nobody knows", function() t.equal(Door.open("fly"), "I do not know: fly") end)
	t.test("an order for only one of them", function()
		local coins = Stock.coins(ann)
		t.equal(Door.open("Bob: coins 50"), "nobody is here"); t.equal(Stock.coins(ann), coins)
		t.equal(Door.open("Ann: coins 50"), "Ann: done"); t.equal(Stock.coins(ann), coins + 50)
	end)

	t.test("the lesson, with the step that somebody wants to see", function()
		local function step(order) Door.open(order); t.equal(ann:GetAttribute("Learning"), true); w:run(1); return me.tut and me.tut.step end
		t.equal(step("lesson 2"), "buy"); t.equal(data.tut, 1)
		t.equal(step("lesson"), "robot"); t.equal(data.tut, 0)
		t.equal(step("lesson 9"), "auction"); t.equal(step("lesson x"), "robot")
		t.equal(me.me.first, Profiles.new().first, "his device knows that everything is new")
	end)
	t.test("learned: nothing of the first visit is left, wherever he was", function()
		local function over(where)
			t.equal(Door.open("learned"), "Ann: done", where)
			w:run(1)
			t.equal({ data.tut, data.first.guests, data.first.believed }, { Config.LEARNED, 2, true }, where)
			t.equal({ me.me.tut, me.me.first, me.me.hints }, { data.tut, data.first, data.hints }, where .. ": his device")
			for _, id in Config.HINTS do t.equal(data.hints[id], true, where .. ": the hint " .. id) end
			t.equal(me.tut, nil, where); t.equal(ann:GetAttribute("Learning"), nil, where)
			w:run(5); t.ok(seller(), where .. ": the customers come")
		end
		over("in the lesson")
		Door.open("lesson 1"); w:run(1); Door.open('wish tut {"act":"skip"}'); w:run(1)
		t.equal({ data.first.guests, seller() }, { 0, "dog_3" }, "the first arranged customer is here")
		Door.open("learned"); w:run(0.4); t.equal(seller(), nil, "he is gone at once")
		over("with his first customers"); over("a second time")
	end)
	t.test("all hints once more", function()
		t.equal(Door.open("hints"), "Ann: done"); w:run(0.2)
		t.equal({ data.hints, me.me.hints }, { {}, {} })
	end)
	t.test("the first auction is over, as often as somebody wants to see that", function()
		for _ = 1, 2 do
			local throws = data.extra.throws
			data.extra.nights = 4
			Door.open("night"); t.equal(data.extra.nights, 1); t.equal(data.extra.throws, throws + Config.SHOW.gift); w:run(0.2); t.equal(me.me.extra.nights, 1, "his device")
		end
	end)
	t.test("back after some hours", function()
		for uid in table.clone(Stock.items(ann)) do Stock.remove(ann, uid) end
		t.equal(Door.open("away 1"), "Ann: nothing to tell"); t.equal(sent("away"), nil)
		t.equal(Door.open("away 3"), "Ann: 0 sold, 0 came back"); t.equal(sent("away").hours, 3)
		Door.open("item boltbot"); local uid = next(Stock.items(ann)); t.ok(Stock.move(ann, uid, 1, 60))
		t.equal(Door.open("away"), "Ann: 1 sold, 0 came back"); t.equal({ sent("away").hours, sent("away").coins }, { 8, 60 })
		Door.open("away -5"); Door.open("away 1e300"); t.equal(sent("away").hours, 1000)
	end)
	t.test("a card with some marks, and he may guess once more", function()
		local full, throws = data.card.full, data.extra.throws
		t.equal(Door.open("daily"), "Ann: done"); t.equal({ #sent("daily").card.marks, sent("daily").done }, { Config.DAILY.days - 1, false })
		Door.open("wish daily"); t.equal(Door.open('wish vote {"fake":true}'), "Ann: true (table)")
		t.equal({ data.card.full, data.extra.throws }, { full + 1, throws + Config.DAILY.throws }, "it is full now")
		Door.open("daily 2"); t.equal({ #data.card.marks, data.daily }, { 2, nil }); Door.open("daily 0"); t.equal(#data.card.marks, 0)
		Door.open("daily 99"); t.equal(#data.card.marks, Config.DAILY.days)
	end)
	t.test("the next part of the day", function()
		local phase = w.phase
		t.equal(Door.open("next"), "next"); w:run(0.4); t.ok(w.phase ~= phase, w.phase)
	end)
	t.test("shut in Edit", function()
		local coins = Stock.coins(ann)
		Door.start()
		workspace:SetAttribute("Do", "coins 1000000"); task.wait(0.1)
		t.equal(Stock.coins(ann), coins); workspace:SetAttribute("Do", nil)
	end)
	t.equal(w.m.Bus.errors, 0)
end
