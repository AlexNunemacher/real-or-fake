-- The auction window on the device: my sentences, page by page, buttons that lie where others were, less to read in the small auction and in the first real one, every bidder of the computer is called BOT,
-- all words after the stamp (they have room, and no name stands there), the throws, and what the end of a show leaves behind.
-- The news about the item is made up here, in the same shape as Run:view() and Run:mine() in Server/AuctionRun
local TextService = game:GetService("TextService")
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game
local Device, Walls = require(script.Parent.Device), require(script.Parent.Walls)

return function(t)
	local Config, Lines, Net, Profiles = require(Game.Config), require(Game.Lines), require(Game.Net), require(Server.Profiles)
	local SHOW = Config.SHOW
	local no -- what the server answers: nil = yes, or a reason
	for _, name in { "line", "throw", "call", "bid", "skip", "lotTest", "leave" } do Net.handle(name, { n = "int?", what = "word?", fake = "bool?", price = "int?", tool = "word?", stage = "word?" }, function() return no == nil, no end) end
	local CALM, OUT = 0.7, 1.6 -- seconds: after this a new stage listens, and I'M OUT in it
	local d = Device.new(t, { screens = { "Auction" }, start = { require(Server.Stock) } })
	local me, Ui, State, Screens = d.me, d.Ui, d.State, d.Screens
	local press, soon, said, quiet, wishes = d.press, d.soon, d.said, d.quiet, d.wishes
	local walls = Walls.new(d)
	local Throws = require(game:GetService("StarterPlayer").StarterPlayerScripts.Game.Throws)
	local Auction = Screens.get("Auction")
	local parts, thrown, fly = Auction.parts, {}, Throws.fly
	function Throws.fly(what) table.insert(thrown, what) end
	local chosen -- where a controller stands
	function Ui.choose(b) chosen = b end
	local heard, jumped, pop = {}, {}, Ui.pop -- all sounds, and what has jumped in
	function Ui.sound(name) d.sound = name; table.insert(heard, name) end
	function Ui.pop(x, from) if from == 0.6 then table.insert(jumped, x) end return pop(x, from) end
	Auction.start(); Throws.start()

	local three, many = { "It was my grandpa's!", "Look how it shines!", "Only one in the world!" }, {}
	for i = 1, 13 do many[i] = "Sentence " .. i end
	local n = 0
	local function item(stage, own, lot, mine) -- the news about one item, first for everybody, then for me. lot.run = "practice": the small auction of the lesson
		local v = { run = "big", n = n, of = 999, stage = stage, ends = State.now() + 12, id = "boltbot", level = "Common", seller = own and "Ann" or "Ben", sellerId = own and me.UserId or 77, calls = 1, callers = 2, small = 20, big = 40,
			people = { { id = me.UserId, name = "Ann", spot = 1 }, { id = 77, name = "Ben", spot = 2 }, { id = "bot1", name = "Rita", spot = 3 } } }
		for k, x in lot or {} do v[k] = x or nil end -- false: the server does not send it
		local m = { run = v.run, n = v.n, mine = own, tests = {}, left = 2, purse = 300 }
		for k, x in mine or {} do m[k] = x end
		Net.send(me, "lot", v); Net.send(me, "lotMe", m)
	end
	local function new(...) n += 1; item(...) end
	local function lines() -- what stands on the three buttons, "-" = not there
		local out = {}
		for i = 1, 3 do local b = parts["line" .. i]; out[i] = Ui.seen(b.gui) and b.label.Text or "-" end
		return out
	end
	local function buttons() local out = {}; for _, what in SHOW.throws do if Ui.seen(parts[what] and parts[what].gui or Throws.parts[what].gui) then table.insert(out, what) end end return out end
	local function reads(text) return d.reads("Auction", text) end
	local extra = { throws = 0, hosts = 0, owns = {}, show = {}, look = {}, waits = 0, nights = 1 }
	local function has(what, k) extra[what] = k; Profiles.tell(me, { extra = extra }) end -- throws, or nights: so many real auctions he has seen until the end
	local function throws(k) has("throws", k) end
	throws(0)
	local function part(...) local x = Ui.home.AuctionScreen.Root; for _, name in { ... } do x = x[name] end return x end
	local function sees(...) return Ui.seen(part(...)) end
	local TRUTH = { stage = "reveal", said = {}, fooled = 0, caught = 0 }
	local function stamp(o, mine) local v = table.clone(TRUTH); for k, x in o do v[k] = x end; item("reveal", false, v, mine or { call = "real", right = true, coins = 40, eye = 10, row = 1, next = 60 }) end

	t.test("the plate at the bottom: somebody said it before the window was there", function()
		Auction.low(false)
		new("inspect", false); soon(function() return Screens.now == "Auction" end); t.no(sees("Middle", "Low"))
		item("bid", false); t.no(sees("Middle", "Low")); Auction.low(true); t.ok(sees("Middle", "Low"))
	end)
	t.test("three sentences: no other page", function()
		new("inspect", true, nil, { lines = three })
		soon(function() return Screens.now == "Auction" end)
		t.equal(lines(), three); t.no(Ui.seen(parts.other.gui)); t.no(Ui.seen(parts.real.gui))
	end)
	t.test("thirteen sentences: page by page, and the server hears the right number", function()
		new("inspect", true, nil, { lines = many })
		soon(function() return lines()[1] == "Sentence 1" end)
		press(parts.other); t.equal(lines(), { "Sentence 4", "Sentence 5", "Sentence 6" })
		quiet(); press(parts.line2); t.equal(wishes("line"), {}, "a tap that was meant for something else"); task.wait(CALM); press(parts.line2); t.equal(wishes("line"), { { n = 5 } })
		press(parts.other); press(parts.other); press(parts.other); t.equal(lines(), { "Sentence 13", "-", "-" })
		press(parts.other); t.equal(lines(), { "Sentence 1", "Sentence 2", "Sentence 3" })
		press(parts.other); item("inspect", true, { calls = 2 }, { lines = many }); t.equal(lines()[1], "Sentence 4", "other news about the same item turn no page")
		item("inspect", true, { line = "Sentence 5" }, { lines = many }); t.equal(lines(), { "-", "-", "-" }); t.no(Ui.seen(parts.other.gui)); t.ok(reads("Ann: Sentence 5"))
		new("inspect", true, nil, { lines = many }); t.equal(lines()[1], "Sentence 1", "a new item begins at the first page")
		item("bid", true, nil, { lines = many }); t.equal(lines(), { "-", "-", "-" }); t.no(Ui.seen(parts.other.gui))
	end)
	t.test("the filter of Roblox needs a moment: all sentences are gray until the answer is there", function()
		local four = { parts.line1, parts.line2, parts.line3, parts.other }
		local function bright() local out = {}; for i, b in four do out[i] = b.on end return out end
		new("inspect", true, nil, { lines = many }); soon(function() return lines()[1] == "Sentence 1" end); task.wait(CALM)
		quiet(); d.slow = true; press(parts.line1); t.equal(bright(), { false, false, false, false })
		press(parts.line2); press(parts.other); t.equal({ wishes("line"), lines()[1] }, { { { n = 1 } }, "Sentence 1" }, "nothing else counts meanwhile")
		item("inspect", true, { calls = 2 }, { lines = many }); t.equal(bright(), { false, false, false, false }, "other news do not wake them")
		d.slow = false; soon(function() return parts.line1.on end); t.equal(bright(), { true, true, true, true }, "Roblox did not like it: he can choose another one")
		quiet(); d.slow = true; press(parts.line3); new("inspect", true, nil, { lines = many }); t.equal(bright(), { true, true, true, true }, "the next item does not wait for the old answer")
		d.slow = false; task.wait(0.1); t.equal(bright(), { true, true, true, true })
	end)
	t.test("a controller always starts on a button that is there", function()
		new("inspect", true, nil, { lines = many }); soon(function() return lines()[1] == "Sentence 1" end); t.equal(chosen, parts.line1)
		chosen = parts.line3; item("inspect", true, { calls = 2 }, { lines = many }); t.equal(chosen, parts.line3, "other news do not take him away")
		press(parts.other); t.equal(chosen, parts.line1); item("inspect", true, { line = "Sentence 5" }, { lines = many }); t.equal(chosen, nil, "he has said something")
		item("bid", true, nil, { lines = many }); t.equal(chosen, nil, "nobody bids on his own item")
		new("inspect", false); t.equal(chosen, parts.real); item("bid", false, nil, { call = "real" }); t.equal(chosen, parts.bid); stamp({ truth = "real" }); t.equal(chosen, nil)
	end)
	t.test("a late tap does nothing: where READY was lies I'M OUT, and where REAL was lies BID", function()
		new("inspect", false, nil, { call = "fake" }); soon(function() return parts.skip.on end); t.equal(parts.skip.label.Text, "READY"); task.wait(CALM)
		quiet(); press(parts.skip); t.equal(wishes("skip"), { { n = n, stage = "inspect" } }); t.equal({ parts.skip.on, parts.skip.label.Text }, { false, "WAITING ..." }); press(parts.skip); t.ok(said("Waiting for the others!"))
		item("bid", false, nil, { call = "fake" }); quiet(); t.equal(parts.skip.label.Text, "I'M OUT")
		press(parts.skip); press(parts.bid); press(parts.more); press(parts.real); press(parts.fake); t.equal(#d.asked, 0); t.ok(parts.skip.on)
		task.wait(CALM); press(parts.bid); t.equal(wishes("bid"), { { price = 20 } }); press(parts.skip); t.equal(wishes("skip"), {}, "alone with computer bidders it would end the bids at once")
		task.wait(OUT - CALM); press(parts.skip); t.equal(wishes("skip"), { { n = n, stage = "bid" } })
		t.no(parts.bid.on); press(parts.bid); t.ok(said("You are out for this item!")); t.equal(#wishes("bid"), 1)
	end)
	-- real fingers: they touch what lies there, nobody tells them which button that is
	local REAL, FAKE = { { "call", { fake = false } } }, { { "call", { fake = true } } }
	local was = {} -- where the buttons lay before the bids began
	local function under(at) -- nil: only the glass of the item
		for _, name in { "real", "fake", "bid", "more", "skip" } do
			local g = parts[name].gui
			local x, y = at.X - g.AbsolutePosition.X, at.Y - g.AbsolutePosition.Y
			if Ui.seen(g) and x >= 0 and y >= 0 and x <= g.AbsoluteSize.X and y <= g.AbsoluteSize.Y then return parts[name] end
		end
		return nil
	end
	local function lifts(b, i) i.UserInputState = Enum.UserInputState.End; b.ended(i); task.spawn(b.fire, i); b.from, b.at = nil, nil end
	local function down(at) -- a finger comes down -> lift it, its input
		local i, b = { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin, KeyCode = Enum.KeyCode.Unknown, Position = Vector3.new(at.X, at.Y, 0) }, under(at)
		if b then b.began(i) else Auction.missed(i) end
		return function() if b then lifts(b, i) end end, i
	end
	local function tap(at, long) local up = down(at); if long then task.wait(long) end up() end
	local function key(b) task.spawn(b.fire, "key"); b.from, b.at = nil, nil end
	local function middle(name) return was[name][1] + was[name][2] / 2 end
	local function lies() for _, name in { "real", "fake", "skip" } do was[name] = { parts[name].gui.AbsolutePosition, parts[name].gui.AbsoluteSize } end end
	local function begins(call, more, mine) -- he looks, and then the bids begin
		task.wait(0.13) -- two taps on the same button in 0.12 seconds are one
		n += 1
		for _, stage in { "inspect", "bid" } do
			local m = { call = call }
			for k, x in mine or {} do m[k] = x end
			item(stage, false, more, m)
			if stage == "inspect" then lies() end
		end
		quiet()
	end
	t.test("a call in the last moment counts, also when the bids have just begun", function()
		begins(); t.equal(under(middle("real")), parts.bid); tap(middle("real")); t.equal(d.asked, REAL, "BID lies where REAL was")
		begins(); t.equal(under(middle("fake")), parts.more); tap(middle("fake")); t.equal(d.asked, FAKE, "BIG BID lies where FAKE was")
		begins(); t.equal(under(middle("skip")), parts.skip); tap(middle("skip")); t.equal(d.asked, {}, "READY was no call")
		begins(); key(parts.bid); key(parts.skip); t.equal(d.asked, {}); key(parts.fake); t.equal(d.asked, FAKE, "the key F always means FAKE")
		begins(nil, { small = 320, big = 400 }); t.no(parts.bid.on); tap(middle("real")); t.equal(d.asked, REAL, "a gray BID"); t.no(said("That is more than you can spend!"))
		begins("real"); tap(middle("fake")); t.equal(d.asked, {}, "he has called already, so he wants to bid"); key(parts.fake); t.equal(d.asked, FAKE)
		new("inspect", false); lies(); task.wait(CALM); quiet(); d.slow = true; key(parts.real); local first = table.clone(d.asked); item("bid", false); quiet(); tap(middle("fake")); local then_ = table.clone(d.asked); d.slow = false; task.wait(0.05)
		t.equal({ first, then_ }, { REAL, {} }, "the same with a slow connection: his REAL is still on its way")
		begins(); task.wait(CALM); tap(middle("real")); t.equal(d.asked, { { "bid", { price = 20 } } }, "now it is BID")
		begins(); tap(middle("real"), CALM); t.equal(d.asked, REAL, "his finger came down in the first moment, he only lifts it later")
		begins("real"); tap(middle("real"), CALM); t.equal(d.asked, {}, "the same, but he has called already: it is no bid")
		for _, run in { "big", "practice" } do -- (in the small auction the small FAKE lies on the old REAL)
			begins("real", { run = run, of = 2 }); task.wait(0.48)
			tap(parts.fake.gui.AbsolutePosition + parts.fake.gui.AbsoluteSize / 2); t.equal(d.asked, FAKE, run .. ": this late he has found the small FAKE")
		end
		begins("real", { top = 40, topId = me.UserId, topName = "Ann", small = 45, big = 60 }, { lead = true }); task.wait(CALM); quiet()
		item("bid", false, { top = 45, topId = "bot1", topName = "Rita", small = 50, big = 70 }); tap(middle("real")); t.equal(d.asked, {}, "somebody goes higher: that is long after the first moment")
		new("bid", false); quiet(); tap(middle("real")); t.equal(d.asked, {}, "he comes in the middle, there was no REAL before")
	end)
	t.test("wherever his finger lands on the old REAL and FAKE, also in the gaps between the small buttons", function()
		local gaps = 0
		for _, run in { "big", "practice" } do
			for _, name in { "real", "fake" } do
				for i = 0, 8 do
					begins(nil, { run = run, of = 2 })
					local q = was[name]
					local at = q[1] + q[2] * Vector2.new(({ 0.02, 0.5, 0.98 })[i % 3 + 1], ({ 0.02, 0.5, 0.98 })[i // 3 + 1])
					if not under(at) then gaps += 1 end
					tap(at); t.equal(d.asked, name == "real" and REAL or FAKE, run .. " " .. name .. " " .. i)
				end
			end
		end
		t.ok(gaps > 2, "there are gaps, and " .. gaps .. " of these fingers have found one")
		begins("real", { run = "practice", of = 2 }); tap(middle("real")); t.equal(d.asked, {}, "he has called already")
		begins(nil, { run = "practice", of = 2 }); task.wait(CALM); t.no(under(middle("real"))); tap(middle("real")); t.equal(d.asked, {}, "later he only turns the item")
	end)
	t.test("his finger lies on it when the bids begin, and when they end", function()
		local function lie(name, stage, mine, more) task.wait(0.13); new(stage, false, more, mine); lies(); quiet(); return down(middle(name)) end
		local up, i = lie("fake", "inspect"); item("bid", false); task.wait(); t.equal(d.asked, FAKE); up()
		up = lie("fake", "inspect", { call = "real" }); item("bid", false, nil, { call = "real" }); task.wait(); t.equal(d.asked, {}, "the call he has made stays"); up()
		up, i = lie("fake", "inspect"); i.UserInputState = Enum.UserInputState.End; item("bid", false); task.wait(); t.equal(d.asked, {}, "the finger is gone, only the button has not heard it"); up()
		up, i = lie("fake", "inspect"); i.UserInputState = Enum.UserInputState.Change; item("bid", false); task.wait(); t.equal(d.asked, FAKE, "it moves a little"); up()
		up = lie("fake", "bid", { call = "real" }); item("reveal", false, nil, { call = "real" }); task.wait(); t.equal(d.asked, FAKE, "he changes his mind in the last moment"); i = parts.fake.finger; up()
		up = lie("real", "bid"); item("reveal", false); task.wait(); t.equal(d.asked, REAL, "and a first call too"); up()
		up = lie("fake", "bid", { call = "real", lead = true }, { top = 40, topId = me.UserId, topName = "Ann" }); quiet(); item("reveal", false, nil, { call = "real", lead = true }); task.wait(); t.equal(d.asked, {}, "who has bid the most believes in it"); up()
		lie("real", "bid")(); quiet(); item("reveal", false); task.wait(); t.equal(d.asked, {}, "he has lifted it before")
	end)
	t.test("a finger that slides over a button while he turns the item does not press it", function()
		new("inspect", false); lies(); quiet()
		local slides = { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Change, KeyCode = Enum.KeyCode.Unknown, Position = Vector3.new(middle("fake").X, middle("fake").Y, 0) }
		parts.fake.began(slides); t.no(parts.fake.held); item("bid", false); task.wait(); t.equal(d.asked, {})
		Auction.missed(slides); t.equal(d.asked, {}, "and on the glass neither"); parts.fake.ended(slides)
		parts.bid.at = nil; parts.bid.began(slides); task.wait(CALM); key(parts.bid); t.equal(wishes("bid"), { { price = 20 } }, "a key has its own moment")
	end)
	t.test("a controller: A means the button where he stood", function()
		local Chosen = Ui.chosen
		function Ui.chosen() return chosen and chosen.gui end
		local function A(b, long)
			local i = { UserInputType = Enum.UserInputType.Gamepad1, UserInputState = Enum.UserInputState.Begin, KeyCode = Enum.KeyCode.ButtonA, Position = Vector3.zero }
			b.began(i); if long then task.wait(long) end lifts(b, i)
		end
		begins(); t.equal(chosen, parts.bid); A(parts.bid); t.equal(d.asked, REAL, "he stood on REAL")
		begins("real"); A(parts.bid, CALM); t.equal(d.asked, {}, "pressed too early and held: no bid"); task.wait(0.13); A(parts.bid); t.equal(d.asked, { { "bid", { price = 20 } } })
		task.wait(0.13); n += 1; item("inspect", false); chosen = parts.fake; item("bid", false); quiet(); A(parts.bid); t.equal(d.asked, FAKE, "he stood on FAKE")
		task.wait(0.13); n += 1; item("inspect", false); chosen = parts.skip; item("bid", false); quiet(); A(parts.bid); t.equal(d.asked, {}, "he stood on READY")
		Ui.chosen = Chosen
	end)
	t.test("BID: he pays the price he has seen, never one that came under his finger", function()
		local function higher(top) item("bid", false, { top = top, topId = "bot1", topName = "Rita", small = top + 20, big = top + 60 }, { call = "real" }) end
		begins("real"); task.wait(CALM); t.equal(under(middle("real")), parts.bid)
		for i, name in { "bid", "more" } do
			local at = parts[name].gui.AbsolutePosition + parts[name].gui.AbsoluteSize / 2
			higher(100 * i); task.wait(0.25); quiet()
			local up = down(at); task.wait(0.05); higher(100 * i + 20); up(); t.equal(d.asked, {}, name); t.ok(said("Somebody was faster! Bid again."))
			quiet(); task.wait(0.13); tap(at); t.equal(d.asked, {}, "nobody reads that fast"); t.ok(said("Somebody was faster! Bid again."))
			quiet(); task.wait(0.25); tap(at); t.equal(d.asked, { { "bid", { price = 100 * i + (i == 1 and 40 or 80) } } }); t.no(said("faster"))
		end
	end)
	t.test("two taps on BID are one bid: gray until the answer is there, but a new price can be answered at once", function()
		local function price(top, mine) item("bid", false, { top = top, topId = mine and me.UserId or "bot1", topName = mine and "Ann" or "Rita", small = top + 5, big = top + 20 }, { call = "real", lead = mine }) end
		local function bright() return { parts.bid.on, parts.more.on } end
		begins("real"); price(40); task.wait(CALM); quiet()
		d.slow = true; press(parts.bid); t.equal(bright(), { false, false }); press(parts.bid); press(parts.more); t.equal({ d.asked, #d.told }, { { { "bid", { price = 45 } } }, 0 })
		price(45); t.equal(bright(), { true, true }, "somebody else was faster"); task.wait(0.25); quiet(); press(parts.bid); t.equal({ d.asked, bright() }, { { { "bid", { price = 50 } } }, { false, false } })
		d.slow = false; soon(function() return parts.bid.on end, "both answers are there, and no new price"); t.ok(parts.more.on)
		price(50, true); quiet(); press(parts.bid); t.equal({ #d.asked, #d.told, d.told[1].stays() }, { 0, 1, true }); t.ok(said("You are the highest bidder!"))
		price(55); t.no(d.told[1].stays(), "the message goes: it is not true any more")
	end)
	t.test("he corrects himself before the answer is there: his last word counts", function()
		begins("real"); d.slow = true
		for _, b in { parts.fake, parts.fake, parts.real, parts.real } do key(b); task.wait(0.13) end
		t.equal(d.asked, { FAKE[1], REAL[1] }); d.slow = false; task.wait(0.05); quiet(); key(parts.fake); t.equal(d.asked, FAKE)
	end)
	t.test("his call is on its way: he sees it at once, and READY listens", function()
		local function looks() return { parts.real.color == Ui.C.green, parts.fake.color == Ui.C.red, parts.skip.on } end
		new("inspect", false); task.wait(CALM); quiet(); t.equal(looks(), { true, true, false }); press(parts.skip); t.ok(said("Say REAL or FAKE first!")); quiet()
		d.slow = true; key(parts.fake); local first = looks(); key(parts.real); local second = looks(); key(parts.skip); local asked, told = table.clone(d.asked), #d.told; d.slow = false; task.wait(0.05)
		t.equal({ first, second }, { { false, true, true }, { true, false, true } }, "his last word"); t.equal({ asked, told }, { { FAKE[1], REAL[1], { "skip", { n = n, stage = "inspect" } } }, 0 })
		no = "late"; new("inspect", false); task.wait(CALM); key(parts.real); task.wait(0.05); t.equal(looks(), { true, true, false }, "the server says no: he has said nothing"); no = nil
	end)
	t.test("the bids have just begun: a second finger does not turn the call around that is still on its way", function()
		begins(); d.slow = true; tap(middle("real")); task.wait(0.13); tap(middle("fake")); local asked = table.clone(d.asked); d.slow = false; task.wait(0.05); t.equal(asked, REAL)
	end)
	t.test("the cross asks first, and a double tap is no answer", function()
		new("inspect", false); soon(function() return Ui.seen(parts.exit.gui) end); quiet()
		press(parts.exit); t.ok(reads("LEAVE?")); task.wait(0.2); press(parts.exit); t.equal(d.asked, {}); t.ok(reads("LEAVE?"))
		task.wait(3); t.no(reads("LEAVE?"), "he has thought about it: a cross again")
		press(parts.exit); task.wait(0.6); press(parts.exit); t.equal(#wishes("leave"), 1); t.no(reads("LEAVE?"))
	end)
	t.test("alone with computer bidders: he waits for nobody, so a second tap says nothing about others", function()
		local alone = { { id = me.UserId, name = "Ann", spot = 1 }, { id = "bot1", name = "Rita", spot = 3 }, { id = "bot2", name = "Max", spot = 4 } }
		for _, run in { "practice", "big" } do
			new("inspect", false, { run = run, of = 2, people = alone }, { call = "real" }); soon(function() return parts.skip.on end); task.wait(CALM)
			quiet(); press(parts.skip); press(parts.skip); task.wait(0.1); t.equal(#wishes("skip"), 1); t.no(said("Waiting for the others!"))
			item("reveal", false, { run = run, of = 2, people = alone, truth = "real", price = 25, worth = 100, callers = 3, fooled = 0, caught = 0, said = {} }, { call = "real", right = true, coins = 0, eye = 5, row = 1, next = 20 })
			soon(function() return Ui.seen(parts.next.gui) end, "NEXT", 5); task.wait(CALM); quiet(); press(parts.next); press(parts.next); task.wait(0.1); t.equal(#wishes("skip"), 1); t.no(said("Waiting for the others!"))
		end
	end)
	t.test("the server says no: he may press again. And what he has pressed before a lost connection stays", function()
		new("bid", false, nil, { call = "real" }); soon(function() return parts.skip.on end); task.wait(OUT)
		no = "late"; press(parts.skip); task.wait(); t.ok(parts.skip.on); quiet(); press(parts.bid); soon(function() return said("Somebody was faster!") end); no = nil
		item("bid", false, nil, { call = "real", skip = true }); t.no(parts.skip.on)
	end)
	t.test("who leads can only wait or go on, and when somebody goes higher he plays again", function()
		new("bid", false, { top = 40, topId = me.UserId, topName = "Ann", small = 45, big = 60 }, { call = "real", lead = true }); soon(function() return parts.skip.label.Text == "GO ON" end); task.wait(CALM)
		quiet(); press(parts.bid); t.ok(said("You are the highest bidder!")); press(parts.fake); t.equal(#d.asked, 0)
		press(parts.skip); t.equal(wishes("skip"), { { n = n, stage = "bid", lead = true } }); t.no(parts.skip.on)
		item("bid", false, { top = 45, topId = "bot1", topName = "Rita", small = 50, big = 70 }, { call = "real" }); t.equal({ parts.skip.on, parts.skip.label.Text, parts.bid.on }, { true, "I'M OUT", true })
		quiet(); press(parts.skip); t.equal(#d.asked, 0, "he wanted to say GO ON")
		task.wait(0.25); press(parts.bid); t.equal(wishes("bid"), { { price = 50 } }, "but he may answer at once"); press(parts.skip); t.equal(wishes("skip"), {}, "still too early"); task.wait(CALM)
		quiet(); item("bid", false, { top = 200, topId = "bot1", topName = "Rita", small = false, big = false }, { call = "real" }); press(parts.bid); t.ok(said("Nobody can bid higher!"))
		quiet(); item("bid", false, { top = 290, topId = "bot1", topName = "Rita", small = 320, big = 400 }, { call = "real" }); press(parts.bid); t.ok(said("That is more than you can spend!"))
	end)
	t.test("afterwards: what it is really worth, and NEXT", function()
		new("inspect", false); stamp({ truth = "real", price = 40, worth = 70 }, { call = "real", right = true, won = true, coins = -30, eye = 10, row = 1, next = 60 })
		t.no(Ui.seen(parts.next.gui)); soon(function() return Ui.seen(parts.next.gui) end, "NEXT", 5); t.ok(reads("You paid $40. It is worth $70!")); t.equal(chosen, parts.next)
		quiet(); press(parts.next); t.equal(#d.asked, 0, "he still bids in his head"); task.wait(CALM); press(parts.next); t.equal(wishes("skip"), { { n = n, stage = "reveal" } }); t.no(parts.next.on)
		new("inspect", false); t.no(Ui.seen(parts.next.gui)); t.ok(d.words("Auction") ~= "")
		stamp({ truth = "real", n = n, of = n }, { call = "real", right = true, row = 3, next = 80 }); soon(function() return reads("3 right calls in a row!") end, "the last one", 5); t.no(reads("Next one")); t.no(reads("+$80"))
	end)
	t.test("the real sentences fit on the buttons", function()
		for _, text in Lines.all.pitch do t.ok(#text <= 44, text) end
	end)

	---------------------------------------------------------------- the small auction, and his first real one
	local function bar() return sees("Middle", "Head", "Bar") end
	local HOST = { seller = false, sellerId = false, line = "This one came by ship!" }
	t.test("his first real auction: less to read and less to press", function()
		for nights = 0, 1 do
			has("nights", nights)
			local all, note = nights > 0, nights .. " auctions until the end"; t.equal(Auction.simple(), not all)
			new("inspect", false, HOST); t.equal({ reads("came by ship"), sees("Middle", "Bubble"), Auction.bench.top }, { all, all, all and 138 or 84 }, note)
			t.equal({ Ui.seen(parts.tools.scale.gui), reads("2 tests left") }, { all, all }, note); t.ok(reads("ITEM " .. n .. " OF 999")); t.ok(bar()); t.ok(Ui.seen(parts.real.gui)); t.ok(Ui.seen(parts.fake.gui))
			new("inspect", false, { line = "My cat likes it!" }); t.ok(reads("Ben: My cat likes it!"), "a player is always heard")
			new("inspect", false); t.ok(reads("This one is from Ben!"), "also when he says nothing"); t.equal(Auction.bench.top, 138)
			new("inspect", true, nil, { lines = many }); t.no(reads("This one is from")); t.equal({ lines(), Ui.seen(parts.other.gui) }, { { "Sentence 1", "Sentence 2", "Sentence 3" }, all }, note)
			item("bid", false, HOST, { call = "real" }); t.equal({ reads("You can spend"), Ui.seen(parts.more.gui), Ui.seen(parts.tools.scale.gui), reads("tests left"), reads("came by ship") }, { all, all, all, all, all }, note); t.ok(Ui.seen(parts.bid.gui)); t.ok(Ui.seen(parts.skip.gui))
			stamp({ truth = "real" }, { call = "real", right = true, row = 2, next = 40 }); soon(function() return reads("YOU WERE RIGHT!") end, note, 5); t.equal({ reads("in a row"), reads("Next one") }, { all, all }, note)
		end
		extra = nil; Profiles.tell(me, { extra = false }); t.ok(Auction.simple(), "he has just come"); extra = { throws = 0, hosts = 0, owns = {}, show = {}, look = {}, waits = 0, nights = 1 }; has("nights", 1)
	end)
	t.test("the small auction: PRACTICE, and nobody hurries him", function()
		local function small(stage, own, i, of, line) item(stage, own, { run = "practice", n = i, of = of, seller = own and "Ann", line = line, ends = State.now() + 2.5 }, own and { lines = three }) end
		small("inspect", false, 1, 2); t.ok(Auction.simple(), "however many auctions he has seen"); t.ok(reads("PRACTICE 1 OF 2")); t.no(reads("ITEM")); t.no(bar()); t.no(Ui.seen(parts.exit.gui)); table.clear(heard); task.wait(0.8); t.no(table.find(heard, "hurry"))
		small("inspect", true, 2, 2); t.ok(reads("PRACTICE 2 OF 2")); t.equal(lines(), three); small("inspect", true, 2, 2, three[1]); t.ok(reads("Ann: It was my grandpa's!"), "his own sentence")
		small("bid", false, 1, 1); t.ok(reads("PRACTICE 2 OF 2"), "he has come back after the first one"); t.equal({ Ui.seen(parts.more.gui), reads("You can spend"), bar() }, { false, false, false })
		new("inspect", false, { ends = State.now() + 2.5 }); t.ok(bar()); table.clear(heard); task.wait(0.8); t.ok(table.find(heard, "hurry"), "in the big one the last seconds tick")
	end)
	t.test("a bidder of the computer is called BOT, a player never", function()
		local GRANNY = { top = 1000, topId = "bot3", topName = "Granny Glitz" }
		local function says(text, is) t.equal({ reads(text), sees("Middle", "Low", "Who") }, { true, is }, text) end
		new("bid", false, GRANNY); says("TOP BID:\nBOT\nGranny Glitz", true); item("bid", false, { top = 1100, topId = 77, topName = "Ben" }); says("TOP BID: Ben", false)
		item("bid", false, GRANNY); says("Granny Glitz", true); item("bid", false, { top = 1200, topId = me.UserId, topName = "Ann" }, { call = "real", lead = true }); says("YOU LEAD!", false)
		item("bid", false, GRANNY); says("Granny Glitz", true); new("inspect", false); says("SECRET CALLS", false); item("bid", false); says("FIRST BID", false)
	end)
	t.test("buttons that come later", function()
		Auction.wait({ "skip" }); new("inspect", false); t.no(Ui.seen(parts.skip.gui)); t.ok(Ui.seen(parts.real.gui)); t.equal(chosen, parts.real)
		table.clear(jumped); Auction.wait(nil); t.ok(Ui.seen(parts.skip.gui)); t.equal(jumped, { parts.skip.gui })
		Auction.wait({ "real" }); t.equal(chosen, parts.fake); new("inspect", false); t.equal(chosen, parts.fake, "a new item, and REAL is still not there"); item("bid", false); t.no(Ui.seen(parts.real.gui)); t.equal(chosen, parts.bid)
		table.clear(jumped); Auction.wait({ "real" }); t.equal(jumped, {}); Auction.wait({}); t.equal(jumped, { parts.real.gui }); new("inspect", false); t.equal(chosen, parts.real)
		Screens.close("Auction"); Auction.wait({ "skip" }); Auction.wait(nil); item("inspect", false); soon(function() return Ui.seen(parts.skip.gui) end)
	end)

	---------------------------------------------------------------- the words after the stamp
	local function paper() -- title, text and the last line
		local out = {}
		for _, x in part("Result"):GetChildren() do if x:IsA("TextLabel") then table.insert(out, x) end end
		return out
	end
	local function fits(x, letter) -- has all of it room on a small phone, with letters so big?
		local k, wide, high = Ui.scale * Ui.small, x.Parent.Size.X.Offset + x.Size.X.Offset, x.Size.Y.Offset
		local q = Instance.new("GetTextBoundsParams")
		q.Text, q.Font, q.Size, q.Width = x.Text, x.FontFace, math.round(letter * k), wide * k
		local b = TextService:GetTextBoundsAsync(q)
		return b.X <= wide * k + 0.5 and b.Y * x.LineHeight <= high * k + 0.5
	end
	local function crowd(bots, believe, people, trust) -- so many bots, so many of them say REAL, the same of the players -> what the server sends about it
		local said = {}
		for i = 1, bots do said["bot" .. i] = i <= believe and "real" or "fake" end
		for i = 1, people or 0 do said[tostring(700 + i)] = i <= trust and "real" or "fake" end
		return said
	end
	local function after(note, own, o, mine, title, text, last) -- one thing until its stamp, then the paper has to say exactly this
		for k, x in { truth = "real", of = 999, callers = 6, fooled = 0, caught = 0, said = {}, people = { { id = me.UserId, name = "Annabella" }, { id = 701, name = "Benedict" }, { id = "bot1", name = "Rita" } } } do if o[k] == nil then o[k] = x end end
		n = o.n or n + 1; o.n = n
		item("inspect", own, { run = o.run, of = o.of, n = n })
		for _, x in paper() do x.Text = "" end
		item("reveal", own, o, mine)
		soon(function() return paper()[1].Text ~= "" end, note, 5)
		local q = paper()
		t.equal({ q[1].Text, q[2].Text, q[3].Text }, { title, text, last }, note)
		for i, x in q do t.ok(x.Text == "" or fits(x, i == 1 and 26 or 21), note .. " has no room: " .. x.Text) end
		for _, name in { "Annabella", "Benedict", "Rita" } do t.no(string.find(d.words("Auction"), name, 1, true), note .. ": nobody is laughed at") end
	end
	t.test("after the stamp of the big auction: numbers and no names", function()
		walls.screen(Walls.PHONE)
		local RIGHT, WRONG = { call = "fake", right = true, row = 5, next = 150 }, { call = "real", right = false, row = 0, next = 10 }
		after("seen through", false, { truth = "fake", busted = true, said = crowd(2, 1, 4, 0) }, RIGHT, "YOU WERE RIGHT!", "5 of 6 saw through it!", "5 right calls in a row! Next one: +$150")
		after("believed", false, { truth = "fake", fooled = 4, said = crowd(2, 2, 4, 2) }, WRONG, "WRONG THIS TIME", "4 of 6 believed it!", "Next right call: +$10")
		after("silence", false, { truth = "fake", said = {} }, { row = 0, next = 10 }, "NO CALL", "Nobody said a word.", "Next right call: +$10")
		local function people(k) local list = { { id = "bot1", name = "Rita" }, { id = "bot2", name = "Rita" }, { id = 77, name = "Benedict" } }; for i = 1, k do table.insert(list, { id = 700 + i, name = "Benedict" }) end return list end
		after("the players decide, not the computer", false, { truth = "fake", busted = true, callers = 7, people = people(5), said = crowd(2, 2, 5, 2) }, RIGHT, "YOU WERE RIGHT!", "3 of 5 players saw through it!", "5 right calls in a row! Next one: +$150")
		after("the other way round", false, { truth = "fake", fooled = 3, callers = 7, people = people(5), said = crowd(2, 0, 5, 3) }, WRONG, "WRONG THIS TIME", "3 of 5 players believed it!", "Next right call: +$10")
		after("only one player", false, { truth = "fake", busted = true, callers = 5, people = people(1), said = crowd(4, 3, 1, 0) }, RIGHT, "YOU WERE RIGHT!", "The only player saw through it!", "5 right calls in a row! Next one: +$150")
		after("a tie: the computer bidders have decided", false, { truth = "fake", busted = true, callers = 6, people = people(4), said = { ["701"] = "real", ["702"] = "fake", bot1 = "fake", bot2 = "fake" } }, RIGHT, "YOU WERE RIGHT!", "3 of 6 saw through it!", "5 right calls in a row! Next one: +$150")
		after("a thing of the game: all of them count", false, { seller = false, sellerId = false, truth = "fake", busted = true, callers = 7, people = people(5), said = { ["701"] = "fake", ["702"] = "fake", ["703"] = "real" } }, RIGHT, "YOU WERE RIGHT!", "2 of 7 saw through it!", "5 right calls in a row! Next one: +$150")
		after("real, some doubt", false, { said = crowd(3, 2, 3, 2) }, { call = "real", right = true, row = 1, next = 20 }, "YOU WERE RIGHT!", "2 of 6 did not believe it.", "1 right call. Next one: +$20")
		after("real, all right", false, { n = 105, of = 105, said = crowd(3, 3, 3, 3) }, { call = "real", right = true, row = 2, next = 40 }, "YOU WERE RIGHT!", "Nobody was wrong. Wow!", "2 right calls in a row!")
		after("odd", false, { truth = "odd", said = crowd(3, 0, 3, 3) }, WRONG, "WRONG THIS TIME", "Factory Error! It is real and worth a fortune.", "Next right call: +$10")
		after("seller gone", false, { truth = false, ran = "seller" }, { row = 2 }, "NO SALE!", "The seller has left the market.", ""); after("bidder gone", false, { truth = false, ran = "bidder" }, { row = 2 }, "NO SALE!", "The highest bidder has left the market.", "")
	end)
	t.test("he has bought it", function()
		local function won(o) o.call, o.won, o.row, o.next = "real", true, o.right and 5 or 0, o.right and 150 or 10; return o end
		local FAKE = { truth = "fake", fooled = 4, said = crowd(2, 2, 4, 2) }
		local function fake(price) local o = table.clone(FAKE); o.price = price; return o end
		after("dear", false, { price = 40000, worth = 40000, said = crowd(3, 2, 3, 2) }, won({ right = true, coins = -39850 }), "REAL AND YOURS!", "You paid $40,000. It is worth $40,000!", "5 right calls in a row! Next one: +$150")
		after("busted", false, { truth = "fake", busted = true, said = crowd(2, 0, 4, 1) }, won({ right = false }), "BUSTED!", "It was fake. You pay nothing!", "Next right call: +$10")
		after("his first one", false, fake(40), won({ right = false, refund = 40, saves = Config.AUCTION.refunds - 1 }), "YOU BOUGHT A FAKE!", "The market gives you $40 back. 2 more times!", "Everybody gets fooled sometimes!")
		after("his second one", false, fake(40), won({ right = false, refund = 40, saves = 1 }), "YOU BOUGHT A FAKE!", "The market gives you $40 back. 1 more time!", "Next right call: +$10")
		after("the last one, and very dear", false, fake(40000), won({ right = false, refund = Config.AUCTION.refundMost, saves = 0 }), "YOU BOUGHT A FAKE!", "You paid $40,000. The market gives you $300 back. That was the last time!", "Next right call: +$10")
		after("the first one, and very dear", false, fake(40000), won({ right = false, refund = Config.AUCTION.refundMost, saves = 2 }), "YOU BOUGHT A FAKE!", "You paid $40,000. The market gives you $300 back. 2 more times!", "Everybody gets fooled sometimes!")
		after("nothing back any more", false, fake(40000), won({ right = false }), "YOU BOUGHT A FAKE!", "You paid $40,000. Look twice next time!", "Next right call: +$10")
		after("nobody has said how often", false, fake(40), won({ right = false, refund = 40 }), "YOU BOUGHT A FAKE!", "The market gives you $40 back.", "Next right call: +$10")
	end)
	t.test("it was his own", function()
		local OWN = { row = 5, next = 150 }
		local ROW = "Your item counts too: 5 in a row! Next one: +$150"
		local function sold(...) local said, k = crowd(...), 0; for _, call in said do if call == "real" then k += 1 end end return { truth = "fake", price = 26000, fooled = k, said = said, callers = 7 } end
		after("all bots", true, { truth = "fake", price = 26000, fooled = 4, said = crowd(4, 4), callers = 4 }, OWN, "YOU FOOLED ALL 4 BOTS!", "Sold for $26,000.", ROW)
		after("a bot has bought it", true, { truth = "fake", price = 26000, winnerId = "bot1", fooled = 4, said = crowd(4, 4), callers = 4 }, OWN, "YOU FOOLED ALL 4 BOTS!", "Sold for $26,000. It comes back as a trophy!", ROW)
		after("a person has bought it", true, { truth = "fake", price = 26000, winnerId = 7, fooled = 4, said = crowd(4, 4), callers = 4 }, OWN, "YOU FOOLED ALL 4 BOTS!", "Sold for $26,000.", ROW)
		after("some bots", true, sold(4, 3), OWN, "YOU FOOLED 3 BOTS!", "Sold for $26,000.", ROW); after("one bot", true, sold(4, 1), OWN, "YOU FOOLED 1 BOT!", "Sold for $26,000.", ROW)
		after("people", true, sold(4, 0, 3, 2), OWN, "YOU FOOLED 2 PEOPLE!", "Sold for $26,000.", ROW); after("one of them", true, sold(4, 0, 3, 1), OWN, "YOU FOOLED 1 PERSON!", "Sold for $26,000.", ROW); after("both", true, sold(4, 3, 3, 2), OWN, "YOU FOOLED 5 OF 7!", "Sold for $26,000.", ROW)
		after("they go easy on him", true, sold(4, 3), { row = 1, next = 20, easy = true }, "YOU FOOLED 3 BOTS!", "Sold for $26,000.", Lines.hints.easy)
		after("a real player has seen it", true, { truth = "fake", busted = true, said = crowd(3, 3, 1, 0), callers = 4 }, { row = 1, next = 20, easy = true }, "BUSTED!", "They saw through it. You keep it as a trophy!", "Your item counts too: 1 in a row! Next one: +$20")
		after("real", true, { price = 26000 }, { row = 5, next = 150, coins = 26150 }, "SOLD!", "You get $26,150.", ROW)
		after("nobody wants it", true, { said = crowd(4, 0) }, OWN, "NOBODY WANTED IT", "It is back in your back room.", ROW); after("nobody wants the fake", true, { truth = "fake", said = {} }, OWN, "NOBODY WANTED IT", "It is back. Now everybody knows it is fake.", ROW)
	end)
	t.test("after the stamp of the small auction", function()
		local function first(price) return { run = "practice", of = 2, n = 1, seller = false, price = price, worth = 100, callers = 4, said = crowd(3, 0) } end
		after("bought", false, first(25), { call = "real", right = true, won = true, coins = -15, row = 1, next = 20 }, "REAL AND YOURS!", "The other 3 said FAKE!\nYou paid $25. It is worth $100!", "Real people bid more!")
		after("wrong", false, first(), { call = "fake", right = false, row = 0, next = 10 }, "IT WAS REAL!", "The other 3 said FAKE too.", "Look at every line!")
		after("right, but no bid", false, first(), { call = "real", right = true, coins = 10, row = 1, next = 20 }, "IT WAS REAL!", "You were right!", "Look at every line!")
		after("no call", false, first(), { row = 0, next = 10 }, "IT WAS REAL!", "The other 3 said FAKE!", "Look at every line!")
		after("his duck", true, { run = "practice", of = 2, n = 2, truth = "fake", price = 80, winnerId = "bot2", fooled = 3, callers = 3, said = crowd(3, 3) }, { coins = 90, row = 1, next = 20 }, "YOU FOOLED ALL 3 BOTS!", "Sold for $80.", "Real people look closer!")
	end)
	t.test("what he has paid or got and what his right call has brought are two numbers", function()
		local function chips(want, own, o, mine)
			for k, x in { stage = "reveal", said = {}, fooled = 0, caught = 0, callers = 6, worth = 100 } do if o[k] == nil then o[k] = x end end
			for _, x in paper() do x.Text = "" end
			new("inspect", own); item("reveal", own, o, mine)
			soon(function() return paper()[1].Text ~= "" end, want, 5)
			local out, list, room = {}, nil, 0
			for _, x in part("Result"):GetDescendants() do if x:IsA("TextLabel") and string.find(x.Text, "^[%+%-]") then table.insert(out, x.Text); list = x.Parent.Parent; room += x.Parent.Size.X.Offset + 8 end end
			t.equal(table.concat(out, " "), want); t.ok(not list or room - 8 <= 320, want .. " needs " .. room)
		end
		chips("-$25 +$10", false, { truth = "real", price = 25 }, { call = "real", right = true, won = true, coins = -15 }); chips("-$25", false, { truth = "real", price = 25 }, { call = "fake", right = false, won = true, coins = -25 })
		chips("-$9,990 +$150 +10", false, { truth = "real", price = 9990 }, { call = "real", right = true, won = true, coins = -9840, eye = 10 }); chips("-$39,850 +10", false, { truth = "real", price = 40000 }, { call = "real", right = true, won = true, coins = -39850, eye = 10 })
		chips("-$40", false, { truth = "fake", price = 340 }, { call = "real", right = false, won = true, coins = -40, refund = 300 }); chips("+$10 +5", false, { truth = "fake", busted = true }, { call = "fake", right = true, won = true, coins = 10, eye = 5 })
		chips("", false, { truth = "fake", price = 40 }, { call = "real", right = false, won = true, coins = 0, refund = 40 })
		-- his own fake: "Sold for $80."
		chips("+$80 +$10", true, { truth = "fake", price = 80, fooled = 1 }, { coins = 90 }); chips("+$80", true, { truth = "fake", price = 80, fooled = 1 }, { coins = 80 }); chips("+$10", true, { truth = "fake", busted = true, caught = 4 }, { coins = 10 })
		chips("+$9,990 +$150", true, { truth = "fake", price = 9990, fooled = 1 }, { coins = 10140 }); chips("+$40,150", true, { truth = "fake", price = 40000, fooled = 1 }, { coins = 40150 })
		chips("+$90", true, { truth = "real", price = 80 }, { coins = 90 }) -- "You get $90." is one number already
	end)
	t.test("when the bids begin he sees the whole thing again, unless he is just looking at it", function()
		local home = 0
		local function thing(idle) -- it lies there, and so long ago he has looked at a place of it
			new("inspect", false)
			Auction.bench.look, Auction.bench.busy = setmetatable({ moved = false, home = function() home += 1 end }, { __index = function() return function() end end }), os.clock() - idle
			item("bid", false)
		end
		thing(5); t.equal(home, 1); item("bid", false, { top = 40, topId = 77, topName = "Ben" }); t.equal(home, 1, "only once"); thing(0.5); t.equal(home, 1); Auction.bench.look = nil
	end)
	t.test("nobody cheers when he has lost coins", function()
		local function hears(want, own, o, mine)
			for k, x in { stage = "reveal", said = {}, fooled = 0, caught = 0, callers = 6 } do if o[k] == nil then o[k] = x end end
			new("inspect", own); table.clear(heard); item("reveal", own, o, mine); soon(function() return table.find(heard, want) end, want .. ", heard: " .. table.concat(heard, " "), 5)
			for _, name in { "win", "good", "bad", "sale", "sly" } do t.ok(name == want or not table.find(heard, name), name .. " instead of " .. want) end
		end
		hears("win", false, { truth = "real", price = 90, worth = 100 }, { call = "real", right = true, won = true, coins = -80 }); hears("page", false, { truth = "real", price = 200, worth = 100 }, { call = "real", right = true, won = true, coins = -190 })
		hears("bad", false, { truth = "fake", price = 40 }, { call = "real", right = false, won = true, coins = -40 })
	end)
	t.test("a fake: below the big word stands what was wrong with it, the first two mistakes, for everybody", function()
		local function shows(note, o, want, own, mine)
			new("inspect", own or false); stamp(o, mine); soon(function() return Ui.seen(part("Word")) and part("Word").Text.Text ~= "" end, note, 5)
			local out = {}
			for _, x in part("Why"):GetChildren() do if x:IsA("Frame") then out[x.LayoutOrder] = x.Text.Text .. (x.Text.AutoLocalize and "" or " as it is") end end
			t.equal({ sees("Why"), out }, { #want > 0, want }, note)
		end
		shows("busted", { truth = "fake", tier = "Bad", busted = true, flaws = { seams = "The fold is crooked", count = "Only 5 big rivets", color = "Left eye is orange" } }, { "Only 5 big rivets", "Left eye is orange" })
		shows("the letters of a name are never translated", { truth = "fake", tier = "Good", fooled = 3, flaws = { label = "BOLTB0T" } }, { "BOLTB0T as it is" })
		shows("only the tools can see it", { truth = "fake", tier = "Perfect", fooled = 3, flaws = { weight = "80 g instead of 120 g" } }, { "80 g instead of 120 g" })
		shows("his own", { truth = "fake", tier = "Good", busted = true, flaws = { count = "Only 5 big rivets" } }, { "Only 5 big rivets" }, true, { row = 1, next = 20 })
		shows("it is real", { truth = "real" }, {}); shows("Factory Error", { truth = "odd", flaws = { count = "Only 5 big rivets" } }, {}); shows("nobody has said it", { truth = "fake", tier = "Good" }, {})
		new("inspect", false); t.no(sees("Why"), "the next item"); t.no(d.secret)
	end)
	t.test("without throws nobody is asked for anything", function()
		throws(0)
		new("inspect", false); stamp({ truth = "real" })
		soon(function() return reads("IT IS REAL!") end); t.equal(buttons(), {})
	end)
	t.test("three throws for one item, and a tomato only at a busted fake", function()
		throws(5); quiet()
		new("inspect", false); t.equal(buttons(), {}); stamp({ truth = "real" }); t.equal(buttons(), {}, "the big stamp falls first")
		soon(function() return #buttons() > 0 end); t.equal(buttons(), { "rose", "confetti" }); t.ok(reads("You have 5"))
		press(Throws.parts.rose); press(Throws.parts.confetti); press(Throws.parts.rose); press(Throws.parts.rose)
		t.equal(wishes("throw"), { { what = "rose" }, { what = "confetti" }, { what = "rose" } }); t.ok(said("That is enough for this one!"))
		throws(2); t.ok(reads("You have 2"))
		new("inspect", false); soon(function() return #buttons() == 0 end, "the next item comes")
		stamp({ truth = "fake", tier = "Lazy", busted = true, flaws = { count = "Only 5 big rivets" } })
		soon(function() return #buttons() > 0 end); t.equal(buttons(), { "rose", "confetti", "tomato" })
		quiet(); no = "You have no throws left!"
		press(Throws.parts.tomato); t.ok(said("You have no throws left!")); no = nil
		for _ = 1, 3 do press(Throws.parts.tomato) end; t.equal(#wishes("throw"), 4, "a no does not count")
		throws(0); t.ok(reads("You have 0")); quiet(); press(Throws.parts.rose); t.equal(wishes("throw"), {})
	end)
	t.test("everybody sees what somebody throws, but only when he is near", function()
		local cam = workspace.CurrentCamera.CFrame
		Net.send(me, "throw", { by = 5, what = "anvil", n = n }); t.equal(thrown, {})
		local near = (cam.Position - Vector3.new(0, 9, -112)).Magnitude < 230 and 1 or 0
		Net.send(me, "throw", { by = 5, what = "tomato", n = n }); t.equal(#thrown, near)
		Net.send(me, "throw", { by = 5, what = "tomato", n = n - 1 }); t.equal(#thrown, near, "this one was for the item before")
	end)
	t.test("what is still in the air when the next item comes does not land on it", function()
		local pattern, m = Throws.pattern, nil
		function Throws.pattern() return { Clone = function() m = Instance.new("Model"); Instance.new("Part", m).Anchored = true; return m end } end
		fly("rose", Vector3.new(0, 9, -80)); local first = m; t.ok(first.Parent); task.wait(0.1); t.ok(first.Parent, "it flies")
		new("inspect", false); soon(function() return first.Parent == nil end)
		fly("rose", Vector3.new(0, 9, -80)); local second = m; task.wait(1); t.ok(second.Parent, "a rose lies on the stage"); new("inspect", false); soon(function() return second.Parent == nil end)
		Throws.pattern = pattern
	end)
	t.test("the show is over: the window closes, and nothing stays in the memory of the device", function()
		Net.send(me, "lot", false); Net.send(me, "lotMe", false)
		soon(function() return Screens.now == nil end); t.equal(State.lot, nil); t.equal(State.lotMe, nil); t.equal(buttons(), {})
		State.phase = "Auction"; t.no(State.stage()); State.phase = "Bell"; t.ok(State.stage(), "there is no show, but the bell rings")
	end)
	function Ui.show(x, is) x.Visible = is end -- from here on without the little jump: only the finished window can be measured
	for name, size in Walls.sizes do
		t.test("nothing lies on something else on " .. name, function()
			walls.screen(size)
			local bad, root = {}, nil
			local function look(note)
				task.wait(); task.wait()
				walls.tidy("Auction", note, bad, { letter = 16, finger = 42 })
				root = Ui.home.AuctionScreen.Root
				local seen = {}
				for _, x in root:GetDescendants() do if (x:IsA("TextButton") and x.Name ~= "Glass" or x.Name == "Word" or x.Name == "Flaw" or x.Name == "Result" or x.Name == "Head" or x.Name == "Bubble" or x.Name == "Low") and Ui.seen(x) then table.insert(seen, x) end end
				for i, a in seen do
					if not walls.inside(walls.area(a), walls.area(root), 0) then table.insert(bad, note .. ": " .. a.Name .. " is outside of the screen") end
					for j = i + 1, #seen do
						local b = seen[j]
						if not a:IsDescendantOf(b) and not b:IsDescendantOf(a) and walls.touch(walls.area(a), walls.area(b), 1) then table.insert(bad, note .. ": " .. a.Name .. " and " .. b.Name) end
					end
				end
			end
			throws(0); has("nights", 1)
			new("inspect", true, nil, { lines = many }); look("my own item")
			new("inspect", false, { line = "Sentence 5" }); look("looking")
			item("bid", false, { line = "Sentence 5", top = 40, topId = "bot1", topName = "Rita" }, { call = "real" }); look("bidding")
			for _, name in Lines.names do -- all of it has room, and the letters did not have to shrink
				item("bid", false, { top = 40000, topId = "bot1", topName = name }, { call = "real" }); task.wait(); task.wait()
				local all, k = walls.area(part("Middle", "Low")), Ui.scale * Ui.small
				for _, x in part("Middle", "Low", "Who"):GetDescendants() do
					local a = x:IsA("GuiObject") and walls.area(x)
					if a and (a[1] < all[1] + 6 * k or a[3] > all[3] - 6 * k or a[2] < all[2] or a[4] > all[4]) then table.insert(bad, name .. ": " .. x.Name .. " has no room") end
					if x:IsA("TextLabel") and (not x.TextFits or x.TextBounds.Y < math.round(21 * k) - 0.5) then table.insert(bad, name .. ": the letters of " .. x.Text .. " are too small, " .. tostring(x.TextBounds / k)) end
				end
			end
			has("nights", 0); new("inspect", false); look("looking for the first time"); item("bid", false, { top = 40000, topId = "bot1", topName = "Professor Peek" }, { call = "real" }); look("bidding for the first time")
			new("inspect", false, { run = "practice", of = 2 }); look("practice, looking"); item("bid", false, { run = "practice", of = 2 }, { call = "real" }); look("practice, bidding")
			item("reveal", false, { run = "practice", of = 2, seller = false, truth = "real", price = 25, worth = 100, callers = 4, fooled = 0, caught = 0, said = crowd(3, 0) }, { call = "real", right = true, won = true, coins = -15, eye = 5, row = 1, next = 20 })
			soon(function() return Ui.seen(parts.next.gui) end, "NEXT", 5); task.wait(0.4); look("practice, the end"); t.ok(part("Result").ZIndex > part("Stamp").ZIndex, "the stamp must not cover the words"); has("nights", 1)
			throws(1250); new("inspect", false)
			stamp({ truth = "fake", tier = "Good", busted = true, flaws = { seams = "Pink shadow beside the monster", serial = "The number starts with VV instead of W" } }); soon(function() return #buttons() == 3 end); task.wait(1.6); look("throwing")
			local n = 0; for _, x in part("Why"):GetChildren() do if x.Name == "Flaw" then n += 1 end end; t.equal(n, 2, "both mistakes")
			Net.send(me, "lot", false); Net.send(me, "lotMe", false)
			t.equal(bad, {})
		end)
	end
	t.test("no message told him more than he may know", function() t.equal(d.secret, nil) end)
end
