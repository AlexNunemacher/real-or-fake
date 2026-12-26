-- The first lesson on the device: every moment of its three steps with its sentence and its hand, coming back, the card before the small auction, SKIP, and what is left at the end.
-- The messages of the server are sent by hand
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device, Walls, Plate = require(script.Parent.Device), require(script.Parent.Walls), require(script.Parent.Plate)

return function(t)
	local Config, Lines, Net = require(Game.Config), require(Game.Lines), require(Game.Net)
	local COACH, SAY = Config.COACH, Lines.lesson
	COACH.act, COACH.think, COACH.word, COACH.stuck = 0.2, 0.3, 0.05, 1 -- nobody reads here
	local answers = {} -- [act] = what the server says
	Net.handle("tut", { act = "word" }, function(_, q) return answers[q.act] ~= false end)
	local d = Device.new(t, { screens = { "Counter", "Auction", "Settings" }, start = { require(Server.Stock) } })
	local Ui, State, Screens, soon = d.Ui, d.State, d.Screens, d.soon
	local walls = Walls.new(d)
	function Ui.show(x, is) x.Visible = is end
	function Ui.pop() end
	require(Client.Inspector).ready = function() return true end
	local Coach, Hud, Prompts, Folk, View, Line = require(Client.Coach), require(Client.Hud), require(Client.Prompts), require(Client.Folk), require(Client.View), require(Client.Line)
	local Counter, Auction = Screens.get("Counter"), Screens.get("Auction")
	Counter.drawer, Auction.drawer = d.drawer, d.drawer
	local guest, floats, looks, coins = false, nil, {}, 0 -- somebody waits, the buttons in the market, where the camera turned to, flying coins
	function Folk.waiting() return guest or nil end
	function Prompts.only(list) floats = list end
	local show = View.show
	function View.show(at) if at then table.insert(looks, at) end; show(at) end
	d.Toasts.fly = function(n) coins += n end
	Hud.start(); d.Toasts.start(); Counter.start(); Auction.start(); Coach.start(); require(Client.Tutorial).start()
	local plate = Plate.new(d, walls)
	local bad = {} -- everything that was measured on the way

	---------------------------------------------------------------- the server, by hand
	local n = 0
	local deal, lot, mine
	local function thing(key) local m = Instance.new("Model"); m.Name = key; m.Parent = d.drawer end
	local function tut(step, i, more)
		d.me:SetAttribute("Learning", step ~= nil or nil)
		local v = step and { step = step, n = i, of = 3 } or false
		for k, x in more or {} do v[k] = x end
		Net.send(d.me, "tut", v)
	end
	local function talk(more) -- the talk begins, or something happens in it
		if not deal or deal.over then
			n += 1
			deal = { kind = "counter", id = "boltbot", key = "talk" .. n, ask = 75, hearts = 3, most = 3, found = {}, tried = {}, tests = {}, reward = 10, cheap = 5, say = "Hi!", mood = "normal", only = { "count", "fake", "send" }, book = { count = "2 eyes" } }
			thing(deal.key)
		end
		deal = table.clone(deal)
		for k, x in more or {} do deal[k] = x end
		State.set("deal", deal)
		soon(function() return Screens.now == "Counter" and Counter.bench.look ~= nil end, "the talk is open", 6)
	end
	local function auction(more, my) -- the small auction: something happens in it
		if not lot or more and more.n and more.n ~= lot.n then
			local i = more and more.n or 1
			lot = { run = "practice", n = i, of = 2, stage = "inspect", ends = State.now() + 60, id = i == 1 and "bleepo" or "rubaduck", level = "Common", calls = 0, callers = 4, small = 25, big = 50, people = {}, fooled = 3, worth = 100 }
			mine = { run = "practice", n = i, key = "lot" .. i, tests = {}, left = 2, purse = 150, row = 0, next = 10, mine = i == 2 or nil, lines = i == 2 and { "One!", "Two!", "Three!" } or nil }
			if not d.drawer:FindFirstChild(mine.key) then thing(mine.key) end
		end
		lot, mine = table.clone(lot), table.clone(mine)
		for k, x in more or {} do lot[k] = x end
		for k, x in my or {} do mine[k] = x end
		State.set("lotMe", mine); State.set("lot", lot)
		soon(function() return Screens.now == "Auction" and (Auction.bench.look ~= nil or lot.stage == "reveal") end, "the small auction is open", 6)
	end
	local function reads(text, note) soon(function() return plate.text() == text end, (note or "he reads") .. ": " .. text .. ", there is: " .. plate.text()) end
	local function quiet(note) soon(function() return plate.text() == "" end, (note or "no sentence") .. ", there is: " .. plate.text()) end
	local function points(gui, side, note) soon(function() return plate.hand == gui end, note or "the hand points at " .. gui.Name); t.equal(plate.side, side) end
	local function hands(note) t.equal(plate.hand, nil, note or "no hand") end
	local function tap(bench, what) bench.guide.o.look(what) end -- his finger on a line of the book
	local function line(bench, what) return bench.guide.rows[what].gui.Tap end
	local function test(name, fn)
		t.test(name, function()
			guest, deal, lot, mine = false, nil, nil, nil
			State.set("deal", false); State.set("lot", nil); State.set("lotMe", nil)
			if Screens.now then Screens.close() end
			for uid in State.items do State.items[uid] = nil end
			answers, looks, coins = {}, {}, 0
			tut(nil); d.quiet(); walls.screen(Walls.PHONE)
			fn()
		end)
	end
	State.me.plot = 1
	local function marker(name) return workspace.Map.Shops["Shop 1"]:FindFirstChild(name, true) end

	---------------------------------------------------------------- step 1
	test("a weak phone has forgotten his shop: the big arrow shows the way back all the same", function()
		local all = require(game:GetService("ReplicatedStorage").MarketLayout).SHOPS
		for n = 1, Config.PLOTS do -- the plan and the map say the same
			all[99] = { cf = all[n].cf } -- a shop that is not on the map
			State.me.plot, guest = 99, true; tut("robot", 1); reads(SAY.serve)
			local real, there = workspace.Map.Shops["Shop " .. n]:FindFirstChild("InspectSpot", true), nil
			soon(function() there = plate.place; return type(there) == "table" and (there.Position - real.Position).Magnitude < 0.1 end, "the arrow of shop " .. n)
			t.ok(there.CFrame.LookVector:Dot(real.CFrame.LookVector) > 0.99); t.ok(workspace:FindFirstChild("GameArrow"))
			tut(nil)
		end
		State.me.plot, all[99] = 1, nil; tut("robot", 1); soon(function() return plate.place == marker("InspectSpot") end, "the shop is here again")
	end)
	test("the robot: from the first customer to NEXT, with one sentence for every moment", function()
		tut("robot", 1)
		reads(SAY.comes); hands(); t.equal(plate.place, nil); t.equal(Coach.parts.tab.Text.Text, "1 / 3"); t.equal(floats, { "serve" })
		guest = true; reads(SAY.serve); t.equal(plate.place, marker("InspectSpot")); plate.check("robot, serve", bad)
		guest = false; talk()
		local p, bench = Counter.parts, Counter.bench
		reads(SAY.count); t.no(Ui.seen(p.fake.gui), "first the mistake, then the stamp"); hands("he reads first")
		points(line(bench, "count"), "above"); plate.check("robot, count", bad)
		tap(bench, "count"); reads(SAY.book); hands("he shall see it himself")
		reads(SAY.wrong, "after the time to think"); points(p.guide.rows.count.button.gui, "right"); plate.check("robot, wrong", bad); t.no(Ui.seen(p.fake.gui))
		talk({ found = { count = "3 eyes" } }); reads(SAY.stamp); t.ok(Ui.seen(p.fake.gui), "now the stamp is there"); points(p.fake.gui, "left"); plate.check("robot, stamp", bad)
		talk({ stamped = true, reward = 12 }); reads("Send it away. You get $12!"); points(p.send.gui, "left"); plate.check("robot, send", bad)
		talk({ over = { how = "sent", price = 0, truth = "fake", coins = 12 } }); quiet("on the receipt he reads the receipt"); points(p.next.gui, "left"); plate.check("robot, receipt", bad)
	end)
	test("who sees the mistake at once presses WRONG! at once, nobody makes him tap the line first", function()
		tut("robot", 1); talk(); reads(SAY.count)
		talk({ found = { count = "3 eyes" } }); reads(SAY.stamp); points(Counter.parts.fake.gui, "left")
	end)
	test("nothing flickers: the stamp button is not there for a moment and gone again", function()
		tut("robot", 1); task.wait(0.2)
		local seen = 0
		n += 1; deal = { kind = "counter", id = "boltbot", key = "talk" .. n, ask = 75, hearts = 3, most = 3, found = {}, tried = {}, tests = {}, reward = 10, cheap = 5, say = "Hi!", mood = "normal", only = { "count", "fake", "send" } }
		thing(deal.key); State.set("deal", deal)
		for _ = 1, 20 do if Ui.seen(Counter.parts.fake.gui) then seen += 1 end; task.wait() end
		t.equal(seen, 0)
	end)

	---------------------------------------------------------------- step 2
	local function bought() talk({ id = "winklo", only = { "buy" }, ask = 70 }); talk({ over = { how = "bought", price = 70, coins = -70, uid = "c1", slot = 1 } }) end
	local function card(at) State.items.c1 = { uid = "c1", id = "winklo", from = "customer", at = at, paid = 70, worth = 100, state = "real" }; State.set("items", State.items) end
	test("the card: buy it, a price, somebody wants it, and what he got for it", function()
		tut("buy", 2); task.wait(0.3)
		t.equal(plate.text(), "", "nobody is there yet"); t.equal(plate.place, marker("InspectSpot"), "but he knows where to look")
		guest = true; reads(SAY.next); t.equal(Coach.parts.tab.Text.Text, "2 / 3")
		guest = false; talk({ id = "winklo", only = { "buy" }, ask = 70 })
		local p = Counter.parts
		reads(SAY.buy); hands(); task.wait(0.25); hands("he compares it with the book first"); points(p.buy.gui, "left"); plate.check("card, buy", bad)
		card("back"); talk({ over = { how = "bought", price = 70, coins = -70, uid = "c1", slot = 1 } })
		reads(SAY.price); points(p.normal.gui, "left"); plate.check("card, price", bad); t.equal(#looks, 0)
		card(1); State.set("deal", false); Screens.close()
		reads(SAY.watch); hands(); t.equal(looks, { marker("ShelfSlot_1").Position }, "the camera turns to the shelf"); task.wait(0.4); t.equal(#looks, 1, "once")
		-- sold: the server says the next step at once, but first he reads what he has earned
		State.items.c1 = nil
		Net.send(d.me, "sold", { uid = "c1", id = "winklo", price = 100, slot = 1, paid = 70 }); tut("auction", 3)
		reads("You paid $70 and got $100!"); t.ok(coins > 0, "coins fly"); t.equal(d.told, {}, "nobody else says it too")
		local from, sheet = os.clock(), Ui.home:FindFirstChild("Tutorial", true):FindFirstChild("Card", true)
		repeat task.wait(); t.no(plate.text() == "" and not Ui.seen(sheet), "there is always something") until Ui.seen(sheet) or os.clock() - from > 9
		t.near(os.clock() - from, 6, 0.5, "so long it stands there")
	end)
	test("he does not choose a price for a long time: the server puts it onto the shelf, the page closes, and the lesson goes on", function()
		tut("buy", 2); talk({ id = "winklo", only = { "buy" }, ask = 70 })
		talk({ over = { how = "bought", price = 70, coins = -70, uid = "c1", slot = 1 } })
		reads(SAY.price); task.wait(0.6); t.equal(Screens.now, "Counter", "his card is still on its way to this device: the page stays")
		card("back"); task.wait(0.6); t.equal(Screens.now, "Counter"); points(Counter.parts.normal.gui, "left")
		card(1); soon(function() return Screens.now == nil end, "the page closes"); reads(SAY.watch); t.equal(looks, { marker("ShelfSlot_1").Position })
		-- the same, and it is sold before this device looks again
		tut(nil); State.items.c1 = nil; State.set("deal", false); tut("buy", 2)
		talk({ id = "winklo", only = { "buy" }, ask = 70 }); card("back"); talk({ over = { how = "bought", price = 70, coins = -70, uid = "c1", slot = 1 } }); reads(SAY.price)
		State.items.c1 = nil; Net.send(d.me, "sold", { uid = "c1", id = "winklo", price = 100, slot = 1 }); tut("auction", 3)
		soon(function() return Screens.now == nil end, "it does not stand there for ever")
	end)
	test("we do not know what he has paid: no sentence with a hole in it", function()
		tut("buy", 2); card(1); reads(SAY.watch)
		Net.send(d.me, "sold", { uid = "c1", id = "winklo", price = 100, slot = 1 }); State.items.c1 = nil; tut("auction", 3); task.wait(0.4)
		t.equal(plate.text(), ""); t.ok(coins > 0)
	end)
	test("no free place on the shelf: the receipt has no prices, the hand shows the way on. The card lies in the back room, and nobody says that a new customer comes", function()
		tut("buy", 2); card("back"); bought(); talk({ over = { how = "bought", price = 70, coins = -70, uid = "c1" } })
		Counter.parts.next.gui.Visible = true -- it is the only way out of here
		quiet(); points(Counter.parts.next.gui, "left")
		State.set("deal", false); Screens.close(); task.wait(0.4); t.equal(plate.text(), ""); t.equal(plate.place, nil)
	end)
	test("he comes back in the middle of a step", function()
		tut("buy", 2, { again = true }); guest = true; reads(SAY.again); t.equal(plate.place, marker("InspectSpot"))
		tut("buy", 2, { again = true }) -- it begins, the server says it once more
		talk({ id = "winklo", only = { "buy" }, ask = 70 }); reads(SAY.buy); State.set("deal", false); Screens.close(); reads(SAY.next, "he is not new here any more")
		tut(nil); tut("robot", 1, { again = true }); guest = false; reads(SAY.comes); guest = true; reads(SAY.again)
		tut(nil); guest = false; card(2); tut("buy", 2, { again = true }); reads(SAY.watch, "his card stands on the shelf already"); t.equal(looks, { marker("ShelfSlot_2").Position })
	end)

	---------------------------------------------------------------- step 3
	local function sheet() return Ui.home:FindFirstChild("Tutorial", true):FindFirstChild("Card", true) end
	local function read(gui) local out = {}; for _, x in gui:GetDescendants() do if x:IsA("TextLabel") and x.Text ~= "" and Ui.seen(x) then table.insert(out, x.Text) end end; return table.concat(out, "\n") end
	test("the card before the small auction, for everybody and for who has done the first half already. No second time when the auction is over", function()
		State.me.first = { lot = 0 }; tut("auction", 3); soon(function() return Ui.seen(sheet()) end); quiet(); hands()
		t.equal(floats, {}, "nothing else to press in the market")
		for _, text in { "THE AUCTION", "Practice first, only for you!", "1. Buy a REAL thing!", "2. Sell YOUR fake duck!", "LET'S GO!" } do t.ok(string.find(read(sheet()), text, 1, true), text) end
		tut(nil); State.me.first = { lot = 1 }; tut("auction", 3); soon(function() return Ui.seen(sheet()) end)
		t.no(string.find(read(sheet()), "REAL thing", 1, true)); t.ok(string.find(read(sheet()), "YOUR fake duck!", 1, true))
		local go = d.buttons[sheet():FindFirstChild("Go", true)]
		answers.next = false; d.press(go); soon(function() return #d.wishes("tut") == 1 end); task.wait(0.3); t.ok(Ui.seen(sheet()), "it was not possible: he can try it again")
		answers.next = nil; d.press(go); soon(function() return not Ui.seen(sheet()) end); t.equal(d.wishes("tut"), { { act = "next" }, { act = "next" } })
		auction(); reads(SAY.look); lot = table.clone(lot); lot.stage = "over"; State.set("lot", lot); task.wait(0.3); State.set("lot", nil); State.set("lotMe", nil); task.wait(0.3)
		t.no(Ui.seen(sheet()), "the lesson is over in a moment"); t.equal(plate.text(), "")
	end)
	test("two taps on LET'S GO!: the second one does not bring the card back", function()
		State.me.first = { lot = 0 }; tut("auction", 3); soon(function() return Ui.seen(sheet()) end)
		local go = d.buttons[sheet():FindFirstChild("Go", true)]
		d.press(go); answers.next = false; d.press(go); task.wait(0.4)
		t.no(Ui.seen(sheet()), "he is on his way"); t.equal(d.wishes("tut"), { { act = "next" } })
	end)
	test("the card on three screens: everything can be read, and SKIP lies under it", function()
		State.me.first = { lot = 0 }; tut("auction", 3); soon(function() return Ui.seen(sheet()) end)
		for name, size in Walls.sizes do
			walls.screen(size); task.wait(); task.wait()
			local card, skip = walls.area(sheet().Back), walls.area(Ui.home:FindFirstChild("Tutorial", true):FindFirstChild("Skip", true))
			t.ok(skip[2] > card[4], name); t.ok(Ui.seen(Ui.home:FindFirstChild("Tutorial", true):FindFirstChild("Skip", true)))
			for _, x in sheet():GetDescendants() do
				if not x:IsA("TextLabel") or x.Text == "" or not Ui.seen(x) or x.Parent.Name == "Key" or x:FindFirstAncestorWhichIsA("ViewportFrame") then continue end
				if x.TextScaled then x.TextScaled = false; x.TextSize = 21 * Ui.scale; task.wait(); if not x.TextFits then table.insert(bad, name .. ": too small to read: " .. x.Text) end; x.TextScaled = true
				elseif not x.TextFits then table.insert(bad, name .. ": cut off: " .. x.Text) end
				if not walls.inside(walls.area(x), walls.area(sheet().Back), 24 * Ui.scale) then table.insert(bad, name .. ": outside of the card: " .. x.Text) end
			end
		end
	end)
	test("the real thing: he looks, and only when he is stuck the hand shows him a line, one after the other. Then REAL and READY", function()
		tut("auction", 3); auction()
		local p, bench = Auction.parts, Auction.bench
		reads(SAY.look); hands(); plate.check("lot 1, look", bad); t.no(Ui.seen(p.low.gui), "the sentence lies there")
		reads(SAY.line, "nothing for some seconds"); points(line(bench, "count"), "above"); plate.check("lot 1, line", bad)
		tap(bench, "count"); reads(SAY.look, "he does something: let him"); hands()
		reads(SAY.line); points(line(bench, "color"), "above", "the next one, not the same again")
		tap(bench, "color"); reads(SAY.look); reads(SAY.real, "two lines, and nothing again"); points(p.real.gui, "left"); plate.check("lot 1, real", bad)
		auction(nil, { call = "real" }); reads(SAY.ready); points(p.skip.gui, "left"); plate.check("lot 1, ready", bad)
		auction(nil, { skip = true }); quiet("he waits for the others"); hands()
	end)
	test("he says FAKE without a look into the book: no READY until he has looked at two lines", function()
		tut("auction", 3); auction()
		local p, bench = Auction.parts, Auction.bench
		reads(SAY.look); t.no(Ui.seen(p.skip.gui)); auction(nil, { call = "fake" })
		reads(SAY.unsure); t.no(Ui.seen(p.skip.gui)); points(line(bench, "count"), "above"); plate.check("lot 1, unsure", bad)
		tap(bench, "label"); task.wait(0.2); t.no(Ui.seen(p.skip.gui)); tap(bench, "label"); task.wait(0.2); t.no(Ui.seen(p.skip.gui), "the same line twice is one line")
		tap(bench, "count"); reads(SAY.ready); t.ok(Ui.seen(p.skip.gui)); points(p.skip.gui, "left")
	end)
	test("he looks at another opinion: REAL needs no two lines, and he may change it", function()
		tut("auction", 3); auction(); auction(nil, { call = "fake" }); reads(SAY.unsure); auction(nil, { call = "real" }); reads(SAY.ready); t.ok(Ui.seen(Auction.parts.skip.gui))
	end)
	test("the bids: what he said is what he does", function()
		tut("auction", 3); auction()
		auction({ stage = "bid", top = 25, topId = "bot1", topName = "Penny Pockets", small = 30, big = 55 }, { call = "real" })
		local p = Auction.parts
		t.ok(Ui.seen(p.low.gui), "the highest bid is there"); reads(SAY.bid); points(p.bid.gui, "left"); plate.check("lot 1, bid", bad)
		task.wait(1); d.slow = true; d.press(p.bid); t.no(p.bid.on); for _ = 1, 20 do t.equal({ plate.text(), plate.hand }, { SAY.bid, p.bid.gui }, "his bid is on its way: the sentence stays"); task.wait(0.05) end; d.slow = false; task.wait(0.05)
		auction({ top = 30, topId = d.me.UserId, small = 35, big = 60 }, { lead = true }); reads(SAY.lead); points(p.skip.gui, "left"); plate.check("lot 1, lead", bad)
		auction(nil, { skip = true }); quiet(); hands()
		auction({ top = 35, topId = "bot1", small = 40 }, { lead = false, skip = false }); reads(SAY.bid, "somebody goes higher")
		auction({ small = 200 }); quiet("he cannot pay that"); points(p.skip.gui, "left")
		auction({ small = 40 }, { call = "fake" }); reads(SAY.out); points(p.skip.gui, "left"); plate.check("lot 1, out", bad)
		mine.call = nil; auction(); reads(SAY.silent); points(p.skip.gui, "left"); plate.check("lot 1, silent", bad)
	end)
	test("the result: no sentence, and the hand on NEXT only when he has read it", function()
		tut("auction", 3); auction(); auction({ stage = "reveal" }, { call = "real" }); quiet("the stamp speaks for itself"); hands()
		auction({ truth = "real", price = 30 }, { won = true, right = true, coins = -30 })
		local p = Auction.parts
		soon(function() return Ui.seen(p.next.gui) end, "the sheet is there", 5)
		local from, _, count = os.clock(), string.gsub(read(p.next.gui.Parent), "%S+", "")
		t.ok(count > 8, count); points(p.next.gui, "left"); t.ok(os.clock() - from > 0.3 + 0.05 * (count - 3), "he reads it first: " .. count .. " words")
		quiet(); plate.check("lot 1, sheet", bad); auction(nil, { skip = true }); soon(function() return plate.hand == nil end)
	end)
	test("his own duck: a sentence, then he keeps quiet until the stamp", function()
		tut("auction", 3); auction({ n = 2 })
		local p = Auction.parts
		reads(SAY.own); points(p.line1.gui, "left"); plate.check("lot 2, own", bad)
		auction({ line = "One!" }); reads(SAY.shh); hands(); plate.check("lot 2, line", bad)
		auction({ stage = "bid", top = 25, topId = "bot1", topName = "Penny Pockets" }); reads(SAY.shh); plate.check("lot 2, bids", bad)
		auction({ stage = "reveal" }); reads(SAY.shh); auction({ truth = "fake", price = 80 }, { coins = 80 }); quiet("the stamp")
		soon(function() return Ui.seen(p.next.gui) end, nil, 5); points(p.next.gui, "left")
	end)

	---------------------------------------------------------------- the way out
	test("SKIP: not in the first step, not in a talk, and two taps", function()
		tut("robot", 1); task.wait(0.3)
		local gui = Ui.home:FindFirstChild("Tutorial", true):FindFirstChild("Skip", true)
		local skip = d.buttons[gui]
		t.no(Ui.seen(gui)); tut("buy", 2); soon(function() return Ui.seen(gui) end)
		talk({ id = "winklo", only = { "buy" } }); soon(function() return not Ui.seen(gui) end); State.set("deal", false); Screens.close(); soon(function() return Ui.seen(gui) end)
		d.press(skip); soon(function() return skip.label.Text == "SURE?" end); t.equal(d.wishes("tut"), {}); soon(function() return skip.label.Text == "SKIP" end, "he has thought about it", 4)
		d.press(skip); soon(function() return skip.label.Text == "SURE?" end); task.wait(0.15); d.press(skip); task.wait(0.2); t.equal(d.wishes("tut"), {}, "a double tap: he has not read the question yet")
		task.wait(0.3); d.press(skip); soon(function() return #d.wishes("tut") == 1 end); t.equal(d.wishes("tut"), { { act = "skip" } })
	end)
	test("the end: nothing of it is left, everything can be pressed again, and the news come now", function()
		tut("robot", 1); talk(); reads(SAY.count)
		Net.send(d.me, "toast", { text = "Somebody is here!", kind = "info" }); task.wait(1.4); t.equal(Ui.home:FindFirstChild("Toast", true), nil, "not in the middle of the lesson")
		tut(nil); soon(function() return plate.text() == "" and plate.hand == nil end); t.equal(plate.place, nil); t.equal(floats, nil)
		t.no(table.find(deal.only, "buy")); t.ok(Ui.seen(Counter.parts.fake.gui), "no button waits any more")
		t.no(Ui.seen(sheet())); t.no(Ui.seen(Ui.home:FindFirstChild("Tutorial", true):FindFirstChild("Skip", true)))
		State.set("deal", false); Screens.close(); soon(function() return Ui.home:FindFirstChild("Toast", true) ~= nil end, "the news", 4)
	end)
	test("a window that is open when the lesson begins goes away", function()
		d.open("Settings"); tut("robot", 1); soon(function() return Screens.now == nil end); reads(SAY.comes)
	end)
	t.test("on the small phone no sentence covered a button or the thing, and every word could be read", function() t.equal(bad, {}) end)

	---------------------------------------------------------------- the camera
	t.test("he gets a new body while the counter has the camera: afterwards the camera follows him, and not the old one in the empty shop", function()
		local old, new, seat = Instance.new("Humanoid"), Instance.new("Humanoid"), Instance.new("VehicleSeat")
		local cam = { CameraSubject = old, CameraType = Enum.CameraType.Scriptable }
		View.follow(new, cam); t.equal(cam.CameraSubject, old, "the counter has it")
		cam.CameraType = Enum.CameraType.Custom; View.follow(new, cam); t.equal(cam.CameraSubject, new)
		cam.CameraSubject = nil; View.follow(new, cam); t.equal(cam.CameraSubject, new); View.follow(nil, cam); t.equal(cam.CameraSubject, new, "his new body is not all here yet")
		cam.CameraSubject = seat; View.follow(new, cam); t.equal(cam.CameraSubject, seat, "somebody drives")
	end)
	t.test("the camera turns to a point: softly, the shorter way, and his own head does not hide it", function()
		local part, cam = Instance.new("Part"), Instance.new("Camera")
		part.Anchored, part.CFrame, part.Parent = true, CFrame.new(100, 5, 100), workspace.GameTest
		local head = part.Position + Vector3.new(0, 1.5, 0)
		local function side(at) -- degrees: so far the point stands beside the middle of the picture
			local to, look = (at - cam.CFrame.Position) * Vector3.new(1, 0, 1), cam.CFrame.LookVector * Vector3.new(1, 0, 1)
			return math.deg(math.acos(math.clamp(to.Unit:Dot(look.Unit), -1, 1)))
		end
		for _, q in { { Vector3.new(5, 5, 10), 200 }, { Vector3.new(14, 5, 10), 90 }, { Vector3.new(-9, 5, -6), 0 }, { Vector3.new(0, 5, 30), 10 } } do
			local at = part.Position + q[1]
			cam.CFrame = View.at(head, CFrame.Angles(0, math.rad(q[2]), 0).LookVector, 0, 25, 12.5); cam.Focus = CFrame.new(head)
			show(at)
			local last, biggest, from = cam.CFrame.LookVector, 0, os.clock()
			while os.clock() - from < 0.75 do
				task.wait(); View.soft(part, cam, false)
				biggest = math.max(biggest, math.deg(math.acos(math.clamp(last:Dot(cam.CFrame.LookVector), -1, 1)))); last = cam.CFrame.LookVector
			end
			t.ok(side(at) > 9 and side(at) < 40, "beside his head and in the picture: " .. side(at)); t.ok(biggest < 40, "no jump: " .. biggest)
			t.near((cam.CFrame.Position - head).Magnitude, 12.5, 0.01, "as far away as before"); t.near(math.deg(math.asin(-cam.CFrame.LookVector.Y)), 14, 0.1)
			local now = cam.CFrame; show(at); for _ = 1, 3 do View.soft(part, cam, false); task.wait(0.3) end
			t.near((now.Position - cam.CFrame.Position).Magnitude, 0, 0.05, "it is good already: nothing moves")
		end
		-- it is his camera
		local at = part.Position + Vector3.new(5, 5, 10)
		local function begin() cam.CFrame = View.at(head, Vector3.zAxis * -1, 0, 14, 12.5); show(at); View.soft(part, cam, false); task.wait(0.1); View.soft(part, cam, false) end
		begin(); cam.CFrame *= CFrame.Angles(0, math.rad(8), 0); local his = cam.CFrame; View.soft(part, cam, false); t.equal(cam.CFrame, his, "he turns it himself")
		begin(); his = cam.CFrame; View.soft(part, cam, true); t.equal(cam.CFrame, his, "he walks")
		cam.CFrame = CFrame.lookAlong(head, Vector3.xAxis); cam.Focus = CFrame.new(head + Vector3.xAxis * 0.5); show(at)
		for _ = 1, 4 do View.soft(part, cam, false); task.wait(0.2) end
		t.near(side(at), 0, 0.5, "through his own eyes he looks straight at it"); show(nil)

		-- on a phone the camera of Roblox follows him (ClassicCamera, isFollowCamera): it looks from its own last place to him, whatever a script has set
		local last, asked = nil, 0
		local function roblox()
			if cam.CameraType ~= Enum.CameraType.Custom then last = nil return end
			local way = last and (head - last) or cam.CFrame.LookVector
			cam.CFrame = View.at(head, way * Vector3.new(1, 0, 1), 0, 14, 12.5); cam.Focus = CFrame.new(head); last = cam.CFrame.Position
		end
		local function run(seconds, busy, least) -- least = so many pictures in any case: a busy PC may need the whole time for one
			local from, n = os.clock(), 0
			while os.clock() - from < seconds or n < (least or 1) do n += 1; task.wait(); asked += 1; roblox(); View.step(part, cam, false, busy == true) end
		end
		cam.CameraType = Enum.CameraType.Custom; cam.CFrame = View.at(head, Vector3.xAxis, 0, 14, 12.5)
		View.again(); run(0.2, false, 3); t.near(cam.CFrame.LookVector:Dot(part.CFrame.LookVector), math.cos(math.rad(14)), 0.001, "after a jump: from behind his back"); t.equal(cam.CameraType, Enum.CameraType.Custom, "and the camera is his again")
		show(at); run(1, false, 3); t.ok(side(at) > 9 and side(at) < 40, "beside his head: " .. side(at)); t.equal(cam.CameraType, Enum.CameraType.Custom)
		show(part.Position + Vector3.new(-9, 5, -16)); run(0.2); t.equal(cam.CameraType, Enum.CameraType.Scriptable); run(0.1, true); t.equal(cam.CameraType, Enum.CameraType.Custom, "a window opens: he gets it back at once")
		show(at); run(0.2); cam.CFrame = CFrame.new(1, 2, 3); View.step(part, cam, false, false); View.step(part, cam, false, false); t.equal({ cam.CameraType, cam.CFrame.Position }, { Enum.CameraType.Scriptable, Vector3.new(1, 2, 3) }, "the stage has taken it: that one gives it back"); show(nil)
	end)
end
