-- The window of a talk on the device: nobody buys what he has not seen, an impatient second tap does nothing, coins that change while he talks, what is not there or comes later (the lesson and the two arranged guests),
-- the fake that he has kept goes to the auction from its receipt, and how every page looks
-- Stand-ins: Models,Shops
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device, Walls = require(script.Parent.Device), require(script.Parent.Walls)

return function(t)
	local Config, Lines, Net, Rules, Profiles = require(Game.Config), require(Game.Lines), require(Game.Net), require(Game.Rules), require(Server.Profiles)
	local Desk, Deal, Forge, Stock, Shops = require(Server.Desk), require(Server.Deal), require(Server.Forge), require(Server.Stock), require(Server.Shops)
	local CALM = 0.7 -- seconds: after this a new page listens
	local rng, coming = Random.new(3), nil -- coming = the next customer
	Net.handle("serve", {}, function(p) if not coming then return false, "nobody" end; local q = coming; coming = nil; return Desk.open(p, q) end)
	Net.handle("stand", {}, function(p) Desk.close(p); return true end)
	local no -- what the server says when he sends something to the auction: nil = yes
	Net.handle("send", { uid = "word?" }, function(p, data) -- like Server/Auction
		if no then return false, no end
		Stock.move(p, data.uid, "auction"); Profiles.tell(p, { send = data.uid })
		return true
	end)
	local d = Device.new(t, { screens = { "Counter" }, start = { Stock, Shops, Desk } })
	local me, Ui, State, Screens = d.me, d.Ui, d.State, d.Screens
	local press, soon, said, quiet = d.press, d.soon, d.said, d.quiet
	local walls = Walls.new(d)
	require(Client.Inspector).ready = function() return true end
	function Ui.show(x, is) x.Visible = is end
	local chosen -- where a controller stands
	function Ui.choose(b) chosen = b end
	local jumped, pop = {}, Ui.pop -- what has jumped in
	function Ui.pop(x, from) if from == 0.6 then table.insert(jumped, x) end return pop(x, from) end
	local Counter = Screens.get("Counter")
	local parts = Counter.parts
	Counter.drawer = d.drawer
	Counter.start()
	State.set("phase", "Shop")

	local REAL, FAKE = { id = "boltbot", fake = false, wear = false }, { id = "boltbot", fake = true, tier = "Lazy", seen = { "count" }, wear = false }
	local OLD = { id = "skyhoopster1", fake = false, wear = "scratched" }
	local WORN = { ask = 80, low = 60, patient = true, soft = true, hide = { "offer", "tools", "fake", "hearts" }, tip = "worn" } -- the two arranged guests, as Server/Tutorial brings them
	local GOOD = { ask = 80, low = 60, patient = true, soft = true, hide = { "offer", "tools", "hearts", "buy", "no", "send" }, tip = "fake" }
	local function customer(what, more) -- somebody who wants $100 for this
		local o = { kind = "counter", item = Forge.make(rng, what), tools = {}, now = State.now(), rng = rng, ask = 100, low = 60 }
		for k, v in more or {} do o[k] = v end
		return Deal.new(o)
	end
	local function here() local m = Instance.new("Model"); m.Name = State.deal.key; m.Parent = d.drawer end -- the thing lies on the mat
	local function lies(...) -- a customer whose thing can be seen
		Desk.close(me); if Screens.now then Screens.close() end
		Desk.step(State.now()); assert(Desk.open(me, customer(...)))
		soon(function() return Screens.now == "Counter" end); here(); soon(function() return parts.offer.on end)
	end
	local function comes(...) lies(...); task.wait(CALM); quiet() end -- and the page listens
	local function does(act, what) assert(Net.call("deal", me, { act = act, what = what })) end -- he has done this already
	local function caught(...) lies(...); does("wrong", "count"); does("stamp"); soon(function() return Ui.seen(parts.send.gui) or Ui.seen(parts.cheap.gui) end) end -- a fake that has its stamp
	local function keeps() caught(FAKE); does("cheap"); soon(function() return Ui.seen(parts.next.gui) end); return State.deal.over.uid end -- and he keeps it
	local function acts() local out = {}; for _, q in d.wishes("deal") do table.insert(out, q.act) end return out end
	local function on() return Ui.seen(parts.next.gui) end -- the last page
	local function rows() return parts.guide.rows end
	local function has(...) local out = {}; for _, name in { ... } do if Ui.seen(parts[name].gui) then table.insert(out, name) end end return table.concat(out, " ") end -- which of these are on the screen?
	local function sees() -- all that is there while he talks
		local out = has("fake", "no", "offers", "buy") .. (Ui.seen(parts.tools.scale.gui) and " tools" or "")
		for _, x in Ui.home.CounterScreen.Root.Middle.Low:GetDescendants() do if x.Name == "Icon" and Ui.seen(x) then return out .. " hearts" end end
		return out
	end
	local function trades(yes) Profiles.tell(me, { extra = { trades = if yes then nil else false } }) end

	t.test("nobody can buy what he does not see yet", function()
		Desk.step(State.now()); assert(Desk.open(me, customer(REAL)))
		soon(function() return Screens.now == "Counter" end)
		t.no(parts.buy.on); t.no(parts.offer.on); task.wait(CALM)
		quiet(); press(parts.buy); press(parts.offer); t.equal(acts(), {}); t.ok(said("Here it comes")); t.no(said("Not enough coins"))
		here(); soon(function() return parts.buy.on and parts.offer.on end)
		press(parts.buy); soon(on); t.equal(acts(), { "buy" }); t.ok(d.reads("Counter", "IT IS YOURS!")); t.ok(d.reads("Counter", "Time will tell!"))
	end)
	t.test("an impatient second tap does nothing: BUY, NEXT, BUY lie in the same place", function()
		comes(REAL); coming = customer(REAL)
		press(parts.buy); soon(on); quiet()
		press(parts.next); press(parts.fast); press(parts.exit); task.wait(0.1); t.equal(#d.asked, 0); t.ok(on(), "the page is still there")
		parts.next.at = os.clock(); task.wait(CALM); press(parts.next); t.equal(#d.wishes("serve"), 0, "his finger came down too early, he only lifts it later"); parts.next.at = nil
		press(parts.next); soon(function() return State.deal.over == nil end); t.equal(#d.wishes("serve"), 1)
		here(); soon(function() return parts.buy.on end); quiet()
		press(parts.buy); press(parts.offer); press(parts.no); press(parts.exit); task.wait(0.1); t.equal(#d.asked, 0)
		task.wait(CALM); press(parts.no); soon(on); t.equal(acts(), { "refuse" }); t.ok(d.reads("Counter", "IT WAS REAL"))
	end)
	t.test("coins that come while he talks", function()
		comes(REAL); Stock.pay(me, Stock.all(me) - 40, "test")
		soon(function() return not parts.buy.on end); press(parts.buy); t.ok(said("Not enough coins!")); t.equal(acts(), {})
		Stock.earn(me, 200, "shopper"); soon(function() return parts.buy.on end); Stock.earn(me, 2000, "test")
	end)
	t.test("the thing never comes: after a while he may buy, whatever it is", function()
		Desk.close(me); if Screens.now then Screens.close() end; Desk.step(State.now()); assert(Desk.open(me, customer(REAL)))
		soon(function() return Screens.now == "Counter" end); t.no(parts.buy.on); soon(function() return parts.offer.on end, "still gray", 9)
	end)
	t.test("caught, and the way to the auction", function()
		State.set("phase", "Bell")
		comes(FAKE); press(parts.fake); t.ok(said("Find a mistake first!"));
		does("wrong", "count"); soon(function() return parts.fake.label.Text == "STAMP IT!" end)
		quiet(); press(parts.fake); soon(function() return Ui.seen(parts.send.gui) end); press(parts.send); press(parts.cheap); task.wait(0.1); t.equal(acts(), { "stamp" })
		task.wait(CALM); press(parts.send); soon(on); t.ok(d.reads("Counter", "FAKE CAUGHT!"))
		soon(function() return Ui.seen(parts.auction.gui) end); task.wait(CALM); quiet()
		press(parts.auction); soon(function() return Screens.now == nil end); t.equal(#d.wishes("stand"), 1, "the last page does not stay in front of the auction")
		comes(REAL); soon(function() return Ui.seen(parts.auction.gui) end); press(parts.auction); soon(function() return Screens.now == nil end)
		State.set("phase", "Shop")
	end)
	t.test("a double tap on OFFER is one offer", function()
		comes(REAL); local hearts = State.deal.hearts
		for _ = 1, 10 do Counter.step(-1) end -- far less than he wants
		press(parts.offer); soon(function() return State.deal.hearts == hearts - 1 end)
		press(parts.offer); press(parts.offer); task.wait(0.2); t.equal({ State.deal.hearts, acts() }, { hearts - 1, { "offer" } })
		press(parts.more); press(parts.offer); soon(function() return #acts() == 2 end, "another price goes out at once")
		task.wait(0.9); quiet(); press(parts.offer); t.equal(acts(), { "offer" }, "he really means it")
	end)
	t.test("the bell rings: at the counter somebody waits, on a stall everybody can buy it", function()
		State.set("phase", "Bell")
		lies(REAL); soon(function() return Ui.seen(parts.auction.gui) end); t.ok(d.reads("Counter", "he will wait for you"))
		lies(REAL, { fixed = true, kind = "stall", who = "Rusty" }); soon(function() return Ui.seen(parts.auction.gui) end); t.ok(d.reads("Counter", "it may be gone then")); t.no(d.reads("Counter", "he will wait"))
		lies(REAL, { only = { "buy" } }); task.wait(0.4); t.no(Ui.seen(parts.auction.gui), "the lesson goes on, whatever the others do")
		State.set("phase", "Shop")
	end)

	---------------------------------------------------------------- what is not there, and what comes later
	t.test("what a talk hides is not there, and it leaves no hole", function()
		local ALL = { "fake", "no", "offers", "buy", "tools", "hearts" }
		lies(REAL, { fixed = true }); local low = { parts.no.gui.Position, parts.fake.gui.Position }
		lies(REAL); t.equal(sees(), table.concat(ALL, " ")); local high = { parts.no.gui.Position, parts.fake.gui.Position }; t.no(low[1] == high[1])
		for i, name in ALL do
			lies(REAL, { hide = { name == "offers" and "offer" or name } })
			local rest = table.clone(ALL); table.remove(rest, i)
			t.equal(sees(), table.concat(rest, " ")); t.equal({ parts.no.gui.Position, parts.fake.gui.Position }, name == "offers" and low or high, name)
		end
		caught(FAKE, { hide = { "cheap" } }); t.equal(has("send", "cheap"), "send")
		caught(FAKE); t.equal(has("send", "cheap"), "send cheap"); lies(REAL); t.equal(sees(), table.concat(ALL, " "), "the next one has everything again")
	end)
	t.test("a wrong tap costs a heart, and the two arranged guests take it easy", function()
		comes(REAL); press(rows().color.button); t.equal({ State.deal.hearts, d.sound, rows().color.title.Text }, { 2, "heart", "COLOR IS RIGHT" })
		press(rows().worn.button); t.equal(rows().worn.title.Text, "IT IS LIKE NEW")
		comes(OLD, WORN); t.equal(sees(), "no buy"); t.equal(rows().worn.title.Text, "LIKE NEW?"); t.ok(d.reads("Counter", "Like new")); t.equal(chosen, parts.buy)
		press(rows().color.button); t.equal({ d.sound, rows().color.title.Text }, { "no", "COLOR IS RIGHT" }, "nothing to be happy about"); t.equal(#d.told, 0)
		press(rows().worn.button); t.equal({ d.sound, rows().worn.title.Text, rows().worn.text.Text }, { "find", "WRONG!", "It has scratches" })
	end)
	t.test("the second arranged guest: only FAKE!, and then KEEP", function()
		comes(FAKE, GOOD); t.equal(sees(), "fake"); t.equal(chosen, rows().count.button, "a controller starts where he has to look")
		press(parts.fake); t.ok(said("Find a mistake first!")); press(rows().count.button); t.equal(d.sound, "find"); t.equal(parts.fake.label.Text, "STAMP IT!")
		press(parts.fake); t.equal(has("send", "cheap"), "cheap"); t.ok(parts.cheap.on); t.equal(chosen, parts.cheap); task.wait(CALM)
		press(parts.cheap); t.equal(acts(), { "stamp", "wrong", "stamp", "cheap" }); t.ok(d.reads("Counter", "A FAKE FOR"))
	end)
	t.test("who cannot keep the fake can always send it away", function()
		caught(FAKE, GOOD); t.equal(has("send", "cheap"), "cheap")
		local all = Stock.coins(me); Stock.pay(me, all, "test"); t.equal(has("send", "cheap"), "send cheap", "no coins"); t.no(parts.cheap.on); Stock.earn(me, all, "test"); t.equal(has("send", "cheap"), "cheap")
		local last; while Stock.free(me) > 0 do last = Stock.add(me, Forge.make(rng, REAL)) end
		t.equal(has("send", "cheap"), "send cheap", "the back room is full"); t.no(parts.cheap.on); Stock.remove(me, last.uid); t.equal(has("send", "cheap"), "cheap")
		trades(false); t.equal(has("send", "cheap"), "send", "Roblox does not let him trade")
		caught(FAKE); t.equal(has("send", "cheap"), "send", "then nobody offers him a fake for the auction"); trades(true); t.equal(has("send", "cheap"), "send cheap")
		for uid in Stock.items(me) do Stock.remove(me, uid) end
	end)
	t.test("what comes later jumps in, and nothing moves meanwhile", function()
		comes(REAL); local places = { parts.no.gui.Position, parts.fake.gui.Position }
		Counter.wait({ "buy", "offer", "tools" }); t.equal(sees(), "fake no hearts"); t.equal({ parts.no.gui.Position, parts.fake.gui.Position }, places); t.equal(chosen, rows().count.button)
		table.clear(jumped); Counter.wait({ "offer" }); t.equal(sees(), "fake no buy tools hearts"); t.equal(jumped, { parts.buy.gui }); t.equal(chosen, parts.buy)
		Counter.wait({ "offer" }); t.equal(#jumped, 1, "nothing new"); Counter.wait(nil); t.equal(sees(), "fake no offers buy tools hearts"); t.equal(jumped, { parts.buy.gui, parts.offers.gui })
		-- the robot of the lesson: FAKE! comes when he has found the third eye
		Counter.wait({ "fake" }); lies(FAKE, { only = { "count", "fake", "send" } }); t.equal(sees(), " hearts", "he said it before the customer was there"); t.equal(chosen, rows().count.button)
		does("wrong", "count"); table.clear(jumped); Counter.wait(nil); t.equal(sees(), "fake hearts"); t.equal(jumped, { parts.fake.gui }); t.equal(chosen, parts.fake)
		does("stamp"); t.equal(has("send", "cheap"), "send"); t.equal(chosen, parts.send)
	end)
	t.test("a controller starts on a button that is there", function()
		lies(REAL, { only = { "worn", "buy" } }); t.equal(chosen, parts.buy)
		Counter.wait({ "buy" }); t.no(Ui.seen(parts.buy.gui)); t.equal(chosen, rows().worn.button, "first the scratches"); Counter.wait(nil); t.equal(chosen, parts.buy)
		lies(OLD, WORN); Counter.wait({ "buy" }); t.equal(chosen, rows().worn.button); Counter.wait(nil)
		comes(REAL); t.equal(chosen, parts.buy); press(parts.buy); soon(on); t.equal(chosen, parts.next)
	end)

	---------------------------------------------------------------- the receipts
	t.test("the first thing he buys in the lesson: he has to choose a price", function()
		comes(REAL, { only = { "buy" }, ask = 70, low = 70 }); press(parts.buy); soon(function() return Ui.seen(parts.normal.gui) end)
		t.ok(d.reads("Counter", "You paid $70.")); t.no(d.reads("Counter", "Time will tell")); t.equal(has("fast", "normal", "slow", "next"), "fast normal slow"); t.equal(chosen, parts.normal)
		local uid = State.deal.over.uid
		task.wait(CALM); press(parts.normal); soon(function() return Screens.now == nil end, "nobody else is there, so the window closes"); t.equal(#d.wishes("shelve"), 1); t.equal(Stock.get(me, uid).at, 1)
		while Stock.slot(me) do Stock.move(me, Stock.add(me, Forge.make(rng, REAL)).uid, Stock.slot(me)) end
		comes(REAL, { only = { "buy" }, ask = 70, low = 70 }); press(parts.buy); soon(on, "no free place on the shelf: he can still go on"); t.equal(has("fast", "normal", "slow", "next"), "next")
		for id in Stock.items(me) do Stock.remove(me, id) end
	end)
	t.test("the guest with the old shoe: the receipt does not ask what the help has just told him", function()
		comes(OLD, WORN); press(parts.buy); soon(on); t.ok(d.reads("Counter", "You paid $80. Real, but old!")); t.no(d.reads("Counter", "Time will tell"))
		comes(OLD); press(parts.buy); soon(on); t.ok(d.reads("Counter", "Time will tell"), "from anybody else it stays a secret"); t.no(d.reads("Counter", "Real, but old"))
		for id in Stock.items(me) do Stock.remove(me, id) end
	end)
	t.test("SEND TO AUCTION! on the receipt of a fake that he has kept", function()
		local uid = keeps(); t.equal(has("tonight", "next"), "tonight next"); t.equal(chosen, parts.tonight); t.equal(parts.tonight.label.Text, "SEND TO AUCTION!")
		quiet(); press(parts.tonight); t.equal(#d.asked, 0, "KEEP lay near by"); task.wait(CALM)
		d.slow = true; press(parts.tonight); press(parts.tonight); task.wait(0.4); t.no(parts.tonight.on); t.ok(Ui.seen(parts.tonight.gui)); t.no(d.reads("Counter", "Sent!")); d.slow = false
		soon(function() return d.reads("Counter", "Sent!") end); t.equal(d.wishes("send"), { { uid = uid } }); t.equal(has("tonight", "next"), "next"); t.ok(said(Lines.hints.sent)); t.equal({ d.sound, chosen }, { "send", parts.next })
		task.wait(0.4); t.ok(d.reads("Counter", "Sent!"), "it stays")
		local other = keeps(); t.equal(has("tonight"), "", "one a day"); t.no(d.reads("Counter", "Sent!"), "that was another one")
		Stock.move(me, uid, "back"); Profiles.tell(me, { send = false }); t.equal(has("tonight"), "tonight", "he has taken it back"); Profiles.tell(me, { send = other }); t.equal(has("tonight"), ""); t.ok(d.reads("Counter", "Sent!"), "sent from somewhere else")
		Profiles.tell(me, { send = false })
	end)
	t.test("SEND TO AUCTION! only when it is possible", function()
		local uid = keeps(); t.equal(has("tonight"), "tonight")
		State.set("phase", "Auction"); soon(function() return has("tonight") == "" end, "too late for today"); State.set("phase", "Bell"); soon(function() return has("tonight") == "tonight" end)
		trades(false); soon(function() return has("tonight") == "" end); trades(true); soon(function() return has("tonight") == "tonight" end)
		Stock.get(me, uid).ran = game.JobId; Stock.touch(me, Stock.get(me, uid)); soon(function() return has("tonight") == "" end, "it was on this stage already"); Stock.get(me, uid).ran = nil; Stock.touch(me, Stock.get(me, uid)); soon(function() return has("tonight") == "tonight" end)
		task.wait(CALM); quiet(); press(parts.tonight); t.ok(d.reads("Counter", "Sent!")); t.no(said(Lines.hints.sent), "the bell rings already"); State.set("phase", "Shop")
		Profiles.tell(me, { send = false })
		caught(FAKE); does("send"); soon(on); t.equal(has("tonight"), ""); lies(REAL); does("buy"); soon(on); t.equal(has("tonight"), "")
	end)
	t.test("the server says no: the button is there again", function()
		local uid = keeps(); task.wait(CALM); quiet()
		no = "One moment, please! Try again."; press(parts.tonight); t.ok(said("One moment, please!")); t.equal(has("tonight"), "tonight"); t.ok(parts.tonight.on); t.no(d.reads("Counter", "Sent!"))
		no = nil; press(parts.tonight); t.ok(d.reads("Counter", "Sent!")); t.equal(d.wishes("send"), { { uid = uid }, { uid = uid } }); Profiles.tell(me, { send = false })
		-- he goes on while the wish is on its way
		keeps(); task.wait(CALM); quiet(); coming = customer(REAL)
		d.slow = true; press(parts.tonight); press(parts.next); task.wait(0.1); d.slow = false
		soon(function() return State.deal ~= nil and State.deal.over == nil end); t.equal(sees(), "fake no offers buy tools hearts"); t.ok(said(Lines.hints.sent)); Profiles.tell(me, { send = false })
		keeps(); task.wait(CALM); quiet(); d.slow = true; press(parts.tonight); Screens.close("Counter"); d.slow = false; soon(function() return said(Lines.hints.sent) end); t.equal(Screens.now, nil)
		Profiles.tell(me, { send = false }); lies(REAL); t.equal(sees(), "fake no offers buy tools hearts")
		for id in Stock.items(me) do Stock.remove(me, id) end
	end)
	t.test("every page on every screen", function()
		local bad = {}
		for name, size in Walls.sizes do
			walls.screen(size)
			local function look(page) task.wait(); task.wait(); walls.tidy("Counter", name .. ", " .. page, bad, { letter = 16, finger = 42 }) end
			for id in Stock.items(me) do Stock.remove(me, id) end
			Stock.earn(me, 200, "test")
			lies(REAL); look("talk"); lies(REAL, { fixed = true, kind = "stall", who = "Rusty" }); look("stall")
			lies({ id = "empresseugenia", fake = false, wear = false }, { ask = 28500, low = 20000 }); look("dear")
			lies(OLD, WORN); look("old thing"); does("wrong", "worn"); task.wait(0.4); look("scratches found"); lies(FAKE, GOOD); look("good fake"); does("wrong", "count"); does("stamp"); task.wait(0.4); look("keep it")
			caught(FAKE); task.wait(0.4); look("caught") -- the red row has jumped up for a moment
			lies(REAL); does("buy"); soon(on); look("bought"); lies(REAL, { only = { "buy" } }); does("buy"); soon(function() return Ui.seen(parts.normal.gui) end); look("the lesson")
			lies(REAL); does("refuse"); soon(on); look("no")
			local uid = keeps(); task.wait(0.4); look("kept")
			if size == Walls.PHONE then
				local side, b = Ui.home.CounterScreen.Root.Side, parts.tonight.gui
				local at, big = (b.AbsolutePosition - side.AbsolutePosition) / Ui.scale, b.AbsoluteSize / Ui.scale
				t.equal({ math.round(at.X), math.round(at.Y), math.round(big.X), math.round(big.Y) }, { 0, 366, 218, 86 })
			end
			State.set("phase", "Bell"); soon(function() return Ui.seen(parts.auction.gui) end); Profiles.tell(me, { send = uid }); task.wait(0.4); look("sent, the bell rings"); State.set("phase", "Shop"); Profiles.tell(me, { send = false })
		end
		walls.screen(Walls.PHONE)
		t.equal(bad, {})
	end)
	t.equal(require(Server.Bus).errors, 0); t.equal(d.secret, nil)
end
