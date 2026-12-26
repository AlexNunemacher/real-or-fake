-- The window of a talk on the device: nobody buys what he has not seen, an impatient second tap does nothing, coins that change while he talks, and how every page looks
-- Stand-ins: Models,Shops
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device, Walls = require(script.Parent.Device), require(script.Parent.Walls)

return function(t)
	local Config, Net, Rules = require(Game.Config), require(Game.Net), require(Game.Rules)
	local Desk, Deal, Forge, Stock, Shops = require(Server.Desk), require(Server.Deal), require(Server.Forge), require(Server.Stock), require(Server.Shops)
	local CALM = 0.7 -- seconds: after this a new page listens
	local rng, coming = Random.new(3), nil -- coming = the next customer
	Net.handle("serve", {}, function(p) if not coming then return false, "nobody" end; local q = coming; coming = nil; return Desk.open(p, q) end)
	Net.handle("stand", {}, function(p) Desk.close(p); return true end)
	local d = Device.new(t, { screens = { "Counter" }, start = { Stock, Shops, Desk } })
	local me, Ui, State, Screens = d.me, d.Ui, d.State, d.Screens
	local press, soon, said, quiet = d.press, d.soon, d.said, d.quiet
	local walls = Walls.new(d)
	require(Client.Inspector).ready = function() return true end
	function Ui.show(x, is) x.Visible = is end
	local chosen -- where a controller stands
	function Ui.choose(b) chosen = b end
	local Counter = Screens.get("Counter")
	local parts = Counter.parts
	Counter.drawer = d.drawer
	Counter.start()

	local REAL, FAKE = { id = "boltbot", fake = false, wear = false }, { id = "boltbot", fake = true, tier = "Lazy", seen = { "count" }, wear = false }
	local function customer(what, more) -- somebody who wants $100 for this
		local o = { kind = "counter", item = Forge.make(rng, what), tools = {}, now = State.now(), rng = rng, ask = 100, low = 60 }
		for k, v in more or {} do o[k] = v end
		return Deal.new(o)
	end
	local function here() local m = Instance.new("Model"); m.Name = State.deal.key; m.Parent = d.drawer end -- the thing lies on the mat
	local function comes(...) -- a customer whose thing can be seen
		Desk.close(me); if Screens.now then Screens.close() end
		Desk.step(State.now()); assert(Desk.open(me, customer(...)))
		soon(function() return Screens.now == "Counter" end); here(); soon(function() return parts.offer.on end); task.wait(CALM); quiet()
	end
	local function acts() local out = {}; for _, q in d.wishes("deal") do table.insert(out, q.act) end return out end
	local function on() return Ui.seen(parts.next.gui) end -- the last page

	t.test("nobody can buy what he does not see yet", function()
		Desk.step(State.now()); assert(Desk.open(me, customer(REAL)))
		soon(function() return Screens.now == "Counter" end)
		t.no(parts.buy.on); t.no(parts.offer.on); task.wait(CALM)
		quiet(); press(parts.buy); press(parts.offer); t.equal(acts(), {}); t.ok(said("Here it comes")); t.no(said("Not enough coins"))
		here(); soon(function() return parts.buy.on and parts.offer.on end)
		press(parts.buy); soon(on); t.equal(acts(), { "buy" }); t.ok(d.reads("Counter", "IT IS YOURS!"))
	end)
	t.test("an impatient second tap does nothing: BUY, NEXT, BUY lie in the same place", function()
		comes(REAL); coming = customer(REAL)
		press(parts.buy); soon(on); quiet()
		press(parts.next); press(parts.fast); press(parts.exit); task.wait(0.1); t.equal(#d.asked, 0); t.ok(on(), "the page is still there")
		task.wait(CALM); press(parts.next); soon(function() return State.deal.over == nil end); t.equal(#d.wishes("serve"), 1)
		here(); soon(function() return parts.buy.on end); quiet()
		press(parts.buy); press(parts.offer); press(parts.no); press(parts.exit); task.wait(0.1); t.equal(#d.asked, 0)
		task.wait(CALM); press(parts.no); soon(on); t.equal(acts(), { "refuse" }); t.ok(d.reads("Counter", "IT WAS REAL"))
	end)
	t.test("coins that come while he talks", function()
		comes(REAL); Stock.pay(me, Stock.all(me) - 40, "test")
		soon(function() return not parts.buy.on end); press(parts.buy); t.ok(said("Not enough coins!")); t.equal(acts(), {})
		Stock.earn(me, 200, "shopper"); soon(function() return parts.buy.on end)
	end)
	t.test("the thing never comes: after a while he may buy, whatever it is", function()
		Desk.close(me); if Screens.now then Screens.close() end; Desk.step(State.now()); assert(Desk.open(me, customer(REAL)))
		soon(function() return Screens.now == "Counter" end); t.no(parts.buy.on); soon(function() return parts.offer.on end, "still gray", 9)

	end)
	t.test("caught, and the way to the auction", function()
		State.set("phase", "Bell")
		comes(FAKE); press(parts.fake); t.ok(said("Find a mistake first!"));
		assert(Net.call("deal", me, { act = "wrong", what = "count" })); soon(function() return parts.fake.label.Text == "STAMP IT!" end)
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
		comes(REAL); soon(function() return Ui.seen(parts.auction.gui) end); t.ok(d.reads("Counter", "he will wait for you"))
		comes(REAL, { fixed = true, kind = "stall", who = "Rusty" }); soon(function() return Ui.seen(parts.auction.gui) end); t.ok(d.reads("Counter", "it may be gone then")); t.no(d.reads("Counter", "he will wait"))
		State.set("phase", "Shop")
	end)
	t.test("a controller starts on a button that is there", function()
		comes(REAL, { only = { "worn", "buy" } }); t.equal(chosen, parts.buy)
		Counter.wait("buy"); t.no(Ui.seen(parts.buy.gui)); t.equal(chosen, Counter.bench.guide.rows.worn.button, "first the scratches"); Counter.wait(nil); t.equal(chosen, parts.buy)
		comes(FAKE, { only = { "count", "fake", "send" } }); t.equal(chosen, parts.fake)
		comes(REAL); t.equal(chosen, parts.buy); task.wait(CALM); press(parts.buy); soon(on); t.equal(chosen, parts.next)
	end)
	t.test("every page on every screen", function()
		local bad = {}
		for name, size in Walls.sizes do
			walls.screen(size)
			local function look(page) task.wait(); task.wait(); walls.tidy("Counter", name .. ", " .. page, bad, { letter = 16, finger = 42 }) end
			comes(REAL); look("talk"); comes(REAL, { fixed = true, kind = "stall", who = "Rusty" }); look("stall")
			comes({ id = "empresseugenia", fake = false, wear = false }, { ask = 28500, low = 20000 }); look("dear")
			comes(FAKE); assert(Net.call("deal", me, { act = "wrong", what = "count" })); assert(Net.call("deal", me, { act = "stamp" })); soon(function() return Ui.seen(parts.send.gui) end); look("caught")
			Stock.earn(me, 200, "test"); comes(REAL); press(parts.buy); soon(on); look("bought")
			comes(REAL); press(parts.no); soon(on); look("no")
		end
		walls.screen(Walls.PHONE)
		table.sort(bad); for i = 1, #bad, 12 do t.log("not good", { table.unpack(bad, i, math.min(i + 11, #bad)) }) end
	end)
	t.equal(require(Server.Bus).errors, 0); t.equal(d.secret, nil)
end
