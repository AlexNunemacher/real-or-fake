-- The windows for my items against the real Stock: a press does what it says, once, and the server allows everything that a screen offers.
-- What Shops and Auction answer is played by a few lines here, as the contract says
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game
local Device, Fake, Show = require(script.Parent.Device), require(script.Parent.Fake), require(script.Parent.Screens_Look)

return function(t)
	local Config, Catalog, Rules, Lines, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines), require(Game.Net)
	local Forge, Profiles, Stock = require(Server.Forge), require(Server.Profiles), require(Server.Stock)
	local dice, phase, d = Random.new(1), "Shop", nil

	---------------------------------------------------------------- what other modules answer in the game
	local function waiting() for _, item in Stock.items(d.me) do if item.at == "auction" then return item end end return nil end
	local noTime = false -- true: he may not look at it now
	Net.handle("look", { uid = "word" }, function(player, data)
		local item = Stock.get(player, data.uid)
		if not item then return false, "gone" end
		if noTime then return false, "Not now, please!" end
		local m = Instance.new("Model")
		m.Name, m.Parent = "k" .. #d.drawer:GetChildren() + 1, d.drawer
		return true, { key = m.Name, item = Stock.view(item) }
	end)
	Net.handle("lookTest", { uid = "word", tool = "word" }, function(player, data)
		local item = Stock.get(player, data.uid)
		if not item or not Profiles.get(player).tools[data.tool] then return false, "unknown" end
		item.tested[Config.FINDS[data.tool]] = true
		Stock.touch(player, item)
		return true, Stock.view(item)
	end)
	Net.handle("lookDone", {}, function() d.drawer:ClearAllChildren(); return true end)
	Net.handle("send", { uid = "word?" }, function(player, data)
		if phase ~= "Shop" and phase ~= "Bell" then return false, "late" end
		local old, new = waiting(), data.uid and Stock.get(player, data.uid)
		if data.uid and not new then return false, "gone" end
		if new then
			local ok, why = Stock.move(player, new.uid, "auction")
			if not ok then return false, why end
		end
		if old and old ~= new then Stock.move(player, old.uid, "back") end
		return true
	end)
	Net.handle("stand", {}, function() return phase == "Bell" or phase == "Auction", "late" end)
	Net.handle("upgrade", {}, function(player)
		local data = Profiles.get(player)
		local new = Config.SHOP[data.shop + 1]
		if not new then return false, "unknown" end
		if not Stock.pay(player, new.price, "upgrade") then return false, Stock.why(player, new.price) end
		data.shop += 1
		Profiles.tell(player, { shop = data.shop })
		return true
	end)

	---------------------------------------------------------------- hands and eyes
	d = Device.new(t, { screens = { "Stock", "Item", "Look", "Tonight", "Upgrade" }, start = { Stock } })
	local me, Ui, State, Screens, buttons, asked, told, big = d.me, d.Ui, d.State, d.Screens, d.buttons, d.asked, d.told, d.big
	local quiet, open, press, wishes, soon, words, reads, said = d.quiet, d.open, d.press, d.wishes, d.soon, d.words, d.reads, d.said
	local drawer, pile = d.drawer, nil
	Screens.get("Look").drawer = drawer
	local function day(new) phase = new; State.set("phase", new) end
	local CALM = 0.33 -- so long a window does not listen when it is new, or when other buttons have come under the finger
	local function fresh(shop, coins, tools) -- an empty shop, all windows closed
		d.slow = false
		Screens.close()
		for uid in table.clone(Stock.items(me)) do Stock.remove(me, uid) end
		local data = Profiles.get(me)
		data.shop, data.tools = shop or 1, tools or {}
		Stock.pay(me, Stock.coins(me), "test")
		Stock.earn(me, coins or 300, "test")
		Profiles.tell(me, { shop = data.shop, tools = data.tools, extra = {} })
		State.set("lot", false)
		day("Shop")
		quiet()
	end
	local function give(o, at, more) -- a real Boltbot without a scratch, and what else you want
		local q = { id = "boltbot", fake = false, wear = false }
		for k, v in o or {} do q[k] = v end
		local item = Forge.make(dice, q)
		for k, v in more or {} do item[k] = v end
		Stock.add(me, item)
		if at then t.equal({ Stock.move(me, item.uid, at) }, { true }) end
		return item
	end
	local function card(name, item) return buttons[Screens.get(name).pile.cards[item.uid].gui] end

	---------------------------------------------------------------- MY ITEMS
	t.test("my items: a new player has nothing, and a tap does no harm", function()
		fresh()
		local p = open("Stock")
		t.no(Ui.seen(p.fill.gui)); t.ok(reads("Stock", "0 / 8"))
		press(p.place1)
		t.equal({ #asked, #told }, { 0, 1 })
	end)
	t.test("my items: 24 cards, and a change builds only what is new", function()
		fresh(2)
		local all = {}
		for i = 1, 24 do all[i] = give({ id = Catalog.launch[i % #Catalog.launch + 1] }, i <= 8 and i or nil) end
		open("Stock")
		pile = Screens.get("Stock").pile
		local function count() local n = 0; for _ in pile.cards do n += 1 end return n end
		soon(function() return count() == 24 end)
		t.ok(reads("Stock", "16 / 16 FULL!"))
		local before, same = d.pictures, pile.cards[all[1].uid]
		Net.call("price", me, { uid = all[1].uid, price = Rules.worth(all[1]) * 1.2 })
		Net.call("sticker", me, { uid = all[2].uid, mark = "FAKE" })
		t.equal(same.gui.Price.Text.Text, Rules.short(all[1].price)); t.ok(reads("Stock", "FAKE?"))
		Stock.remove(me, all[3].uid)
		Stock.move(me, all[9].uid, 3)
		t.equal({ d.pictures - before, count(), pile.cards[all[1].uid] == same }, { 0, 23, true })
		local new = give()
		t.equal({ d.pictures - before, count() }, { 1, 24 }); t.ok(pile.cards[new.uid])
	end)
	t.test("my items: FILL MY SHELF takes only what may stand there, the best first, for the normal price", function()
		fresh(1)
		local no = { give({ fake = true }, nil, { state = "fake" }), give({ fake = true, id = "yeti350" }, nil, { state = "fake", trophy = true }), give({ id = "yeti350" }, nil, { sticker = "FAKE" }) }
		local waits, there = give({ id = "yeti350" }, "auction"), give({}, 2)
		local dirty, plain, dear = give({ wear = "dirty" }), give(), give({ id = "yeti350" })
		local p = open("Stock")
		press(p.fill)
		t.equal({ dear.at, there.at, plain.at, dirty.at }, { 1, 2, 3, 4 })
		t.equal({ dear.price, plain.price, dirty.price }, { 400, 100, Rules.looks(dirty) })
		for _, item in no do t.equal(item.at, "back") end
		t.equal({ waits.at, #asked, #told }, { "auction", 3, 0 })
		t.no(Ui.seen(p.fill.gui), "nothing to do any more")
	end)
	t.test("my items: so many places are empty, and a full shelf is something good", function()
		fresh(1)
		local screen = Screens.get("Stock")
		open("Stock")
		t.equal({ screen.shelf() }, { 4, 4, 0 }); t.ok(reads("Stock", "Buy things from your customers!"))
		give(); give({ fake = true }, nil, { state = "fake" }); give({}, "auction")
		t.equal({ screen.shelf() }, { 4, 4, 1 }, "a proven fake cannot stand there, and one waits for the auction")
		for slot = 1, 4 do give({}, slot) end
		t.equal({ screen.shelf() }, { 0, 4, 0 }); t.ok(reads("Stock", "Full! It sells\nday and night."))
	end)
	t.test("my items: something is gone while the shelf is being filled", function()
		fresh(1)
		local a, b, c = give({ id = "yeti350" }), give(), give()
		local p = open("Stock")
		d.slow = true
		press(p.fill)
		t.no(p.fill.on, "gray until the answer is there")
		press(p.fill); press(card("Stock", b)); press(p.place3)
		t.equal({ #asked, Screens.now }, { 1, "Stock" })
		Stock.remove(me, a.uid)
		d.slow = false
		soon(function() return p.fill.on end)
		t.equal(#told, 0)
		press(p.fill)
		t.equal(b.at + c.at, 3)
	end)
	t.test("my items: first an empty place, then a thing", function()
		fresh(2)
		local real, fake, trophy = give(), give({ fake = true }, nil, { state = "fake" }), give({ fake = true }, nil, { state = "fake", trophy = true })
		local waits, there = give({}, "auction"), give({}, 1)
		local p = open("Stock")
		press(p.place3)
		for _, item in { fake, trophy, waits, there } do press(card("Stock", item)) end
		t.equal({ #asked, #told }, { 0, 4 }, "these cannot stand there, and somebody says why")
		press(card("Stock", real))
		t.equal({ real.at, real.price }, { 3, 100 })
		press(p.place101); press(card("Stock", trophy))
		press(p.place102); press(card("Stock", fake))
		t.equal({ trophy.at, fake.at, #told }, { 101, 102, 4 })
		-- the place was filled by something else in the meantime
		press(p.place5)
		give({}, 5)
		quiet()
		press(card("Stock", real))
		t.equal({ #asked, Screens.now }, { 0, "Item" }, "nothing is chosen any more, so a tap opens the thing")
	end)
	t.test("my items: the shop gets bigger while I look at it", function()
		fresh(1)
		local on, back = give({}, 4), give()
		local p = open("Stock")
		Profiles.get(me).shop = 2
		Profiles.tell(me, { shop = 2 })
		soon(function() return pile.cards[on.uid] ~= nil and pile.cards[back.uid] ~= nil end)
		t.ok(Ui.seen(p.place8.gui)); t.ok(Ui.seen(p.place102.gui)); t.no(Ui.seen(p.place4.gui)); t.ok(reads("Stock", "1 / 16"))
		press(p.fill)
		t.equal(back.at, 1)
	end)

	---------------------------------------------------------------- one thing
	local NAMES = { "fast", "normal", "slow", "less", "more", "back", "look", "send", "show", "bigger", "real", "fake", "trash" }
	local PROVEN, TROPHY = { state = "fake" }, { state = "fake", trophy = true, fooled = 3 }
	local KINDS = { -- shop, thing, place, what else, the buttons it has to have
		{ 1, {}, nil, {}, "fast normal slow look send real fake trash" },
		{ 1, {}, 1, {}, "less more back look send real fake trash" },
		{ 1, {}, "auction", {}, "back look real fake" },
		{ 1, {}, nil, { state = "real" }, "fast normal slow look send trash" },
		{ 1, { fake = true }, nil, PROVEN, "look send trash" },
		{ 2, { fake = true }, nil, PROVEN, "look send show trash" },
		{ 2, { fake = true }, 101, PROVEN, "back look trash" }, -- from a show stand nothing goes to the auction
		{ 1, { fake = true }, nil, TROPHY, "look bigger trash" },
		{ 2, { fake = true }, nil, TROPHY, "look show trash" },
		{ 2, { fake = true }, 102, TROPHY, "back look trash" },
		{ 1, { odd = "count" }, nil, { state = "odd" }, "fast normal slow look trash" },
		{ 2, { odd = "count" }, 1, { state = "odd" }, "less more back look trash" },
		{ 2, {}, 101, {}, "back look real fake trash" },
		{ 2, {}, nil, {}, "fast normal slow look send show real fake trash" },
		{ 2, {}, nil, { state = "real" }, "fast normal slow look send show trash" },
		{ 2, { odd = "count" }, nil, { state = "odd" }, "fast normal slow look show trash" },
	}
	local function visible(p)
		local out = {}
		for _, name in NAMES do if Ui.seen(p[name].gui) then table.insert(out, name) end end
		return table.concat(out, " ")
	end
	t.test("item: every place has its buttons, and the server says yes to each of them", function()
		for i, q in KINDS do
			fresh(q[1])
			local item = give(q[2], q[3], q[4])
			local home = item.at
			local p = open("Item", { uid = item.uid })
			t.equal(visible(p), q[5], "kind " .. i)
			for _, name in { "fast", "normal", "slow", "back", "send", "show", "real", "fake" } do
				if not Ui.seen(p[name].gui) then continue end
				quiet(); task.wait(CALM)
				press(p[name])
				t.equal({ #asked, #told }, { 1, 0 }, "kind " .. i .. ", " .. name)
				if item.at ~= home then Stock.move(me, item.uid, "back"); Stock.move(me, item.uid, home) end
			end
		end
	end)
	t.test("item: a full shelf offers no price, and full stands take no trophy", function()
		fresh(2)
		local on, item, trophy = {}, give(), give({ fake = true }, nil, TROPHY)
		for i, at in { 1, 2, 3, 4, 5, 6, 7, 8, 101, 102 } do on[i] = give({}, at) end
		local p = open("Item", { uid = item.uid })
		t.equal(visible(p), "look send show real fake trash"); t.ok(reads("Item", "Your shelf is full!\nIt sells day and night.")); t.no(p.show.on)
		Stock.remove(me, on[3].uid)
		t.equal(visible(p), "fast normal slow look send show real fake trash")
		p = open("Item", { uid = trophy.uid })
		quiet()
		press(p.show)
		t.equal({ p.show.on, #asked, #told }, { false, 0, 1 })
		Stock.remove(me, on[9].uid)
		press(p.show)
		t.equal(trophy.at, 101)
	end)
	t.test("item: what everybody here has seen cannot go on this stage again, and the gray button says so", function()
		fresh(2)
		for i, q in { { {}, {} }, { {}, { state = "real" } }, { { fake = true }, { state = "fake", fooled = 2 } } } do
			q[2].ran = game.JobId
			local item = give(q[1], nil, q[2])
			local p = open("Item", { uid = item.uid })
			quiet(); press(p.send)
			t.equal({ p.send.on, #asked, #told, told[1] and told[1].text, item.at }, { false, 0, 1, Lines.seen, "back" }, "thing " .. i)
			item.ran = "another server"; Stock.touch(me, item)
			t.ok(p.send.on, "on his next visit it may go"); press(p.send); t.equal({ #asked, item.at }, { 1, "auction" }, "thing " .. i)
		end
	end)
	t.test("item: whom Roblox does not let trade gets no SEND, and it comes back when that changes", function()
		fresh(2)
		for i, q in { { give(), "fast normal slow look show real fake trash" }, { give({}, 1), "less more back look real fake trash" }, { give({ fake = true }, nil, PROVEN), "look show trash" } } do
			local p = open("Item", { uid = q[1].uid })
			t.ok(Ui.seen(p.send.gui), "thing " .. i)
			Profiles.tell(me, { extra = { trades = false } }); t.equal(visible(p), q[2], "thing " .. i)
			Profiles.tell(me, { extra = {} }); t.ok(Ui.seen(p.send.gui), "thing " .. i)
		end
	end)
	t.test("item: a proven fake says how many bidders it has fooled", function()
		fresh(2)
		for _, q in { { nil, "It is a FAKE. This is wrong:" }, { 0, "It is a FAKE. This is wrong:" }, { 1, "It is a FAKE. It fooled 1 bidder!" }, { 1234, "It is a FAKE. It fooled 1,234 bidders!" } } do
			local item = give({ fake = true }, nil, { state = "fake", fooled = q[1] })
			for _, at in { "back", 101 } do
				Stock.move(me, item.uid, at)
				open("Item", { uid = item.uid }); t.ok(reads("Item", q[2]), q[2])
			end
			Stock.remove(me, item.uid)
		end
		open("Item", { uid = give({ fake = true }, nil, TROPHY).uid })
		t.ok(reads("Item", "It fooled 3 bidders!")); t.ok(reads("Item", "It is a FAKE. That is proven!"), "a trophy says it in its big sentence, once is enough")
		open("Item", { uid = give({ fake = true }, nil, { state = "fake", trophy = true }).uid }); t.ok(reads("Item", "You keep it as a trophy!"), "it has fooled nobody")
		local twice = give({ fake = true, seen = { "count", "label" } }, nil, { state = "fake" })
		open("Item", { uid = twice.uid })
		local words, book = {}, Catalog.items[twice.id]
		for _, x in Ui.home.ItemScreen:GetDescendants() do if x:IsA("TextLabel") and x.Text ~= "" and Ui.seen(x) then words[x.Text] = x.AutoLocalize end end
		t.equal({ words[book.count[2]], words[book.label[2]] }, { true, false }, "Roblox translates the sentence, but not the letters on the thing")
	end)
	t.test("item: the price on the button is the price on the shelf", function()
		for _, o in { {}, { id = "yeti350", wear = "dirty" }, { id = "henryslostcrown" }, { odd = "count" } } do
			fresh(1)
			local item = give(o, nil, { state = o.odd and "odd" or nil })
			local p = open("Item", { uid = item.uid })
			for i, name in { "fast", "normal", "slow" } do
				local text = p[name].price.Text
				task.wait(CALM); press(p[name])
				t.equal(text, Rules.money(item.price), item.id .. " " .. name)
				t.near(item.price / Rules.worth(item), Config.PRICE.choices[i], 0.03)
				Stock.move(me, item.uid, "back")
			end
		end
	end)
	t.test("item: plus and minus reach exactly the limits of the server, and closing takes the price with it", function()
		for _, o in { { id = "yeti350", k = 0.8625 }, { id = "henryslostcrown", k = 1 } } do -- the first is worth $345: 140% would be $483, and the next price that looks like one is already too much
			fresh(1)
			local item = give({ id = o.id }, 1, { wear = { kind = "dirty", k = o.k, seed = 1 } })
			for _, q in { { "less", 0 }, { "more", 1e12 } } do
				Net.call("price", me, { uid = item.uid, price = q[2] })
				local limit = item.price
				Net.call("price", me, { uid = item.uid, price = Rules.worth(item) })
				local p = open("Item", { uid = item.uid })
				quiet()
				for _ = 1, 100 do press(p[q[1]]) end
				t.ok(reads("Item", Rules.money(limit)), q[1])
				t.equal(#asked, 0, "the server hears only the last one")
				Screens.close()
				t.equal({ item.price, #asked }, { limit, 1 }, item.id .. " " .. q[1])
			end
		end
	end)
	t.test("item: precious things do not promise a fast sale in a bigger shop", function()
		for _, q in { { "boltbot", "FAIR PRICE" }, { "grimjaw", "RICH BUYERS ONLY" } } do
			fresh(2)
			local item = give({ id = q[1] }, 1)
			Net.call("price", me, { uid = item.uid, price = Rules.worth(item) })
			open("Item", { uid = item.uid }); t.ok(reads("Item", q[2]), q[1])
		end
		fresh(1); open("Item", { uid = give({ id = "grimjaw" }, 1).uid }); t.no(reads("Item", "RICH BUYERS"), "in the small stall everything goes fast")
	end)
	t.test("item: a new price goes to the server when the finger rests", function()
		fresh(1)
		local item = give({}, 1)
		local p = open("Item", { uid = item.uid })
		press(p.more); press(p.more)
		t.equal({ item.price, #asked }, { 100, 0 })
		soon(function() return item.price == 110 end)
		press(p.more); press(p.back) -- taken back before the price was sent
		local other = give({}, 2)
		p = open("Item", { uid = other.uid })
		press(p.more)
		Stock.remove(me, other.uid) -- sold before the price was sent
		t.equal({ item.at, Screens.now }, { "back", nil })
		task.wait(0.55)
		t.equal({ #wishes("price"), #told }, { 1, 0 })
	end)
	t.test("item: one press, one wish, gray until the answer is there", function()
		fresh(1)
		local item = give()
		local p = open("Item", { uid = item.uid, back = "Stock" })
		d.slow = true
		press(p.normal)
		t.no(p.normal.on)
		press(p.normal); press(p.fast); press(p.send)
		t.equal(#asked, 1)
		d.slow = false
		soon(function() return item.at == 1 end)
		t.equal({ item.price, Screens.now }, { 100, "Stock" }, "done: back to the others")
	end)
	t.test("item: the second half of a double tap does not undo the first", function()
		fresh(2)
		local fake, trophy = give({ fake = true }, nil, PROVEN), give({ fake = true }, 101, TROPHY)
		local p = open("Item", { uid = fake.uid })
		press(p.send); t.equal(fake.at, "auction"); press(p.back); press(p.look); t.equal({ fake.at, Screens.now }, { "auction", "Item" }, "TAKE IT BACK lies where SEND was")
		task.wait(CALM); press(p.back); t.equal(fake.at, "back")
		p = open("Item", { uid = trophy.uid })
		press(p.back); t.equal(trophy.at, "back"); press(p.show); t.equal(trophy.at, "back"); task.wait(CALM); press(p.show); t.equal(trophy.at, 101)
	end)
	t.test("item: a window that is closing does not listen any more", function()
		fresh(1)
		local item, sold = give(), give({ id = "yeti350" }, 1)
		local p = open("Item", { uid = item.uid, back = "Stock" })
		quiet(); press(p.send); t.equal({ item.at, Screens.now }, { "auction", "Stock" })
		for _, name in { "send", "back", "real", "normal", "look" } do Show.press(p[name]) end
		p = open("Item", { uid = sold.uid }); Stock.remove(me, sold.uid)
		for _, name in { "more", "less", "back", "fake" } do Show.press(p[name]) end
		t.equal({ #asked, item.at }, { 1, "auction" }); t.ok(Screens.now ~= "Look")
	end)
	t.test("item: an answer that comes too late does not touch the next window", function()
		fresh(1)
		local a, b = give(), give({ id = "yeti350" })
		local p = open("Item", { uid = a.uid, back = "Stock" })
		d.slow = true
		press(p.normal)
		Screens.open("Item", { uid = b.uid })
		d.slow = false
		soon(function() return a.at == 1 end)
		t.equal({ b.at, Screens.now, p.normal.on }, { "back", "Item", true }); t.ok(reads("Item", string.upper(Catalog.items.yeti350.name)))
	end)
	t.test("item: sold while the window is open", function()
		fresh(1)
		local one, two = give({}, 1), give({}, 2)
		local p = open("Item", { uid = one.uid, back = "Stock" })
		press(p.trash)
		Stock.remove(me, one.uid)
		t.equal(Screens.now, "Stock")
		p = open("Item", { uid = two.uid })
		t.no(Ui.seen(p.away.gui), "the question belonged to the other one")
		Stock.remove(me, two.uid)
		t.equal(Screens.now, nil)
	end)
	t.test("item: what is not mine or not there cannot be opened", function()
		fresh(1)
		local bob = Fake.player("Bob")
		Profiles.enter(bob)
		local his = Stock.add(bob, Forge.make(dice, { id = "boltbot" }))
		for _, uid in { his.uid, "nothing", "" } do
			quiet()
			Screens.open("Item", { uid = uid })
			t.equal({ Screens.now, #told, #asked }, { nil, 1, 0 })
			Screens.open("Look", { uid = uid })
			t.equal(Screens.now, nil); t.equal(#wishes("look"), 0)
		end
		Screens.open("Item", { uid = "nothing", back = "Stock" })
		t.equal(Screens.now, "Stock")
	end)
	t.test("item: THROW AWAY asks once and says what it brings", function()
		fresh(1)
		local item = give({ id = "yeti350" })
		local p = open("Item", { uid = item.uid })
		press(p.trash)
		t.ok(reads("Item", "You get $20."))
		press(p.keep)
		t.no(Ui.seen(p.away.gui)); t.ok(Stock.get(me, item.uid)); t.equal(#asked, 0)
		press(p.trash); press(p.away)
		t.equal({ Stock.get(me, item.uid), Stock.all(me), Screens.now, d.sound }, { nil, 320, nil, "bin" })
	end)
	t.test("item: my own sticker goes on and off", function()
		fresh(1)
		local item = give()
		local p = open("Item", { uid = item.uid })
		press(p.real); t.equal(item.sticker, "REAL")
		press(p.fake); t.equal(item.sticker, "FAKE")
		press(p.fake); t.equal(item.sticker, nil)
	end)
	t.test("item: during the auction nothing is sent in and nothing is taken back", function()
		fresh(1)
		local item, waits = give(), give({}, "auction")
		day("Auction")
		for _, q in { { item, "send" }, { waits, "back" } } do
			local p = open("Item", { uid = q[1].uid })
			quiet()
			press(p[q[2]])
			t.equal({ p[q[2]].on, #asked, #told }, { false, 0, 1 }, q[2])
		end
		day("Shop")
		t.ok(Screens.get("Item").parts.back.on, "a new day")
	end)

	---------------------------------------------------------------- looking closely
	local function look(item, args)
		Screens.close()
		Screens.open("Look", args or { uid = item.uid })
		local screen = Screens.get("Look")
		soon(function() return screen.bench.look ~= nil end, "the thing lies there")
		return screen.parts
	end
	t.test("look: there and back, and the thing is always put back", function()
		fresh(1)
		local item = give()
		local p = open("Item", { uid = item.uid, back = "Stock" })
		press(p.look)
		t.equal({ Screens.now, #drawer:GetChildren() }, { "Look", 1 })
		p = Screens.get("Look").parts
		press(p.real); t.equal(item.sticker, "REAL")
		press(p.back)
		t.equal({ Screens.now, #drawer:GetChildren(), #wishes("lookDone") }, { "Item", 0, 1 })
		press(buttons[Ui.home.ItemScreen.Root.Panel.Head.Close])
		t.equal(Screens.now, "Stock", "the way back is the way there")
		-- a message brings me straight there
		Screens.open("Item", { uid = item.uid, look = true })
		t.equal(Screens.now, "Look")
		-- closed before the answer is there
		Screens.close()
		d.slow = true
		task.spawn(Screens.open, "Look", { uid = item.uid })
		Screens.close()
		d.slow = false
		task.wait(0.2)
		t.equal({ Screens.now, Screens.get("Look").bench.look, #drawer:GetChildren() }, { nil, nil, 0 })
		-- the server says no
		noTime = true
		Screens.open("Look", { uid = item.uid, back = "Stock" })
		noTime = false
		t.equal({ Screens.now, #told, #drawer:GetChildren() }, { "Item", 1, 0 })
		quiet()
		-- sold while I look
		look(item)
		Stock.remove(me, item.uid)
		t.equal({ Screens.now, #drawer:GetChildren(), #told }, { nil, 0, 0 })
	end)
	t.test("look: he sees that his thing is dirty or scratched", function()
		fresh(2)
		look(give({ wear = "dirty" })); t.ok(reads("Look", "It is dirty"))
		look(give({ wear = "scratched" })); t.ok(reads("Look", "It has scratches")); t.no(reads("Look", "Like new"))
		look(give()); t.ok(reads("Look", "Like new"))
	end)
	t.test("look: only my own tools work", function()
		fresh(1, 300, { scale = true })
		local item = give({ fake = true, tier = "Lazy" })
		local p = look(item)
		quiet()
		press(p.tools.lamp)
		t.equal({ #asked, #told }, { 0, 1 })
		d.slow = true
		press(p.tools.scale); press(p.tools.scale)
		t.no(p.tools.scale.on, "gray until the answer is there")
		d.slow = false
		soon(function() return p.tools.scale.on end)
		t.equal(wishes("lookTest"), { { uid = item.uid, tool = "scale" } })
		t.equal(State.items[item.uid].tests, { weight = (Forge.read(item, "weight")) })
		t.ok(reads("Look", "WEIGHT"))
	end)
	t.test("look: FACTORY ERROR? is only there when it can be one", function()
		fresh(2, 300, { lamp = true })
		for i, q in {
			{ {}, nil, nil, true }, { { id = "yeti350", fake = true }, 1, nil, true }, { { id = "grimjaw" }, nil, nil, false }, { { id = "henryslostcrown" }, nil, nil, false },
			{ {}, nil, { state = "real" }, false }, { { fake = true }, nil, PROVEN, false }, { { odd = "count" }, nil, { state = "odd" }, false }, { {}, nil, { claimed = true }, false }, { {}, "auction", nil, false },
		} do
			local p = look(give(q[1], q[2], q[3]))
			t.equal(Ui.seen(p.claim.gui), q[4], "thing " .. i); t.no(Ui.seen(p.stop.gui))
		end
		fresh(1, 300)
		local p = look(give())
		quiet()
		press(p.claim)
		t.equal({ p.claim.on, #asked, #told }, { false, 0, 1 }, "without the lamp nobody owns one")
		t.no(Ui.seen(p.stop.gui))
	end)
	t.test("look: a real Factory Error is the biggest moment", function()
		fresh(1, 300, { lamp = true })
		local item = give({ odd = "color" }, 1)
		local p = look(item)
		local rows = p.guide.rows
		t.no(Ui.seen(rows.color.button.gui), "first the question")
		press(p.claim)
		for _, what in Config.SEEN do t.ok(Ui.seen(rows[what].button.gui), what) end
		t.no(Ui.seen(rows.worn.button.gui), "scratches are no Factory Error")
		press(p.stop); t.no(Ui.seen(rows.color.button.gui))
		press(p.claim)
		quiet()
		d.slow = true
		press(rows.color.button)
		t.no(Ui.seen(rows.count.button.gui), "one try")
		d.slow = false
		soon(function() return item.state == "odd" end)
		t.equal({ item.price, Stock.all(me), #big, #told, #wishes("claim") }, { 2000, 300, 1, 0, 1 })
		t.ok(string.find(big[1].text, "$2,000", 1, true)); t.no(Ui.seen(p.claim.gui))
	end)
	t.test("look: a wrong claim costs what the button said, and never more than there is", function()
		for _, q in { { 300, {}, "color", "You pay $10." }, { 4, {}, "color", "You pay $4." }, { 0, {}, "color", "wrong there." }, { 300, { id = "yeti350", fake = true, seen = { "count" } }, "count", "You pay $40." }, { 300, { id = "yeti350", fake = true, seen = { "count" } }, "seams", "You pay $40." } } do
			fresh(1, q[1], { lamp = true })
			local item = give(q[2], 1)
			local p = look(item)
			t.ok(reads("Look", "Pay " .. Rules.money(Rules.price(item.id) * Config.ODD.fee)))
			press(p.claim)
			press(p.guide.rows[q[3]].button)
			local paid = q[1] - Stock.all(me)
			t.equal({ #told, #big }, { 1, 0 }); t.ok(said(q[4]), told[1].text)
			t.equal(said("pay"), paid > 0); t.ok(paid == 0 or said(Rules.money(paid)))
			t.equal(item.state, item.fake and item.fake[q[3]] and "fake" or nil)
			t.equal(item.at, item.state == "fake" and "back" or 1)
			t.no(Ui.seen(p.claim.gui), "only once")
		end
	end)

	---------------------------------------------------------------- TONIGHT'S AUCTION
	t.test("tonight: one tap sends it, another one takes its place, a tap on it takes it back", function()
		fresh(2)
		local a, b, fake = give(), give({ id = "yeti350" }, 1), give({ fake = true }, nil, PROVEN)
		local trophy, odd, shown = give({ fake = true }, nil, TROPHY), give({ odd = "count" }, nil, { state = "odd" }), give({}, 101)
		open("Tonight")
		local cards = Screens.get("Tonight").pile.cards
		t.ok(reads("Tonight", "SEND one item. Everybody bids on it!"))
		t.no(cards[trophy.uid]); t.no(cards[odd.uid]); t.no(cards[shown.uid], "he wants to show it")
		t.equal(cards[fake.uid].gui.LayoutOrder, 1, "fakes first: nobody buys them anywhere else")
		press(card("Tonight", a)); t.equal(a.at, "auction"); t.ok(reads("Tonight", "TAKE BACK"))
		press(card("Tonight", b)); t.equal({ a.at, b.at }, { "auction", 1 }, "the second half of a double tap")
		task.wait(CALM); press(card("Tonight", b)); t.equal({ a.at, b.at }, { "back", "auction" })
		task.wait(CALM); press(card("Tonight", b)); t.equal({ b.at, waiting() }, { "back", nil })
		quiet(); task.wait(CALM)
		d.slow = true
		press(card("Tonight", a)); press(card("Tonight", a)); press(card("Tonight", b))
		t.equal(#asked, 1)
		d.slow = false
		soon(function() return a.at == "auction" end)
		day("Results")
		quiet()
		press(card("Tonight", b)); press(card("Tonight", a))
		t.equal({ #asked, b.at, a.at, #told }, { 0, "back", "auction", 2 })
	end)
	t.test("tonight: what everybody here has seen is dark, stands at the end, and a tap says why", function()
		fresh(2)
		local dear, fake = give({ id = "yeti350" }, nil, { ran = game.JobId }), give({ fake = true }, nil, { state = "fake", ran = game.JobId })
		open("Tonight")
		t.no(reads("Tonight", "Tap an item"), "there is none that can go")
		local good = give()
		local cards = Screens.get("Tonight").pile.cards
		t.equal({ cards[good.uid].gui.LayoutOrder, cards[fake.uid].gui.LayoutOrder, cards[dear.uid].gui.LayoutOrder }, { 1, 2, 3 }); t.ok(reads("Tonight", "Tap an item\nto SEND it!"))
		for _, item in { dear, fake } do
			quiet(); press(card("Tonight", item))
			t.equal({ cards[item.uid].gui.Dark.Visible, #asked, #told, told[1] and told[1].text, item.at }, { true, 0, 1, Lines.seen, "back" })
		end
		t.no(cards[good.uid].gui.Dark.Visible); press(card("Tonight", good)); t.equal(good.at, "auction")
	end)
	t.test("tonight: a hint that is true", function()
		fresh(1)
		for i, q in {
			{ {}, { from = "customer", state = "real" }, "The market pays extra for it!" }, { {}, { from = "auction", state = "real" }, "It is real." }, { { fake = true }, { from = "customer", state = "fake" }, "Will they believe it?" },
			{ {}, { from = "stall" }, "Real? You get extra. Fake? Fool them!" }, { { fake = true }, { from = "stall" }, "Real? You get extra. Fake? Fool them!" }, { {}, { from = "gift" }, "Real or fake?" },
		} do
			local item = give(q[1], "auction", q[2])
			Screens.open("Tonight")
			t.ok(reads("Tonight", q[3]), "thing " .. i)
			Stock.remove(me, item.uid)
			t.ok(reads("Tonight", "You have nothing to SEND yet."))
		end
	end)
	t.test("tonight: a controller always starts somewhere", function()
		local choose, chosen = Ui.choose, nil
		function Ui.choose(x) chosen = x and (x.gui or x) end
		fresh(1); open("Tonight"); t.equal(chosen, Screens.cross(), "there is nothing to SEND"); t.ok(chosen); Screens.close(); t.equal(chosen, nil)
		local a = give(); open("Tonight"); t.equal(chosen, Screens.get("Tonight").pile.cards[a.uid].gui)
		Screens.close(); day("Bell"); local p = open("Tonight"); t.equal(chosen, p.stage.gui); day("Shop")
		Ui.choose = choose
	end)
	t.test("tonight: whom Roblox does not let trade sees no items. His calls count, and he finds the stage", function()
		fresh(2)
		local a = give()
		give({ fake = true }, nil, PROVEN)
		local p, cards = open("Tonight"), Screens.get("Tonight").pile.cards
		soon(function() return cards[a.uid] ~= nil end)
		Profiles.tell(me, { extra = { trades = false } })
		t.equal(next(cards), nil); t.no(reads("Tonight", "SEND")); t.no(reads("Tonight", "customers"))
		t.ok(reads("Tonight", "Your calls count!")); t.ok(reads("Tonight", "Roblox does not let you trade here."))
		day("Bell"); t.ok(reads("Tonight", "Your calls count!")); t.ok(Ui.seen(p.stage.gui)); day("Shop")
		Profiles.tell(me, { extra = {} }); t.ok(cards[a.uid], "Roblox has changed its mind"); t.no(reads("Tonight", "Your calls count!"))
		press(card("Tonight", a)); t.equal(a.at, "auction")
		Profiles.tell(me, { extra = { trades = false } }); task.wait(CALM)
		press(card("Tonight", a)); t.equal(a.at, "back", "what waits there already he can take back")
	end)
	t.test("tonight: GO TO THE STAGE from the bell until the last thing comes", function()
		fresh(1)
		give()
		local p = open("Tonight")
		local function there() return Ui.seen(p.stage.gui) end
		t.ok(reads("Tonight", "THE BELL RINGS IN"))
		workspace:SetAttribute("Waits", true); soon(function() return reads("Tonight", "SOON!") end, "only beginners are here"); t.no(reads("Tonight", "RINGS IN"))
		workspace:SetAttribute("Waits", nil); soon(function() return reads("Tonight", "THE BELL RINGS IN") end, "it goes on")
		t.no(there()); day("Bell"); t.ok(there())
		day("Auction"); t.no(there(), "nobody knows yet how far they are")
		for _, q in { { "wait", nil, true }, { "wait", 0, true }, { "inspect", 1, true }, { "reveal", 4, true }, { "inspect", 5, false }, { "over", 5, false } } do
			State.set("lot", { run = "big", stage = q[1], n = q[2], of = 5 })
			t.equal(there(), q[3], q[1] .. " " .. tostring(q[2]))
		end
		day("Results"); t.no(there())
		day("Bell")
		quiet()
		d.slow = true
		press(p.stage); press(p.stage)
		t.equal({ #asked, p.stage.on, Screens.now }, { 1, false, "Tonight" })
		d.slow = false
		soon(function() return Screens.now == nil end)
	end)

	---------------------------------------------------------------- BIGGER SHOP
	t.test("upgrade: too few coins, enough coins, and nothing bigger", function()
		fresh(1, 0)
		local p = open("Upgrade")
		t.ok(reads("Upgrade", "$0 of $3,500"))
		Stock.earn(me, 3499, "test")
		press(p.build)
		t.equal({ p.build.on, #asked, #told }, { false, 0, 1 }); t.ok(said("Not enough coins!"))
		Stock.earn(me, 1, "test")
		quiet()
		d.slow = true
		press(p.build)
		t.no(p.build.on); press(p.build)
		Screens.close()
		p = open("Upgrade")
		t.no(p.build.on, "the wish is still on its way"); press(p.build)
		t.equal({ #asked, #told }, { 1, 0 })
		d.slow = false
		soon(function() return #big == 1 end)
		t.equal({ Profiles.get(me).shop, Stock.all(me), Screens.now, #asked }, { 2, 0, nil, 1 })
		for level = 2, #Config.SHOP - 1 do -- on and on
			local now, new = Config.SHOP[level], Config.SHOP[level + 1]
			p = open("Upgrade")
			t.ok(reads("Upgrade", "$0 of " .. Rules.money(new.price)))
			for _, n in { now.slots, now.stands, now.back, new.slots, new.stands, new.back } do t.ok(reads("Upgrade", tostring(n)), n) end
			Stock.earn(me, new.price, "test"); quiet(); press(p.build)
			soon(function() return #big == 1 end); t.equal({ Profiles.get(me).shop, Stock.all(me), Screens.now }, { level + 1, 0, nil }); quiet()
		end
		p = open("Upgrade")
		t.ok(reads("Upgrade", "You have the biggest shop!")); t.no(Ui.seen(p.build.gui))
		fresh(1, 1e12)
		open("Upgrade")
		t.ok(reads("Upgrade", "You have enough coins!"))
	end)

	---------------------------------------------------------------- all of them
	t.test("the press that opens a window presses nothing in it", function()
		fresh(1, 5000)
		local item = give()
		day("Bell")
		for _, q in { { "Stock", "fill" }, { "Item", "normal" }, { "Tonight", "stage" }, { "Upgrade", "build" } } do
			Screens.open(q[1], { uid = item.uid })
			press(Screens.get(q[1]).parts[q[2]])
			t.equal(#asked, 0, q[1])
		end
	end)
	t.test("an unknown fake looks exactly like a real one", function()
		fresh(1, 300, { lamp = true })
		local real, fake = give({ id = "yeti350" }), give({ id = "yeti350", fake = true, tier = "Lazy" })
		local seen = {}
		for i, item in { real, fake } do
			Screens.open("Item", { uid = item.uid })
			seen[i] = words("Item")
			look(item)
			seen[i] ..= words("Look")
		end
		t.equal(seen[1], seen[2])
		t.equal(d.secret, nil, "no message says more than the player knows")
	end)
	fresh()
end
