-- tools for ever, snacks for one market day
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Net, Fake = require(Game.Config), require(Game.Net), require(script.Parent.Fake)
	local Bus, Store, Clock, Profiles, Stock = require(Server.Bus), require(Server.Store), require(Server.Clock), require(Server.Profiles), require(Server.Stock)
	Store.memory()
	local Extras = require(Server.Extras)
	Stock.start(); Extras.start(); Profiles.start()
	local function day(n) Clock.day, Clock.phase = n, "Shop"; Bus.fire("phase", "Shop", 0, n) end
	day(1)
	local function new(name, coins) local p = Fake.player(name); Profiles.enter(p); Profiles.get(p).coins = coins return p end
	local function me(p) local v = Fake.sent(Net, p, "me") return v[#v] end

	t.test("tools", function()
		local ann = new("Ann", 149)
		t.equal({ Net.call("tool", ann, { id = "scale" }) }, { false, "Not enough coins!" }); Stock.earn(ann, 401, "gift")
		t.ok((Net.call("tool", ann, { id = "scale" }))); t.equal(Stock.coins(ann), 400); t.equal(Profiles.get(ann).tools, { scale = true }); t.equal(me(ann), { tools = { scale = true } })
		t.equal({ Net.call("tool", ann, { id = "scale" }) }, { false, "You have it already!" }); t.equal(Stock.coins(ann), 400)
		Stock.hold(ann, "auction", 1); t.equal({ Net.call("tool", ann, { id = "book" }) }, { false, "Some of your coins are busy. Try again in a moment!" }); Stock.hold(ann, "auction", nil)
		t.ok((Net.call("tool", ann, { id = "book" }))); t.equal(Stock.coins(ann), 0)
		for _, id in { "cup", "name", "x", "" } do t.equal({ Net.call("tool", ann, { id = id }) }, { false, "unknown" }) end
		t.equal({ Net.call("tool", Fake.player("No"), { id = "scale" }) }, { false, "loading" })
	end)
	t.test("snacks last until the next market day", function()
		local ben = new("Ben", 200)
		t.no(Extras.has(ben, "cup")); t.ok((Net.call("snack", ben, { id = "cup" }))); t.ok(Extras.has(ben, "cup")); t.no(Extras.has(ben, "popcorn")); t.equal(Stock.coins(ben), 160)
		t.equal({ Net.call("snack", ben, { id = "cup" }) }, { false, "You had one today!" }); t.equal(Stock.coins(ben), 160)
		t.ok((Net.call("snack", ben, { id = "popcorn" }))); t.ok(Extras.has(ben, "cup") and Extras.has(ben, "popcorn")); t.no(Extras.has(ben, "day"))
		t.equal({ Net.call("snack", ben, { id = "day" }) }, { false, "unknown" }); t.equal({ Net.call("snack", ben, { id = "scale" }) }, { false, "unknown" })
		Bus.fire("phase", "Auction", 0, 1); t.ok(Extras.has(ben, "popcorn"), "tonight it still counts")
		day(2); t.no(Extras.has(ben, "cup")); t.equal(me(ben), { snacks = false }); t.equal(Profiles.get(ben).snacks, nil)
		t.ok((Net.call("snack", ben, { id = "cup" })), "a new day, a new one"); t.equal(Stock.coins(ben), 60)
		Profiles.leave(ben); Profiles.enter(ben); t.ok(Extras.has(ben, "cup"), "back on the same day")
		Profiles.get(ben).snacks.day = "another server/2"; Profiles.leave(ben); Profiles.enter(ben); t.no(Extras.has(ben, "cup")); t.equal(Bus.helloFor(ben).me.snacks, nil)
		t.no(Extras.has(Fake.player("No"), "cup"))
	end)
	t.test("ice cream makes fast legs", function()
		local cat = Fake.player("Cat"); local body = Instance.new("Model"); local legs = Instance.new("Humanoid"); legs.Parent = body; body.Parent = workspace.GameTest
		cat.Character = body; Profiles.enter(cat); local speed = game:GetService("StarterPlayer").CharacterWalkSpeed
		t.ok((Net.call("snack", cat, { id = "icecream" }))); t.near(legs.WalkSpeed, speed * Config.RUN, 0.01)
		day(3); t.near(legs.WalkSpeed, speed, 0.01)
	end)
	t.test("no trouble", function() t.equal(Bus.errors, 0) end)
end
