-- A beginner and somebody who knows the game on one server: for the old one the market day goes on, for the new one his lesson. Neither notices the other, until both stand at the same auction.
-- The beginner sits in front of the real screens (Child.luau). Ben is made of code: he wishes like a device, and everything he is sent is written down
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game

return function(t)
	local Child, Fake = require(script.Parent.Child), require(script.Parent.Fake)
	local c = Child.new(t, { fast = 5, seed = 5 })
	local d = c.d
	local Config, Net, Store, Bus = require(Game.Config), require(Game.Net), require(Server.Store), require(Server.Bus)
	local m, State, Screens, me = d.m, d.State, d.Screens, d.me
	local Profiles, Stock, Clock, Auction = m.Profiles, m.Stock, m.Clock, m.Auction
	local sent, send = {}, Net.send
	function Net.send(p, name, v)
		if sent[p] then table.insert(sent[p], { name, v }) end
		return send(p, name, v)
	end
	local function got(p, name) local out = {}; for _, q in sent[p] do if q[1] == name then table.insert(out, q[2]) end end return out end
	local ben = Fake.player("Ben")
	sent[ben], sent[me] = {}, {}
	local function joins(p)
		p.Parent = workspace
		local data = Profiles.new()
		Profiles.learned(data)
		data.coins, data.extra.nights, data.stats.days = 5000, 6, 8
		Store.open("Players_v1"):update("User_" .. p.UserId, function() return data end)
		Profiles.enter(p)
		t.ok(Net.call("hello", p, {}))
	end
	local function mine() return Profiles.get(me) end
	local function left() return Clock.ends - d.now end
	local function big() return Auction.run end

	t.test("alone he has all the time in the world", function()
		c:live(60, function() return c:words() ~= "" end)
		local before = left()
		d.run(30)
		t.near(left(), before, 1.5); t.equal(Clock.phase, "Shop")
	end)
	t.test("Ben joins: the day goes on, and nothing of it is cut", function()
		local before = left()
		joins(ben); d.run(20)
		t.near(left(), before - 20, 1.5)
	end)
	t.test("he learns while the day goes by", function()
		c:live(400, function() return mine().tut >= 1 end)
		t.equal(Clock.phase, "Shop"); t.equal(Clock.day, 1)
	end)
	t.test("the bell is not for him", function()
		while Clock.phase == "Shop" do d.run(1) end
		t.equal(Clock.phase, "Bell")
		t.ok(Net.call("stand", ben, {}))
		local ok, why = Net.call("stand", me, {})
		t.no(ok); t.equal(why, "Finish your first day first!")
		t.no(State.stage(), "his device knows it too")
		while Clock.phase == "Bell" do d.run(1) end
		d.run(3)
		t.ok(big(), "the big auction runs"); t.equal(State.lot, nil, "he hears nothing of it"); t.equal(#got(me, "lot"), 0)
		t.ok(#got(ben, "lot") > 0, "Ben does")
	end)
	t.test("his small auction and the big one at the same time: every message goes to the right one", function()
		c:again(function(data) data.tut = 2 end) -- his way there is long. The others need no practice
		table.clear(sent[me]); table.clear(sent[ben])
		c:live(400, function() return mine().first.lot >= 1 end)
		for _, v in got(me, "lot") do t.ok(not v or v.run == "practice", "he gets " .. tostring(v and v.run)) end
		for _, v in got(ben, "lot") do t.ok(not v or v.run == "big", "Ben gets " .. tostring(v and v.run)) end
		t.ok(#got(me, "lot") > 3)
	end)
	t.test("he is done, and the big one still runs: he can go there at once", function()
		while not (big() and big().stage ~= "over") do Net.call("stand", ben, {}); d.run(1) end -- the first one may be over by now
		c.how.street = false
		c:live(400, function() return Screens.now == "Open" end)
		while Clock.phase ~= "Bell" and not (Clock.phase == "Auction" and State.stage()) do d.run(1) end
		task.wait(0.8)
		c:live(120, function() return State.lotMe ~= nil and State.lot.run == "big" end)
		t.ok(mine().first.open)
		t.equal(State.lot.n, big().lot and big().lot.n or State.lot.n)
	end)
	t.test("his own fake, and a real person beside him: nobody goes easy on him", function()
		if not State.lotMe then return end
		Net.call("leave", me, {}); d.run(1)
		while Clock.phase ~= "Shop" do d.run(1) end
		local item = require(Server.Forge).make(Random.new(4), { id = "rubaduck", fake = true, tier = "Good", seen = { "label" }, wear = false })
		item.at, item.state = "back", "fake"
		Stock.add(me, item)
		t.ok(Net.call("send", me, { uid = item.uid }))
		while Clock.phase == "Shop" do d.run(1) end
		t.ok(Net.call("stand", me, {})); t.ok(Net.call("stand", ben, {}))
		local seen
		for _ = 1, 900 do
			d.run(0.5)
			local run = big()
			local lot = run and run.lot
			if lot and lot.item and lot.item.uid == item.uid then
				seen = true
				t.no(lot.easy, "with Ben there it is a real auction"); t.no(State.lotMe and State.lotMe.easy)
				if run.stage == "inspect" then Net.call("line", me, { n = 1 }); Net.call("call", ben, { fake = true }) end
				if run.stage == "reveal" and lot.done then break end
			elseif seen then break end
			if Clock.phase == "Results" then break end
		end
		t.ok(seen, "his duck was there")
		t.ok(mine().first.believed, "that was his first one. The next has to be good enough, however this one went")
	end)
	t.test("Ben goes home: the time stands still again as long as only beginners are here", function()
		Profiles.leave(ben); ben.Parent = nil
		c:again(function() return Profiles.new() end)
		while Clock.phase ~= "Shop" do d.run(1) end
		local before = left()
		d.run(20)
		t.near(left(), before, 1.5)
		t.equal(Bus.errors, 0); t.equal(d.secret, nil)
	end)
end
