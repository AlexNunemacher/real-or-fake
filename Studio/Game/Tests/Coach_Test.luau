-- The plate, the hand and the big arrow that lesson and hints share: where they are on three screens, that they cover nothing he needs, when the hand comes, the room that the thing makes, and who goes first
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device, Walls, Plate = require(script.Parent.Device), require(script.Parent.Walls), require(script.Parent.Plate)

return function(t)
	local Config, Lines = require(Game.Config), require(Game.Lines)
	local COACH = Config.COACH
	COACH.act, COACH.think, COACH.word = 0.3, 0.5, 0.1 -- nobody reads here
	local d = Device.new(t, { screens = { "Counter", "Auction", "Settings" }, start = { require(Server.Stock) } })
	local Ui, State, Screens, soon = d.Ui, d.State, d.Screens, d.soon
	local walls = Walls.new(d)
	function Ui.show(x, is) x.Visible = is end
	local pops = 0 -- so often the plate has jumped. Here it stands still, or nobody could measure it
	function Ui.pop(x) if x.Name == "Hint" then pops += 1 end end
	require(Client.Inspector).ready = function() return true end
	local Coach, Hud, Arrow = require(Client.Coach), require(Client.Hud), require(Client.Arrow)
	local Counter, Auction = Screens.get("Counter"), Screens.get("Auction")
	Counter.drawer, Auction.drawer = d.drawer, d.drawer
	Hud.start(); Counter.start(); Auction.start(); Coach.start()
	local plate = Plate.new(d, walls)
	local parts = Coach.parts

	local n = 0
	local function thing(key) local m = Instance.new("Model"); m.Name = key; m.Parent = d.drawer end
	local function talk(more, late) -- somebody stands at the counter. late = his thing is not there yet
		n += 1
		local v = { kind = "counter", id = "boltbot", key = "talk" .. n, ask = 80, hearts = 3, most = 3, found = {}, tried = {}, tests = {}, reward = 10, cheap = 5, say = "Hi!", mood = "normal" }
		for k, x in more or {} do v[k] = x end
		if not late then thing(v.key) end
		State.set("deal", v)
		soon(function() return Screens.now == "Counter" and (late or Counter.bench.look ~= nil) end, "the talk is open")
		return v
	end
	local function lot(stage, mine) -- the small auction
		n += 1
		thing("lot" .. n)
		local v = { run = "practice", n = 1, of = 2, stage = stage, ends = State.now() + 60, id = "bleepo", level = "Common", calls = 1, callers = 4, small = 25, big = 50, people = {}, top = stage == "bid" and 25 or nil, topId = "bot1", topName = "Captain Crumb" }
		local m = { run = "practice", n = 1, key = "lot" .. n, tests = {}, left = 2, purse = 150, row = 0, next = 10 }
		for k, x in mine or {} do m[k] = x end
		State.set("lot", nil); State.set("lotMe", nil); if Screens.now then Screens.close() end
		State.set("lotMe", m); State.set("lot", v)
		soon(function() return Screens.now == "Auction" and Auction.bench.look ~= nil end, "the auction is open")
	end
	local function alone() -- he walks around
		State.set("deal", false); State.set("lot", nil); State.set("lotMe", nil)
		if Screens.now then Screens.close() end
		task.wait()
	end
	local LONG = "Sure? Which line is wrong? Look again!" -- the longest sentence without a hand beside it
	local function test(name, fn) -- every test begins with nothing on a small phone
		t.test(name, function()
			Coach.clear("lesson"); Coach.clear("hint"); alone(); walls.screen(Walls.PHONE)
			fn()
		end)
	end

	test("between the two sides of the big screens, on every screen, and it covers nothing", function()
		local bad = {}
		for name, size in Walls.sizes do
			walls.screen(size)
			for _, who in { "lesson", "hint" } do
				local tab = who == "lesson" and "1 / 3" or "TIP"
				talk(); task.wait()
				Coach.say(who, { key = "a", text = LONG, tab = tab }); plate.check(name .. ", talk", bad)
				t.equal(plate.text(), LONG)
				talk({ kind = "stall", fixed = true, who = "Rusty" }); task.wait()
				Coach.say(who, { key = "b", text = LONG, tab = tab }); plate.check(name .. ", stall", bad)
				lot("inspect"); task.wait()
				Coach.say(who, { key = "c", text = LONG, tab = tab }); plate.check(name .. ", looking", bad)
				t.no(Ui.seen(Auction.parts.low.gui), "the secret calls lie under it")
				lot("bid", { call = "real" }); task.wait()
				Coach.say(who, { key = "d", text = LONG, tab = tab }); plate.check(name .. ", bidding", bad)
				t.ok(Ui.seen(Auction.parts.low.gui), "he has to see the highest bid")
				Coach.clear(who); alone(); State.set("me", { goal = { text = "New Fake of the Day!", icon = "eye", go = "daily" }, coins = 300, rep = 40 }); task.wait()
				t.ok(Hud.parts.goal.gui.Visible)
				Coach.say(who, { key = "e", text = LONG, tab = tab }); plate.check(name .. ", in the market", bad)
				t.no(Hud.parts.goal.gui.Visible, "there the goal stands, one of both is enough")
				Coach.clear(who); t.ok(Hud.parts.goal.gui.Visible); t.equal(plate.text(), "")
			end
		end
		t.equal(bad, {})
	end)
	test("on a small phone it stands where the design wants it", function()
		local function at() task.wait(); local a = walls.area(parts.plate); return { math.round(a[1] / Ui.scale), math.round(a[2] / Ui.scale), math.round((a[3] - a[1]) / Ui.scale), math.round((a[4] - a[2]) / Ui.scale) } end
		talk(); Coach.say("lesson", { key = "a", text = LONG }); t.equal(at(), { 357, 470, 392, 78 })
		lot("inspect"); Coach.say("lesson", { key = "b", text = LONG }); t.equal(at(), { 357, 470, 392, 78 })
		lot("bid"); Coach.say("lesson", { key = "c", text = LONG }); t.equal(at(), { 357, 378, 392, 78 })
		alone(); Coach.say("lesson", { key = "d", text = LONG }); t.equal(at(), { 238, 472, 520, 74 })
		walls.screen({ 750, 381 }); talk(); Coach.say("lesson", { key = "e", text = LONG }); t.equal(at()[3], 498, "where there is room it is wider")
	end)
	test("the hand lies over the end of the plate: the words end before it, and nothing moves when it comes", function()
		local bad, p = {}, Counter.parts
		for name, size in Walls.sizes do
			walls.screen(size)
			talk(); task.wait()
			for _, q in { { p.buy.gui, "left", "Real, but old! Now only $80. Buy it!" }, { p.guide.rows.worn.button.gui, "right", "Turn it! Is it like new?" }, { p.offer.gui, "left", "Too expensive? Say your own price!", p.offers.gui }, { p.guide.rows.count.gui.Tap, "above", "Tap COUNT! Look at its eyes." }, { p.tools.scale.gui, "below", "You have a Serial Book! Tap it!" } } do
				local o = { key = q[3], text = q[3], tab = "TIP", ui = q[1], side = q[2], ring = q[4] }
				Coach.say("hint", o); task.wait()
				local before = walls.area(parts.words)
				t.equal(plate.hand, nil, "it comes later")
				task.wait(0.35); Coach.say("hint", o); t.equal(plate.hand, q[1]); t.equal(plate.ring, q[4])
				plate.check(name .. ", " .. q[3], bad)
				t.equal(walls.area(parts.words), before, "the words have jumped")
			end
		end
		t.equal(bad, {})
	end)
	test("the hand waits: a little when he only has to do it, longer when he shall find it, and never before he sees the thing", function()
		local buy = function() return Counter.parts.buy.gui end
		local function after(o) -- seconds until the hand is there
			local from = os.clock()
			o.ui, o.side = buy, "left"
			repeat Coach.say("lesson", o); task.wait() until plate.hand or os.clock() - from > 9
			return os.clock() - from
		end
		talk()
		t.near(after({ key = "a", text = "One two three" }), 0.3, 0.1)
		t.near(after({ key = "b", text = "One two three", think = true }), 0.8, 0.1); t.near(Coach.time("One two three"), 0.8, 0.001)
		t.near(after({ key = "b", text = "One two" }), 0, 0.1, "the same thing goes on, the clock does not begin anew")
		t.near(after({ key = "c", text = "One two three", wait = 0 }), 0, 0.1)
		local v = talk(nil, true)
		for _ = 1, 30 do Coach.say("lesson", { key = "d", text = "One", ui = buy, side = "left" }); task.wait(0.02) end
		t.equal(plate.hand, nil, "his thing is not there yet"); t.equal(plate.text(), "One", "but he may read already")
		thing(v.key); soon(function() return Counter.bench.look ~= nil end)
		t.near(after({ key = "d", text = "One" }), 0.3, 0.1, "from now on")
		Coach.clear("lesson"); t.equal(plate.hand, nil)
	end)
	test("his thing never comes: after some seconds the hand comes anyway", function()
		talk(nil, true)
		local from = os.clock()
		repeat Coach.say("lesson", { key = "x", ui = Counter.parts.no.gui, side = "left" }); task.wait(0.05) until plate.hand or os.clock() - from > 9
		t.near(os.clock() - from, 6.3, 0.5)
	end)
	test("said a hundred times and nothing moves. A new sentence jumps once", function()
		talk()
		local rooms = 0
		pops = 0
		local bench, tell = Counter.bench, Counter.bench.room
		local was
		function bench:room(name, high) if name == "coach" and high ~= was then rooms += 1; was = high end; return tell(self, name, high) end
		for _ = 1, 100 do Coach.say("hint", { key = "a", text = "Want it? Tap BID!", tab = "TIP" }) end
		t.equal({ pops, rooms }, { 1, 1 })
		for _ = 1, 5 do Coach.say("hint", { key = "b", text = "Want it? Tap BID!", tab = "TIP" }) end; t.equal(pops, 1, "the same words, only the hand goes somewhere else")
		for _ = 1, 5 do Coach.say("hint", { key = "b", text = "Shh!", tab = "TIP" }) end; t.equal({ pops, rooms }, { 2, 1 })
		bench.room = nil
	end)
	test("two want room under the thing: the bigger one counts, and when one goes the other one still has his", function()
		talk()
		local bench = Counter.bench
		local free = bench.low
		Coach.say("hint", { key = "a", text = "One" }); local mine = bench.low; t.ok(mine >= 78 + 12, "room for the plate")
		bench:room("bell", mine + 40); t.equal(bench.low, mine + 40)
		Coach.clear("hint"); t.equal(bench.low, mine + 40); bench:room("bell", nil); t.equal(bench.low, free)
		bench:room("bell", 20); Coach.say("hint", { key = "a", text = "One" }); t.equal(bench.low, mine); bench:room("bell", nil); t.equal(bench.low, mine)
		alone(); t.equal(bench.low, free, "the talk is closed: the room is free again")
	end)
	test("the lesson goes before the hints", function()
		talk()
		t.ok(Coach.say("hint", { key = "a", text = "From the hints", tab = "TIP" })); t.equal(plate.text(), "From the hints")
		t.ok(Coach.say("lesson", { key = "b", text = "From the lesson", tab = "1 / 3" })); t.equal(plate.text(), "From the lesson")
		t.no(Coach.say("hint", { key = "a", text = "From the hints", tab = "TIP" }), "nobody sees it now"); t.equal(plate.text(), "From the lesson")
		Coach.clear("lesson"); t.equal(plate.text(), "From the hints"); Coach.clear("hint"); t.equal(plate.text(), "")
	end)
	test("no plate in a window and where the purple way to the auction lies, but the hand is there", function()
		talk(); State.set("phase", "Bell"); soon(function() return Ui.seen(Counter.parts.auction.gui) end, "the bell rings")
		local o = { key = "a", text = "One", wait = 0, ui = Counter.parts.auction.gui, side = "above" }
		t.ok(Coach.say("hint", o)); t.equal(plate.text(), ""); t.equal(plate.hand, Counter.parts.auction.gui)
		State.set("phase", "Shop"); soon(function() return not Counter.parts.auction.gui.Visible end); Coach.say("hint", o); t.equal(plate.text(), "One")
		t.no(Coach.say("hint", { key = "b", wait = 9, ui = Counter.parts.buy.gui }), "nothing of it is on the screen yet")
		Coach.say("hint", { key = "c", text = "One", world = workspace.Map.Shops["Shop 1"]:FindFirstChild("InspectSpot", true), up = 5 }); t.equal(plate.place, nil, "no arrow in the market while he talks")
		alone(); d.open("Settings")
		local p = Screens.get("Settings").parts.done.gui
		Coach.say("hint", { key = "d", text = "One", wait = 0, ui = p }); t.equal(plate.text(), ""); t.equal(plate.hand, p)
		alone(); Coach.say("hint", { key = "e", text = "One", world = workspace.Map.Shops["Shop 1"]:FindFirstChild("InspectSpot", true), up = 5 }); t.equal(plate.text(), "One"); t.ok(plate.place); t.equal(plate.up, 5)
		Coach.clear("hint"); t.equal(plate.place, nil)
	end)
	test("a tap on the plate", function()
		local taps = 0
		talk(); Coach.say("hint", { key = "a", text = "One", tap = function() taps += 1; Coach.clear("hint") end })
		local tap = parts.plate:FindFirstChild("Tap")
		t.ok(Ui.seen(tap)); Coach.tap(); t.equal(taps, 1); t.equal(plate.text(), ""); Coach.tap(); t.equal(taps, 1)
		Coach.say("lesson", { key = "a", text = "One" }); t.no(Ui.seen(tap), "the plate of the lesson is no button"); Coach.tap(); t.equal(plate.text(), "One")
	end)
	test("the picture of the hand: beside its button, or sliding over the thing from left to right", function()
		talk()
		local icon = Ui.home:FindFirstChild("Arrow", true).Root.Hand
		local ring = Ui.home:FindFirstChild("Arrow", true).Root.Ring
		local function middle(x) local a = walls.area(x); return Vector2.new(a[1] + a[3], a[2] + a[4]) / 2 / Ui.scale end
		local p = Counter.parts
		Coach.say("hint", { key = "a", ui = p.offer.gui, ring = p.offers.gui, side = "left", wait = 0 })
		local row = walls.area(p.offers.gui)
		for _ = 1, 20 do
			task.wait()
			if not icon.Visible then continue end
			local a = walls.area(icon)
			t.ok(a[3] < row[1] and a[1] > row[1] - 101 * Ui.scale, "left of the whole row"); t.near(middle(icon).Y, middle(p.offers.gui).Y, 1)
			t.ok(walls.inside(row, walls.area(ring), 0), "the frame goes round the whole row")
		end
		t.ok(icon.Visible)
		Coach.say("hint", { key = "b", side = "over", wait = 0 })
		soon(function() return icon.Visible and icon.Rotation == 0 end); task.wait()
		local first, last, from = nil, 0, os.clock()
		while os.clock() - from < 1.4 do
			task.wait()
			if not icon.Visible then continue end
			local x = middle(icon).X
			first = first or x
			t.ok(x >= last - 1, "it does not go back"); last = x
			t.ok(x > Ui.size.X * 0.36 and x < Ui.size.X * 0.76, "over the thing, not over the two sides")
		end
		t.ok(last - first > 150, "a real way: " .. math.round(last - first)); t.no(ring.Visible)
		Coach.clear("hint"); soon(function() return not icon.Visible end, "the hand is gone")
	end)
end
