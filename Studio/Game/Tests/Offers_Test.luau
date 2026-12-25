-- what costs Robux: given exactly once, shown at the right time, and whose turn it is to host
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Net, Fake = require(Game.Config), require(Game.Net), require(script.Parent.Fake)
	local SHOW, asset = Config.SHOW, {}
	for i, q in Config.OFFERS do q.asset = 900 + i; asset[q.id] = q.asset end -- everything is for sale ...
	for _, q in Config.OFFERS do if q.id == "thunder" then q.asset = 0 end end -- ... but this
	local Bus, Live, Store, Profiles = require(Server.Bus), require(Server.Live), require(Server.Store), require(Server.Profiles)
	Store.memory()
	local Shops, Offers = require(Server.Shops), require(Server.Offers)
	require(Server.Models).off = true
	local now, day = 1000, 20000 * 86400
	Profiles.time = function() return day end
	local owns, policy, asked, people = {}, {}, 0, {} -- what Roblox knows: owns[name] = { [asset] = true }
	function Offers.owns(player, id) asked += 1; if owns.broken then error("no answer") end return owns[player.Name] ~= nil and owns[player.Name][id] == true end
	function Offers.policy(player) return { IsPaidItemTradingAllowed = policy[player.Name] ~= false } end
	function Offers.find(id) for _, p in people do if p.UserId == id and p.Parent then return p end end return nil end
	Offers.wait = function() task.wait() end
	require(Server.Stock).start(); Live.start(); Shops.start(); Offers.start(now); Profiles.start()

	local function new(name, id) local p = Fake.player(name, id); table.insert(people, p); Profiles.enter(p); task.wait() return p end
	local function back(p, later) Profiles.leave(p); p.Parent = nil; day += later or 0 return new(p.Name, p.UserId) end
	local function out(...) for _, p in { ... } do Profiles.leave(p); p.Parent = nil end end
	local function me(p) return Bus.helloFor(p).me.extra end
	local function wish(p, act, id, o) o = o or {}; o.act, o.id = act, id return Net.call("offer", p, o) end
	local function told(p) local v = Fake.sent(Net, p, "toast") return v[#v] and v[#v].text or "" end
	local bills = 0
	local function pay(p, id, bill) bills += 1 return Offers.receipt({ PlayerId = p.UserId, ProductId = asset[id], PurchaseId = bill or "bill" .. bills, CurrencySpent = 1 }) end
	local function saved(p) local _, v = Store.open("Players_v1"):read("User_" .. p.UserId) return v.extra end

	t.test("the list is good", function()
		local ids = {}
		for _, q in Config.OFFERS do
			t.no(ids[q.id], "twice: " .. q.id); ids[q.id] = true
			t.ok(q.kind == "pass" or q.kind == "product", q.id); t.ok(q.robux > 0 and q.robux % 1 == 0, q.id); t.ok(q.page == "looks" or q.page == "show", q.id)
			t.ok(#q.name <= 18, q.name); t.ok(#q.text <= 72, q.text); t.ok(q.after == nil or q.after == "auction" or q.after == "sale", q.id)
			if q.kind == "pass" then t.no(q.throws, "a free trial of a pass must not leave anything behind") end
		end
		for id in SHOW.cards do t.ok(ids[id], id) end
	end)
	t.test("nobody sees everything on his first day", function()
		local ann = new("Ann")
		t.equal(me(ann).show, { "kit" }); t.equal(me(ann).throws, 0); t.equal({ wish(ann, "buy", "gold") }, { false, "unknown" })
		Bus.fire("night", ann, 1); t.equal(me(ann).show, { "kit", "throws5", "throws25", "host", "gold" }); t.equal(me(ann).throws, SHOW.gift); t.ok(string.find(told(ann), "free throws"))
		Bus.fire("night", ann, 1); t.equal(me(ann).throws, SHOW.gift, "only once")
		Bus.fire("sold", ann, { id = "boltbot" }, 90, "shopper"); t.equal(#me(ann).show, 5)
		Bus.fire("sold", ann, { id = "boltbot" }, 90, "auction"); t.equal(#me(ann).show, #Config.OFFERS)
		t.equal({ wish(ann, "buy", "thunder") }, { false, "This comes soon!" }); t.ok((wish(ann, "buy", "gold")))
		for _, id in { "coins", "", "asset", "look" } do t.equal({ wish(ann, "buy", id) }, { false, "unknown" }); t.equal({ wish(ann, "wear", id) }, { false, "unknown" }) end
		t.equal({ wish(ann, "fly") }, { false, "unknown" }); t.no((wish(ann, "buy"))); t.equal({ wish(Fake.player("No"), "open") }, { false, "loading" })
		out(ann)
	end)
	t.test("paid once, given once", function()
		local ben = new("Ben")
		t.ok(pay(ben, "kit", "A")); t.equal(me(ben).throws, 5); t.equal(me(ben).owns, { kit = true }); t.equal(me(ben).look, { stamp = "kit" }); t.ok(Offers.has(ben, "kit"))
		t.ok(Live.shop(Shops.plot(ben)):GetAttribute("Open")); t.equal(saved(ben).throws, 5); t.ok(saved(ben).paid.A)
		t.ok(pay(ben, "kit", "A"), "asked again: yes, he has it"); t.equal(me(ben).throws, 5)
		t.equal({ wish(ben, "buy", "kit") }, { false, "You have it already!" })
		t.ok(pay(ben, "throws25", "B")); t.equal(me(ben).throws, 30)
		ben = back(ben); t.equal(me(ben).throws, 30); t.ok(pay(ben, "throws25", "B"), "another visit, the same receipt"); t.equal(me(ben).throws, 30); t.ok(Offers.has(ben, "kit"))
		t.no(pay(ben, "gold", "C"), "a pass is not paid here"); t.no(Offers.receipt({ PlayerId = ben.UserId, ProductId = 5, PurchaseId = "D" })); t.no(Offers.receipt({ PlayerId = 1, ProductId = asset.kit, PurchaseId = "E" }))
		out(ben); t.no(Offers.has(ben, "kit")); t.no(pay(ben, "throws5", "F"), "he is gone")
	end)
	t.test("the store does not answer", function()
		local cat = new("Cat")
		Store.trouble = function() return "no answer" end
		t.no(pay(cat, "throws5", "A"), "not written, so we do not say yes"); t.equal(me(cat).throws, 5)
		Store.trouble = nil
		t.ok(pay(cat, "throws5", "A")); t.equal(me(cat).throws, 5); t.equal(saved(cat).throws, 5)
		out(cat)
	end)
	t.test("the receipt comes before the saved game", function()
		local dan = Fake.player("Dan"); table.insert(people, dan)
		local answer
		task.spawn(function() answer = pay(dan, "throws5", "A") end)
		task.wait(); t.equal(answer, nil, "it waits"); Profiles.enter(dan)
		for _ = 1, 20 do if answer == nil then task.wait() end end
		t.equal(answer, true); t.equal(me(dan).throws, 5)
		out(dan)
	end)
	t.test("only the newest receipts are kept", function()
		local eva = new("Eva")
		for i = 1, 70 do day += 1; t.ok(pay(eva, "throws5", "R" .. i)) end
		local n = 0
		for _ in Profiles.get(eva).extra.paid do n += 1 end
		t.equal(n, 60); t.ok(Profiles.get(eva).extra.paid.R70); t.no(Profiles.get(eva).extra.paid.R10); t.equal(me(eva).throws, 350)
		out(eva)
	end)
	t.test("a pass can come and go", function()
		local fay = new("Fay"); local folder = Live.shop(Shops.plot(fay))
		t.no(Offers.has(fay, "gold")); owns.Fay = { [asset.gold] = true, [asset.stars] = true }
		wish(fay, "open"); task.wait(); t.ok(Offers.has(fay, "gold")); t.ok(folder:GetAttribute("Gold")); t.equal(me(fay).look, { stamp = "gold", fx = "stars" }); t.equal(me(fay).hosts, 1); t.no(folder:GetAttribute("Open"))
		t.ok(table.find(me(fay).show, "gold"), "what he has he always sees")
		pay(fay, "kit"); t.equal(me(fay).look.stamp, "gold", "he wears what he had on"); t.ok((wish(fay, "wear", "kit"))); t.equal(Offers.look(fay, "stamp"), "kit")
		t.ok((wish(fay, "wear", "kit"))); t.equal(Offers.look(fay, "stamp"), nil); t.ok((wish(fay, "wear", "gold"))); t.equal({ wish(fay, "wear", "fireworks") }, { false, "You do not have this yet!" }); t.equal({ wish(fay, "wear", "throws5") }, { false, "unknown" })
		owns.broken = true; Bus.fire("phase", "Shop", 0, 1); for _ = 1, 40 do task.wait() end; t.ok(Offers.has(fay, "gold"), "no answer changes nothing"); owns.broken = nil
		owns.Fay = {}; Bus.fire("phase", "Shop", 0, 1); for _ = 1, 40 do task.wait() end; t.no(Offers.has(fay, "gold"), "the trial is over"); t.no(folder:GetAttribute("Gold")); t.equal(me(fay).look, {}); t.equal(me(fay).hosts, 0)
		local plot = Shops.plot(fay); out(fay); t.no(Live.shop(plot):GetAttribute("Open"), "the next owner has no sign")
	end)
	t.test("cards", function()
		local gus = new("Gus"); t.equal(me(gus).card, nil); Bus.fire("night", gus, 1)
		gus = back(gus, 60); t.equal(me(gus).card, nil, "back after a minute is the same visit")
		gus = back(gus, SHOW.visit + 1); t.equal(me(gus).card, "kit"); gus = back(gus, SHOW.visit + 1); t.equal(me(gus).card, "kit", "not seen yet")
		t.ok((wish(gus, "seen"))); t.equal(me(gus).card, nil); gus = back(gus, SHOW.visit + 1); t.equal(me(gus).card, "gold"); wish(gus, "seen"); gus = back(gus, SHOW.visit + 1); t.equal(me(gus).card, nil)
		out(gus)
	end)
	t.test("who hosts", function()
		local a, b, c = new("Ada"), new("Bob"), new("Cid")
		for _, p in { a, b, c } do Bus.fire("night", p, 3) end
		t.equal({ wish(a, "buy", "host") }, { false, "A show needs 4 players here. Try again later!" }); t.equal({ wish(a, "host") }, { false, "You have no show yet!" })
		local d = new("Dot")
		t.equal({ wish(a, "buy", "host", { music = "jazz", lights = "pink" }) }, { true, 1 }); t.equal({ wish(b, "buy", "host", { music = "coins", lights = "" }) }, { true, 2 }); t.equal(me(a).turn, nil, "not paid yet")
		t.no(Offers.first(a)); wish(b, "stop"); t.equal({ wish(c, "buy", "host") }, { true, 2 }); t.ok(pay(a, "host")); t.equal(me(a).turn, 1); t.equal(me(a).hosts, 1); t.ok(Offers.first(a)); t.ok(string.find(told(a), "next auction"))
		t.equal(Live.shop(1).Parent.Parent.Boards:GetAttribute("Host"), "Ada"); t.equal({ wish(a, "buy", "host") }, { false, "You have a show already!" }); wish(a, "stop"); t.equal(me(a).turn, 1, "stop is only for who has not paid")
		Offers.step(now + SHOW.hold - 1); t.ok(pay(c, "host")); t.equal(me(c).turn, 2); t.equal({ wish(b, "buy", "host") }, { true, 3 }); Offers.step(now + 2 * SHOW.hold); t.ok(pay(b, "host"), "he has paid too late"); t.equal(me(b).turn, nil); t.equal(me(b).hosts, 1); t.ok(string.find(told(b), "take your turn"))
		t.equal({ wish(b, "host", nil, { music = "happy" }) }, { true, 3 }); t.equal({ wish(b, "host", nil, { music = "swing", lights = "blue" }) }, { true, 3 }, "only other music")
		Bus.fire("phase", "Bell", 0, 1); t.equal({ workspace:GetAttribute("Host"), workspace:GetAttribute("HostMusic"), workspace:GetAttribute("HostLights") }, { "Ada", "jazz", "pink" }); t.ok(string.find(told(a), "You host tonight"))
		local show = Offers.begin({ [b] = true, [c] = true }); t.equal(show.player, c, "Ada did not come"); t.equal(workspace:GetAttribute("Host"), "Cid"); t.equal(workspace:GetAttribute("HostMusic"), SHOW.music[1].id); t.equal(me(c).hosts, 0); t.equal(me(a).hosts, 1); t.equal(me(a).turn, 1)
		Bus.fire("phase", "Shop", 0, 2); t.equal(workspace:GetAttribute("Host"), nil)
		out(a); t.equal(saved(a).hosts, 1, "nothing is lost"); t.equal(me(b).turn, 1); t.equal(Offers.begin({}), nil); t.equal(Offers.begin({ [b] = true }).lights, "blue"); t.equal(me(b).hosts, 0); t.equal(Offers.begin({ [b] = true }), nil)
		t.equal(Live.shop(1).Parent.Parent.Boards:GetAttribute("Host"), nil)
		out(b, c, d)
	end)
	t.test("a gold card brings one show a week", function()
		owns.Hal = { [asset.gold] = true }
		local hal = new("Hal"); Bus.fire("night", hal, 1); t.equal(me(hal).hosts, 1); t.equal({ wish(hal, "host") }, { true, 1 }); t.ok(Offers.begin({ [hal] = true })); t.equal(me(hal).hosts, 0); t.equal({ wish(hal, "host") }, { false, "You have no show yet!" })
		pay(hal, "host"); t.equal(me(hal).hosts, 1); day += 604800; t.equal(me(hal).hosts, 2); wish(hal, "host"); Offers.begin({ [hal] = true }); t.equal(Profiles.get(hal).extra.hosts, 1, "the free one goes first")
		day += 604800; wish(hal, "host"); Profiles.get(hal).extra.hosts = 0; owns.Hal = {}; Bus.fire("phase", "Auction", 0, 1); for _ = 1, 40 do task.wait() end
		t.equal(Offers.begin({ [hal] = true }), nil, "the card is gone, the show too"); t.equal(Profiles.get(hal).extra.hosts, 0); t.equal(me(hal).turn, nil)
		out(hal)
	end)
	t.test("throws", function()
		local ida = new("Ida"); t.no(Offers.throw(ida)); pay(ida, "throws5"); for _ = 1, 5 do t.ok(Offers.throw(ida)) end; t.no(Offers.throw(ida)); t.equal(me(ida).throws, 0); t.no(Offers.throw(Fake.player("No")))
		out(ida)
	end)
	t.test("who may not trade", function()
		policy.Jon = false
		local jon, kim = new("Jon"), new("Kim"); t.no(Offers.trades(jon)); t.ok(Offers.trades(kim)); out(jon, kim)
	end)
	t.test("a game that is not saved takes nothing", function()
		local lea = Fake.player("Lea"); table.insert(people, lea)
		Store.trouble = function() return "no answer" end; Profiles.enter(lea); Store.trouble = nil
		t.no(Profiles.safe(lea)); t.no(pay(lea, "throws5")); t.equal(me(lea).throws, 0); t.no((wish(lea, "buy", "kit")))
		out(lea)
	end)
	t.test("the door for testing", function()
		local max = new("Max"); t.ok(Offers.gift(max, "gold")); t.ok(Offers.has(max, "gold")); t.ok(Offers.gift(max, "throws5")); t.equal(me(max).throws, 5); t.no(Offers.gift(max, "coins")); out(max)
	end)
	t.test("nothing is told too much", function() for _, q in Net.log do t.equal(Fake.secret(q[3]), nil, tostring(q[2])) end end)
	t.equal(Bus.errors, 0)
end
