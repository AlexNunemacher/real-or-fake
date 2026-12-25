-- whole days on a full server: nothing breaks, no coin and no item gets lost, everybody gets on. Then a table for the balance of the game.
-- What must always be true is looked at after every second (World:check)
return function(t)
	local World = require(script.Parent.World)
	local KINDS = { World.GUESS, World.KID, World.SHARP, World.KID, World.GUESS, World.SHARP, World.KID, World.KID }
	local NAMES = { [World.GUESS] = "guess", [World.KID] = "kid", [World.SHARP] = "sharp" }
	local w = World.new(t, { seed = 5 })
	local people = {}
	for i, how in KINDS do people[i] = w:add("P" .. i, how) end

	t.test("the first day with eight players", function()
		w:run(400)
		t.equal(w.day, 2)
		local sellers = 0
		for _, me in people do
			if (me.log.sold or 0) > 0 then sellers += 1 end
			t.ok(w:rich(me) >= 85, me.player.Name .. " has nothing left to play with")
		end
		t.ok(sellers >= 6, "only " .. sellers .. " have sold something in a whole day") -- a few may have bad luck: the order of the players is by chance, so every run is different
	end)
	t.test("two more days, and all the time somebody leaves and comes back", function()
		local away = {}
		w:run(800, function()
			for i, me in table.clone(people) do -- away[i] = when he comes back
				if away[i] and w.now >= away[i] then people[i] = w:back(me); away[i] = nil
				elseif not away[i] and w.rng:NextNumber() < 0.004 then w:leave(me); away[i] = w.now + w.rng:NextInteger(5, 60) end
			end
		end)
		for i, me in people do if away[i] then people[i] = w:back(me) end end
		w:run(5)
		t.equal(w.day, 4)
		t.equal(w.m.Bus.errors, 0)
	end)
	t.test("who leaves before the angry buyer is back: the world board and the statistics know what is really his", function()
		local Stock, sent = w.m.Stock, {}
		w:leave(people[8]) -- a place for him
		local me = w:add("Shy", World.KID); me.busy = math.huge -- he does nothing by himself
		local p, old = me.player, w.m.Stats.send
		local item = Stock.add(p, w.m.Forge.make(Random.new(4), { id = "boltbot", fake = true, tier = "Perfect" }))
		me.data.saved = 99 -- the market does not pay for him any more
		local coins = Stock.all(p)
		t.ok(Stock.move(p, item.uid, 1)); w.m.Shoppers.comeNow(p, item.uid)
		for _ = 1, 100 do if Stock.held(p, "back " .. item.uid) then break end w:step() end
		t.ok(Stock.all(p) > coins, "it is sold, and the buyer is still happy")
		w.m.Stats.send = function(_, player, name, _, more) if player == p and name == "Left" then table.insert(sent, more.CustomField01) end end
		w:leave(me)
		w.m.Stats.send = old
		t.equal(me.data.coins, coins); t.equal(me.data.items[item.uid].state, "fake"); t.equal(sent, { "fooled" })
		local _, rows = require(game:GetService("ServerScriptService").Game.Store).ordered("Richest_v1"):top(100)
		local n; for _, q in rows do if q[1] == tostring(p.UserId) then n = q[2] end end
		t.equal(n, coins)
	end)
	-- for reading. With eight different seeds and six days (2026-12-25) it was: guess 1290, kid 2090, sharp 2140. Two players of a kind in one run say little
	local sum, n = {}, {}
	for _, me in people do
		local k = NAMES[me.how]
		sum[k], n[k] = (sum[k] or 0) + w:rich(me), (n[k] or 0) + 1
	end
	for k in sum do sum[k] //= n[k] end
	t.log("rich after three days", sum)
	for _, me in people do t.log(me.player.Name .. " " .. NAMES[me.how], { coins = me.data.coins, rich = w:rich(me), rep = me.data.rep, eye = me.data.eye, shop = me.data.shop, tools = me.data.tools, stats = me.data.stats }) end
end
