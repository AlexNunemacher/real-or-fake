-- The window EXTRAS and the small card against the real server: what costs Robux is bought once, worn and hosted, nobody is asked twice, and everything can be read on a phone.
-- Roblox itself is played by a few lines here: the prices, the window where he pays, and the receipt
local Server = game:GetService("ServerScriptService").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Game = game:GetService("ReplicatedStorage").Game
local Device, Walls = require(script.Parent.Device), require(script.Parent.Walls)

return function(t)
	local Config, Fake = require(Game.Config), require(script.Parent.Fake)
	local SHOW, list, asset = Config.SHOW, {}, {}
	for i, q in Config.OFFERS do list[q.id], asset[q.id], q.asset = q, 900 + i, 900 + i end
	local Net = require(Game.Net)
	local Bus, Live, Stock, Shops, Profiles = require(Server.Bus), require(Server.Live), require(Server.Stock), require(Server.Shops), require(Server.Profiles)
	require(Server.Store).memory()
	require(Server.Models).off = true
	local Offers = require(Server.Offers) -- the server. The window is called Extras here
	local owns, tried, day, bills = {}, {}, 20000 * 86400, 0
	function Offers.owns(_, id) return owns[id] == true end
	function Offers.paid(_, id) return not tried[id] end
	function Offers.policy() return { IsPaidItemTradingAllowed = true } end
	Offers.wait = function() task.wait() end
	Profiles.time = function() return day end
	local d = Device.new(t, { screens = { "Offers", "Results" }, start = { Live, Stock, Shops, Offers } })
	local me, Ui, State, Screens = d.me, d.Ui, d.State, d.Screens
	local open, press, soon, said, quiet, reads = d.open, d.press, d.soon, d.said, d.quiet, function(text) return d.reads(Screens.now, text) end
	function Offers.find(id) return id == me.UserId and me or nil end
	local Extras, Results, Sounds, Line = Screens.get("Offers"), Screens.get("Results"), require(Client.Sounds), require(Client.Line)
	local Card, parts = Extras.card, Extras.parts
	Screens.add(Card)
	local walls = Walls.new(d)

	local looked, prompts, people, heard, chosen = {}, {}, 1, {}, nil -- what Roblox was asked, whose window it has opened, how many are here, the music that he has tried, where a controller stands
	function Ui.choose(b) chosen = b end
	local function fast(on) Extras.wait = on and function() task.wait(0.1) end or task.wait end -- minutes become moments
	function Extras.info(q) table.insert(looked, q.id); if owns.quiet then error("no answer") end return { PriceInRobux = q.robux + 1, IsForSale = q.id ~= "thunder" } end
	function Extras.prompt(q) table.insert(prompts, q.id) end
	function Extras.people() return people end
	function Sounds.try(name) table.insert(heard, name or "nothing") end
	local function sell(on) for id, q in list do q.asset = on and asset[id] or 0 end end
	local function pay(id) bills += 1; t.ok(Offers.receipt({ PlayerId = me.UserId, ProductId = asset[id], PurchaseId = "bill" .. bills }), id) end
	local function word(id) return parts[id].label.Text end
	local function rows() -- the offers that stand on this page
		local out = {}
		for _, q in Config.OFFERS do if Ui.seen(Ui.home.OffersScreen.Root.Panel.Body.Pages[q.page][q.id]) then table.insert(out, q.id) end end
		return out
	end
	local function wishes() -- without "open", that one comes every time
		local out = {}
		for _, q in d.wishes("offer") do if q.act ~= "open" then table.insert(out, q) end end
		return out
	end
	local function extra() return State.me.extra end

	t.test("nothing is for sale yet: SOON! with the planned price, and Roblox is not asked", function()
		sell(false)
		open("Offers", "looks")
		t.equal(rows(), { "kit" }); t.equal(word("kit"), "SOON!"); t.ok(reads(" " .. list.kit.robux)); t.ok(reads("Nothing here helps you win!"))
		press(parts.kit); t.ok(said("This comes soon!")); t.equal(wishes(), {}); t.equal(prompts, {}); t.equal(looked, {})
		t.equal(#d.wishes("offer"), 1, "the server knows that he looks at the list")
		sell(true)
	end)
	t.test("he sees more after his first auction, and all of it after his first sale", function()
		open("Offers", "show"); t.equal(rows(), {}); t.ok(reads("Come to your first auction"))
		Bus.fire("night", me, 1)
		soon(function() return #rows() == 3 end); t.equal(rows(), { "throws5", "throws25", "host" }); t.no(reads("Come to your first auction")); t.ok(reads("You have " .. SHOW.gift .. "."))
		press(parts.looks); t.equal(rows(), { "kit", "gold" })
		Bus.fire("sold", me, { id = "boltbot" }, 90, "auction")
		soon(function() return #rows() == 5 end); t.equal(rows(), { "kit", "stars", "thunder", "fireworks", "gold" })
		press(parts.show); t.equal(rows(), { "throws5", "throws25", "host" })
	end)
	t.test("the prices come from Roblox, once. What Roblox does not sell stays SOON!", function()
		table.clear(looked)
		open("Offers", "looks")
		soon(function() return word("gold") ~= "..." end)
		for _, id in { "kit", "stars", "fireworks", "gold" } do t.ok(string.find(word(id), " " .. list[id].robux + 1, 1, true), id .. ": " .. word(id)) end
		t.equal(word("thunder"), "SOON!")
		local n = #looked
		t.ok(n <= #Config.OFFERS)
		open("Offers", "show"); open("Offers", "looks"); t.equal(#looked, n, "a price is good for some minutes")
		quiet(); press(parts.thunder); t.equal(wishes(), {}); t.ok(said("This comes soon!"))
	end)
	t.test("Roblox does not answer at once: the price comes by itself, and nobody says that it comes soon", function()
		quiet(); fast(true); owns.quiet, list.stars.asset = true, 990
		open("Offers", "looks"); t.equal(word("stars"), "..."); press(parts.stars); t.ok(said("One moment, please!")); t.no(said("This comes soon!")); t.equal(wishes(), {})
		owns.quiet = nil; soon(function() return string.find(word("stars"), " " .. list.stars.robux + 1, 1, true) ~= nil end)
		list.stars.asset = asset.stars; fast(false)
	end)
	t.test("one press, one window of Roblox, and it is his when the receipt comes", function()
		quiet(); table.clear(prompts)
		open("Offers", "looks")
		press(parts.kit); press(parts.kit); press(parts.gold); t.equal(prompts, { "kit" }); t.equal(#wishes(), 1); t.equal(wishes()[1].act, "buy")
		Extras.closed(asset.gold, true); press(parts.gold); t.equal(prompts, { "kit" }, "the window of another one")
		Extras.closed(asset.kit, false); press(parts.kit); t.equal(prompts, { "kit", "kit" })
		pay("kit"); Extras.closed(asset.kit, true)
		soon(function() return word("kit") == "ON" end); t.equal(extra().look, { stamp = "kit" }); t.equal(extra().throws, SHOW.gift + 5)
		t.ok(Live.shop(Shops.plot(me)):GetAttribute("Open"))
		quiet(); press(parts.kit); t.equal(prompts, { "kit", "kit" }); t.equal(wishes(), { { act = "wear", id = "kit" } })
		soon(function() return word("kit") == "OFF" end); press(parts.kit); soon(function() return word("kit") == "ON" end)
	end)
	t.test("paid, but it is not here yet: the button waits, so nobody pays twice", function()
		quiet(); table.clear(prompts)
		open("Offers", "show")
		local n, price = extra().throws, word("throws5")
		press(parts.throws5); Extras.closed(asset.throws5, true); t.equal(word("throws5"), "COMING!")
		press(parts.throws5); press(parts.throws25); t.equal(prompts, { "throws5" }); t.ok(said("It is on its way!"))
		Screens.close(); open("Offers", "show"); press(parts.throws5); t.equal(prompts, { "throws5" }, "also when he opens this window again")
		pay("throws5"); soon(function() return word("throws5") == price end); t.equal(extra().throws, n + 5); t.equal(chosen, parts.throws5, "a controller goes on where it was")
		fast(true); press(parts.throws5); Extras.closed(asset.throws5, true); soon(function() return word("throws5") == price end, "it never comes: he can press again after a while")
		fast(false); press(parts.throws5); Extras.closed(asset.throws5, false); t.equal(word("throws5"), price); t.equal(#prompts, 3); t.equal(extra().throws, n + 5)
	end)
	t.test("the server says no, or the window of Roblox does not open: he can try again", function()
		quiet(); table.clear(prompts)
		open("Offers", "show")
		local prompt = Extras.prompt
		function Extras.prompt() error("no window") end
		press(parts.throws5); press(parts.throws25); t.equal(#wishes(), 2)
		Extras.prompt = prompt
		press(parts.throws5); t.equal(prompts, { "throws5" }); Extras.closed(asset.throws5, false)
	end)
	t.test("two effects: only one is on", function()
		open("Offers", "looks")
		owns[asset.stars], owns[asset.fireworks] = true, true
		State.tell("offer", { act = "open" })
		soon(function() return word("stars") == "ON" end, "he sees at once what he has bought"); t.equal(word("fireworks"), "OFF")
		press(parts.fireworks); soon(function() return word("fireworks") == "ON" end); t.equal(word("stars"), "OFF"); t.equal(extra().look.fx, "fireworks")
		press(parts.fireworks); soon(function() return word("fireworks") == "OFF" end); t.equal(extra().look.fx, nil)
		local wear = list.thunder.wear
		list.thunder.wear = nil; owns[asset.thunder] = true; State.tell("offer", { act = "open" })
		soon(function() return reads("YOURS!") end); t.no(Ui.seen(parts.thunder.gui), "there is nothing to put on"); list.thunder.wear, owns[asset.thunder] = wear, nil; State.tell("offer", { act = "open" })
	end)
	t.test("a free trial: he wears it at once, sees the price and can keep it", function()
		quiet(); table.clear(prompts)
		open("Offers", "looks"); t.equal(word("kit"), "ON"); owns[asset.gold], tried[asset.gold] = true, true; Offers.bought(me, list.gold)
		soon(function() return reads("You try it until you leave") end); t.ok(string.find(word("gold"), " " .. list.gold.robux + 1, 1, true), word("gold")); t.equal(extra().look.stamp, "gold"); t.equal(word("kit"), "OFF")
		press(parts.kit); soon(function() return word("kit") == "ON" end); t.equal(extra().look.stamp, "kit"); press(parts.kit); soon(function() return word("kit") == "OFF" end); t.equal(extra().look.stamp, "gold", "his own is off, so he sees again what he tries")
		press(parts.gold); t.equal(prompts, { "gold" }); Extras.closed(asset.gold, true); t.equal(word("gold"), "COMING!"); tried[asset.gold] = nil; Offers.bought(me, list.gold)
		soon(function() return word("gold") == "ON" end); t.no(reads("You try it until you leave")); quiet(); press(parts.gold); t.equal(wishes(), { { act = "wear", id = "gold" } })
		owns[asset.gold] = nil; State.tell("offer", { act = "open" }); soon(function() return not extra().owns.gold end); State.tell("offer", { act = "wear", id = "kit" }); soon(function() return word("kit") == "ON" end)
	end)
	t.test("host a show: his music, his lights, his turn", function()
		quiet(); table.clear(prompts); table.clear(heard)
		fast(true); open("Offers", "show"); press(parts.host); t.ok(reads("HOST A SHOW")); t.equal(rows(), {}); t.ok(reads("needs " .. SHOW.least .. " players")); t.equal(chosen, parts["music_" .. SHOW.music[1].id])
		press(parts.turn); t.ok(said("needs " .. SHOW.least)); t.equal(wishes(), {})
		for i = 2, SHOW.least do Profiles.enter(Fake.player("P" .. i)) end
		people = SHOW.least; soon(function() return reads("Your turn: the next auction!") end, "somebody has come while he looks at this page"); fast(false)
		people = 1; State.set("phase", State.phase); t.no(reads("Your turn: the next auction!")); people = SHOW.least; quiet(); press(parts.turn); t.no(said("soon!")); t.equal(prompts, {}); t.ok(reads("Your turn: the next auction!"), "pressed in the second in which somebody comes: no wrong words, and the button wakes up")
		press(parts.music_jazz); press(parts.music_jazz); t.equal(heard, { "music_jazz" }); press(parts.lights_party)
		t.ok(reads("Your turn: the next auction!"))
		local real = State.me.extra; Offers.step(1e6) -- somebody else gets the place in the moment when he presses, and his screen does not know it yet
		local other = nil; for p in Profiles.all() do if p ~= me then other = other or p end end
		Bus.fire("night", other, 4); t.ok((Net.call("offer", other, { act = "buy", id = "host" }))); State.me.extra = real
		press(parts.turn); t.equal(prompts, {}, "he has read another place, so he does not pay"); t.ok(said("Somebody was faster!")); t.equal(wishes()[2], { act = "stop" }); t.ok(reads("Your turn: in 2 auctions."))
		Net.call("offer", other, { act = "stop" }); soon(function() return reads("Your turn: the next auction!") end); quiet()
		press(parts.turn); t.equal(prompts, { "host" }); t.equal(wishes(), { { act = "buy", id = "host", music = "jazz", lights = "party" } })
		Screens.close(); open("Offers", "host"); press(parts.turn); t.equal(prompts, { "host" }, "one window of Roblox is open already")
		Extras.closed(asset.host, false); t.equal(wishes()[2], { act = "stop" }, "somebody else can have his turn"); t.equal(extra().waits, 0)
		press(parts.turn); Extras.closed(asset.host, true); t.equal(word("turn"), "COMING!"); press(parts.back); t.equal(word("host"), "COMING!"); press(parts.host); press(parts.turn); t.equal(#prompts, 2); pay("host")
		soon(function() return word("turn") == "IN LINE!" end); t.ok(reads("You host the next auction!")); t.ok(Offers.first(me))
		quiet(); press(parts.turn); t.equal(d.told, {}); t.equal(wishes(), {})
		press(parts.music_happy); t.equal(wishes(), { { act = "host", music = "happy", lights = "party" } })
		local show = Offers.begin({ [me] = true }); t.equal({ show.music, show.lights }, { "happy", "party" })
		soon(function() return word("turn") ~= "IN LINE!" end); t.equal(extra().hosts, 0)
		press(parts.back); t.equal(rows(), { "throws5", "throws25", "host" }); t.equal(heard[#heard], "nothing"); t.equal(chosen, parts.throws5)
	end)
	t.test("he has a show already: he takes his turn without paying", function()
		pay("host"); table.clear(prompts)
		open("Offers", "show"); t.equal(word("host"), "MY SHOW"); press(parts.host); t.equal(word("turn"), "TAKE MY TURN")
		press(parts.turn); soon(function() return word("turn") == "IN LINE!" end); t.equal(prompts, {})
	end)
	local turns, turn = {}, Line.turn -- whoever asks for the card, and what it was told
	function Line.turn(kind, o)
		if kind ~= "card" then return turn(kind, o) end
		local q = { still = o.still }
		table.insert(turns, q)
		q.came = turn(kind, o)
		return q.came
	end
	local function night(...) -- one auction. Every thing: the news for him, the news for everybody
		State.set("phase", "Bell"); State.set("phase", "Auction")
		table.clear(turns)
		for n, q in { ... } do
			local mine, lot = table.clone(q[1]), table.clone(q[2])
			mine.run, mine.n, lot.run, lot.n, lot.of, lot.stage = q.run or "big", n, q.run or "big", n, select("#", ...), "reveal"
			State.set("lotMe", mine); State.set("lot", lot)
		end
		State.set("lot", { run = "big", n = 1, of = 1, stage = "over" }); State.set("lotMe", false)
		State.set("phase", "Results")
		Net.send(me, "results", {})
	end
	local RIGHT = { { right = true }, { truth = "real" } }
	t.test("the card comes once, after a good auction and after its winners, and leads to this offer", function()
		Screens.close()
		quiet()
		Profiles.leave(me); day += SHOW.visit + 1; Profiles.enter(me) -- his second visit. The kit is his, so the card is for the Gold Card, from the third visit on
		t.equal(State.me.extra.card, nil)
		Profiles.leave(me); day += SHOW.visit + 1; Profiles.enter(me)
		soon(function() return extra().card == "gold" end)
		owns[asset.gold] = true; State.tell("offer", { act = "open" }); soon(function() return extra().card == nil end, "he has bought it before the card came")
		owns[asset.gold] = nil; State.tell("offer", { act = "open" }); soon(function() return extra().card == "gold" end); quiet()
		Line.start(); Results.start(); Extras.watch()
		State.set("phase", "Shop"); task.wait(0.3); t.equal({ Screens.now, #turns }, { nil, 0 }, "not without an auction")
		night(RIGHT)
		soon(function() return Screens.now == "Results" end, "the winners go first")
		soon(function() return #turns == 1 end, "it waits", 3); State.set("phase", "Shop"); task.wait(0.7); t.equal(Screens.now, "Results")
		press(Results.parts.done); t.equal(Screens.now, nil, "a little rest between the two")
		soon(function() return Screens.now == "Card" end, "now", 3)
		t.ok(reads(string.upper(list.gold.name))); t.ok(reads(list.gold.text)); t.equal(wishes(), { { act = "seen" } })
		press(Card.parts.view); press(Card.parts.no); t.equal(Screens.now, "Card", "these were meant for something else, the card has come by itself")
		soon(function() return extra().card == nil end)
		task.wait(0.65); press(Card.parts.view); t.equal(Screens.now, "Offers"); t.equal(rows(), { "kit", "stars", "thunder", "fireworks", "gold" })
		soon(function() return chosen == parts.gold end, "a controller stands on the offer of the card, not on the first one of the list")
		Screens.close()
		Profiles.leave(me); day += SHOW.visit + 1; Profiles.enter(me); task.wait(0.1); t.equal(extra().card, nil, "never again")
	end)
	t.test("the card stays away when the auction was not good for him, and when something bad comes in between", function()
		Profiles.tell(me, { extra = { throws = 0, hosts = 0, owns = {}, show = {}, look = {}, waits = 0, card = "gold" } })
		fast(true)
		open("Offers", "looks"); quiet() -- as long as he looks at something else the card waits, so there is time to ask
		local function after(want, note, ...) night(...); task.wait(0.25); t.equal(#turns, want, note); return turns[1] end
		after(0, "nothing good", { { right = false }, { truth = "real" } }, { {}, { truth = "fake", price = 90 } }, { { won = true }, { truth = "fake", busted = true } })
		after(0, "he has bought a fake", RIGHT, { { right = false, won = true }, { truth = "fake", price = 90 } }, RIGHT)
		after(0, "his fake was caught", RIGHT, { { mine = true }, { truth = "fake", busted = true } })
		after(0, "the small auction of the lesson does not count", { { right = true }, { truth = "real" }, run = "practice" })
		State.set("phase", "Bell"); State.set("lotMe", { run = "big", n = 1, right = true }); State.set("lot", { run = "big", n = 2, stage = "reveal", truth = "real" }); Net.send(me, "results", {}); task.wait(0.25); t.equal(#turns, 0, "the news for him was about another thing")
		for note, q in { ["right"] = RIGHT, ["he has bought a real one"] = { { won = true }, { truth = "real", price = 300 } }, ["his fake was sold"] = { { mine = true }, { truth = "fake", price = 90 } } } do t.ok(after(1, note, q).still(), note) end
		for note, fn in { ["something hurts"] = function() State.say("Your fake was caught!", "bad") end, ["a customer brings it back"] = function() Net.send(me, "back", { id = "boltbot", price = 90 }) end, ["the next auction"] = function() State.set("phase", "Bell") end,
			["it is his already"] = function() Profiles.tell(me, { extra = { throws = 0, hosts = 0, owns = {}, show = {}, look = {}, waits = 0 } }) end } do
			Profiles.tell(me, { extra = { throws = 0, hosts = 0, owns = {}, show = {}, look = {}, waits = 0, card = "gold" } })
			local q = after(1, note, RIGHT); t.ok(q.still(), note)
			State.say("Nice!", "good"); t.ok(q.still(), "that does no harm")
			fn(); t.no(q.still(), note)
			soon(function() return q.came == false end, note)
		end
		t.equal(wishes(), {}, "he has not seen it")
		State.set("lot", false); State.set("phase", "Shop"); fast(false); Screens.close()
	end)

	task.wait(0.4) -- the last window has shrunk away
	function Ui.show(x, is) x.Visible = is end -- from here on without the little jump: only the finished window can be measured
	local all, off = {}, { throws = 0, hosts = 0, owns = {}, show = {}, look = {}, waits = 0 }
	for i, q in Config.OFFERS do all[i] = q.id end
	local rich = { throws = 1234, hosts = 2, owns = { kit = true, gold = true, stars = true, thunder = true, fireworks = true }, show = all, look = { stamp = "gold", fx = "thunder" }, waits = 7 }
	local function with(v, o) v = table.clone(v); for k, x in o do v[k] = x end return v end
	for name, size in Walls.sizes do
		t.test("everything can be read and pressed on " .. name, function()
			local bad = {}
			walls.screen(size)
			for note, q in { ["first day"] = { off, 1, true }, ["for sale"] = { with(off, { show = all }), 1, true }, ["soon"] = { with(off, { show = all, throws = 3 }), 1, false }, ["everything"] = { rich, 8, true },
				["in line"] = { with(rich, { turn = 1 }), 8, true }, ["a trial"] = { with(rich, { trial = { gold = true, stars = true } }), 8, true }, ["far in line"] = { with(off, { show = all, turn = 12, waits = 12 }), 8, true }, ["a long line"] = { with(off, { show = all, waits = 12 }), 8, true } } do
				people = q[2]
				sell(q[3])
				Profiles.tell(me, { extra = q[1] })
				for _, page in { "looks", "show", "host" } do
					Screens.open("Offers", page)
					for _, y in page == "host" and { 0 } or { 0, 1e5 } do
						if page ~= "host" then Ui.home.OffersScreen.Root.Panel.Body.Pages[page].CanvasPosition = Vector2.new(0, y) end
						task.wait(); task.wait()
						walls.tidy("Offers", note .. ", " .. page .. (y > 0 and ", at the end" or ""), bad)
					end
				end
			end
			for id in SHOW.cards do
				Screens.open("Card", id)
				task.wait(); task.wait()
				walls.tidy("Card", "card " .. id, bad)
			end
			sell(true)
			t.equal(bad, {})
		end)
	end
	t.test("no message told him more than he may know", function() t.equal(d.secret, nil) end)
	t.equal(Bus.errors, 0)
end
