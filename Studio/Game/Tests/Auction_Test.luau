--[[
	Tests of Server/Auction: whole evenings with the real modules. The players are stand-ins, the time is a number and the store lies in memory.
	1  Exact scenes: the computer bidders say and bid only what the test wants, and every number stands here as the contract says it.
	2  Many evenings by chance: people of all kinds do allowed and forbidden things, come and go, and the store has its bad days. A bookkeeper who knows
	   only the contract writes down what every stamp has to bring. In the end every coin and every thing must be exactly where he says.
	After every step and every wish "look" checks what must always be true, and "screens" that everybody sees the truth of this moment, and not too early.
]]
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
	local Bus, Store, Live, Forge, Deal, Clock = require(Server.Bus), require(Server.Store), require(Server.Live), require(Server.Forge), require(Server.Deal), require(Server.Clock)
	local AuctionRun, Bots, Profiles, Stock, Sales = require(Server.AuctionRun), require(Server.Bots), require(Server.Profiles), require(Server.Stock), require(Server.Sales)
	local Progress, Models, Shops, Desk, Extras, Auction = require(Server.Progress), require(Server.Models), require(Server.Shops), require(Server.Desk), require(Server.Extras), require(Server.Auction)
	local Fake, Offers = require(script.Parent.Fake), require(Server.Offers)
	local LOT, DAY, AUCTION, ROW = Config.LOT, Config.DAY, Config.AUCTION, Config.AUCTION.row
	function Offers.policy(player) if player.Name == "Kim" then error("no answer") end return { IsPaidItemTradingAllowed = player.Name ~= "Jon" } end -- what Roblox says about him
	Offers.wait = function() coroutine.yield() end -- and whoever got no answer never asks again
	local filter = { asked = {} } -- the text filter of Roblox. slow: it needs a moment, no: it does not like it, broken: no answer at all
	function Auction.passes(player, text)
		table.insert(filter.asked, { player.Name, text })
		if filter.slow then coroutine.yield() end
		if filter.broken then error("no answer") end
		return not filter.no
	end
	local UNSAFE, LEARN = "Your saved game is not here right now. Please join again later.", "Finish your first day first!"
	local LATE, BELL, STAGE, OPEN, WAITS = "Too late for tonight!", "Wait for the bell!", "Everybody here has seen it. Try it on your next visit!", "Your last sale is not finished yet!", "It waits for the auction."
	local OWN, TOP, POOR, PURSE = "This is your own item!", "You are the highest bidder!", "Not enough coins!", "That is more than you can spend!"

	---------------------------------------------------------------- small helpers
	local function words(text) local out = {}; for w in string.gmatch(text, "%S+") do out[w] = true end return out end
	local function copy(v)
		if type(v) ~= "table" then return v end
		local out = {}
		for k, x in v do out[k] = copy(x) end
		return out
	end
	local function differ(a, b, path) -- the first place where they are not the same. nil = they are
		if type(a) ~= "table" or type(b) ~= "table" then return a ~= b and path .. " is " .. tostring(a) .. " and not " .. tostring(b) or nil end
		for k, v in b do if a[k] == nil then return path .. "." .. tostring(k) .. " is missing, it was " .. tostring(v) end end
		for k, v in a do
			local d = differ(v, b[k], path .. "." .. tostring(k))
			if d then return d end
		end
		return nil
	end
	local wrong = {} -- noticed in the middle of something, where an error would be swallowed. look() raises it
	local function no(...)
		if #wrong > 5 then return end
		local out = { ... }
		for i = 1, select("#", ...) do out[i] = tostring(out[i]) end
		table.insert(wrong, table.concat(out, " "))
	end

	---------------------------------------------------------------- the time, and the store that may be slow
	local now = 1766600000.35 -- server time is a big number
	local asleep = {} -- { when, thread }
	local function sleep(seconds)
		table.insert(asleep, { now + math.max(seconds, 0.01), coroutine.running() })
		coroutine.yield()
	end
	local function wake() -- everybody whose time has come. Who goes to sleep again wakes up later than now, so this ends
		local i = 1
		while asleep[i] do
			if asleep[i][1] <= now then task.spawn(table.remove(asleep, i)[2]) else i += 1 end
		end
	end
	Store.memory()
	Models.off = true
	Profiles.time = function() return math.floor(now) end
	Profiles.wait, Sales.wait = sleep, sleep
	local games, records = Store.open("Players_v1"), Store.open("Sales_v1")
	local function peek(store, key) -- what stands there, also when the store has a bad day
		local trouble = Store.trouble
		Store.trouble = nil
		local _, value = store:read(key)
		Store.trouble = trouble
		return value
	end

	---------------------------------------------------------------- what everybody gets to see
	local box = {} -- [player] = what his device knows: { me, lot, lotMe, results, toasts = { text }, later = { text of a message that waits for the others }, count = { [message] = n } }
	local runs = {} -- [UserId] = his practice auction
	local TRUTH = { lot = words("truth tier flaws busted caught fooled price winner winnerId worth said fx"), lotMe = words("right eye coins refund saves won easy") } -- only after the stamp
	local OPENLY = {
		lot = words("run n of stage ends id level special seller sellerId line top topName topId bids small big calls callers people ran"),
		lotMe = words("run n call tests left purse lead skip row next mine key lines"),
	}
	local function device(all) return { me = all.me or {}, lot = all.lot, lotMe = all.lotMe, news = all.news, toasts = {}, later = {}, count = {} } end
	function Net.send(player, name, data)
		local me = box[player] or device({})
		box[player] = me
		me.count[name] = (me.count[name] or 0) + 1
		local secret = Fake.secret(data)
		if secret then no("the message", name, "tells", secret) end
		if name == "me" then for k, v in data do me.me[k] = (v or k == "safe") and v or nil end
		elseif name == "toast" then table.insert(data.later and me.later or me.toasts, data.text)
		else me[name] = data end
		if not OPENLY[name] or not data then return end
		local run = data.run == "practice" and runs[player.UserId] or Auction.run
		local result = run and run.lot and run.lot.result
		for k in data do
			if TRUTH[name][k] then if not result or result.ran then no("the message", name, "has", k, "before the stamp") end
			elseif not OPENLY[name][k] then no("the message", name, "has a field nobody knows:", k) end
		end
	end
	function Net.all(name, data) for player in box do Net.send(player, name, data) end end
	local events, gains = {}, {} -- { name, player, ... } and [player] = { [why] = coins }, since the last mark()
	for _, name in { "sold", "bought", "called", "fooled" } do Bus.on(name, function(...) table.insert(events, { name, ... }) end) end
	local flow -- a test can listen: flow(player, by, why)
	Bus.on("coins", function(player, by, why)
		gains[player] = gains[player] or {}
		gains[player][why] = (gains[player][why] or 0) + by
		if flow then flow(player, by, why) end
	end)
	local function mark()
		table.clear(events); table.clear(gains)
		for _, me in box do me.toasts, me.later = {}, {} end
	end

	---------------------------------------------------------------- what the test decides, and what it wants to know
	local quiet = true -- the computer bidders do nothing by themselves
	for _, name in { "step", "finish" } do
		local real = Bots[name]
		Bots[name] = function(...) if not quiet then real(...) end end
	end
	local houses, tonight = {}, nil -- the next things of the game, and the last one of the evening. Nothing there: Forge makes them as always
	local house, unique = Forge.house, Forge.special
	function Forge.house(rng) return table.remove(houses, 1) or house(rng) end
	function Forge.special(rng, taken)
		local item = tonight or unique(rng, taken)
		tonight = nil
		return item
	end
	local stamped -- a test can listen: stamped(run, result), right after everything that happens at the stamp
	local newRun = AuctionRun.new
	function AuctionRun.new(o)
		local run, on = nil, o.on
		function o.on(what, data)
			on(what, data)
			if what == "stamp" and stamped then stamped(run, data) end
		end
		run = newRun(o)
		if o.id == "practice" then runs[o.people[1].id] = run end
		return run
	end
	local drawer = {} -- [key] = player: models that somebody is looking at
	local give, drop = Models.give, Models.drop
	function Models.give(player, item) local key = give(player, item); drawer[key] = player; return key end
	function Models.drop(player, key) if not drawer[key] then no("a model was taken away twice") end; drawer[key] = nil; drop(player, key) end

	local PARTS = { Live, Stock, Progress, Models, Shops, Desk, Extras, Offers, Auction, Clock, Profiles } -- in the order of Main
	for i, part in PARTS do
		if part.rng then part.rng = Random.new(i) end
		if part.start then part.start(now) end
	end
	local trips = {} -- { player, where or CFrame }
	function Shops.put(player, cf) table.insert(trips, { player, cf }) end
	function Shops.go(player, where) table.insert(trips, { player, where }) return Shops.plot(player) ~= nil end

	---------------------------------------------------------------- what must always be true
	local function board() -- the sign NEXT 5 ITEMS: the four of the players
		local sign, out = Live.board and game:GetService("ReplicatedStorage").Live.Boards.Next, {}
		for i = 1, 4 do out[i] = sign:GetAttribute("Name" .. i) end
		return out
	end
	local function stageModels()
		local world = workspace:FindFirstChild("GameWorld")
		local stage = world and world:FindFirstChild("Stage")
		return stage and stage:GetChildren() or {}
	end
	local function look()
		local big, seen, waiting, n = Auction.run, {}, {}, 0
		for player, data in Profiles.all() do
			local who, id, me = player.Name, player.UserId, box[player]
			-- coins: only the highest bid and open sales are held
			local lot = (runs[id] or big or {}).lot
			local bid = lot and not lot.result and lot.topId == id and lot.top or nil
			local held = Stock.held(player, "auction")
			if held ~= bid then no(who, "has", held, "coins held and leads with", bid) end
			local busy = held or 0
			for sale in data.buys do
				local part = Stock.held(player, sale)
				if not part then no(who, "has an open sale without coins for it") end
				busy += part or 0
			end
			if data.coins < 0 or data.coins % 1 ~= 0 or Stock.coins(player) < 0 or Stock.coins(player) ~= data.coins - busy then no(who, "has", data.coins, "coins,", Stock.coins(player), "are free and", busy, "are busy") end
			if me and me.me.coins ~= data.coins then no(who, "sees", me.me.coins, "coins and has", data.coins) end
			-- things
			local waits
			for uid, item in data.items do
				if seen[uid] then no(uid, "is there twice:", seen[uid], "and", who) end
				seen[uid] = who
				if item.uid ~= uid or not item.at then no(who, "has a strange thing", uid, item.at) end
				if item.at == "auction" then
					if waits then no(who, "has sent in two things") end
					waits = uid
				end
			end
			if data.auction then
				local item = data.auction.item
				if seen[item.uid] then no(item.uid, "is there twice:", seen[item.uid], "and the auction thing of", who) end
				seen[item.uid] = who
				if not data.auction.sale and not (big and big.lot and big.lot.item == item and not big.lot.result) then no(who, "misses his thing. It is not on the stage any more") end
			end
			if me and me.me.send ~= waits then no(who, "thinks he has sent in", me.me.send, "and it is", waits) end
			if waits then
				waiting[player.DisplayName] = data.waited
				n += 1
			end
		end
		local names, last = board(), math.huge
		for i = 1, 4 do
			local waited = names[i] and waiting[names[i]]
			if (names[i] ~= nil) ~= (i <= n) or names[i] and (not waited or waited > last) then no("the sign says", table.concat(names, " "), "and", n, "are waiting") break end
			if names[i] then waiting[names[i]] = nil end
			last = waited or 0
		end
		-- the stage
		local lot, models = big and big.lot, stageModels()
		local r = lot and lot.result
		local reveal = r and not r.ran and now >= lot.stamped + LOT.FALL and (lot.item.fake and "FAKE" or "REAL") or nil
		if workspace:GetAttribute("Reveal") ~= reveal then no("the light of the stage says", workspace:GetAttribute("Reveal"), "and not", reveal) end
		if #models ~= (lot and 1 or 0) or lot and (models[1].Name ~= "Lot" or models[1]:GetAttribute("N") ~= big.n) then no("on the stage are", #models, "models, number", models[1] and models[1]:GetAttribute("N")) end
		local spots = {}
		for _, p in big and big.people or {} do
			if p.spot and spots[p.spot] then no(p.name, "and", spots[p.spot], "stand at the same place") end
			if p.spot then spots[p.spot] = p.name end
		end
		if Bus.errors > 0 then no("a listener is broken"); Bus.errors = 0 end
		if #wrong > 0 then
			local text = table.concat(wrong, "\n")
			table.clear(wrong)
			error(text, 0)
		end
	end
	local function travels(view) -- a UserId cannot be a key on the way to a device
		local out = table.clone(view)
		if view.said then out.said = {}; for id, word in view.said do out.said[tostring(id)] = word end end
		return out
	end
	local function screens(guests) -- right after Auction.step: everybody knows what there is to know. guests = where he was before: whose lesson ends in this step gets the big show with the next one
		local views = {}
		for player, before in guests do
			local me, small = box[player], runs[player.UserId]
			if not Profiles.get(player) or not me or before ~= (small or player:GetAttribute("Learning") or false) then continue end
			local run = small or not player:GetAttribute("Learning") and Auction.run or nil
			if run and not views[run] then views[run] = travels(run:view()) end
			local d = differ(me.lot or {}, run and views[run] or {}, player.Name .. ": lot")
			local mine, got = run and run:mine(player.UserId) or {}, copy(me.lotMe or {})
			got.coins, got.refund, got.saves, got.key, mine.coins = nil, nil, nil, nil, nil -- AuctionRun does not know them
			d = d or differ(got, mine, player.Name .. ": lotMe")
			if d then no(d) end
			if small and me.lotMe and drawer[me.lotMe.key] ~= player then no(player.Name, "has nothing to look at") end
		end
	end

	---------------------------------------------------------------- time goes on
	local function step(seconds) -- one step of the server, so many seconds after the last one
		now += seconds or 0.2
		wake()
		for _, part in PARTS do
			local guests = {}
			if part == Auction then for player in Profiles.all() do guests[player] = runs[player.UserId] or player:GetAttribute("Learning") or false end end
			if part.step then part.step(now) end
			if part == Auction then screens(guests) end
		end
		look()
	end
	local function go(seconds) for _ = 1, math.ceil(seconds * 5 - 0.01) do step() end end
	local function jump(till) -- in long strides, but short enough that everybody is saved in time. A late step makes nothing shorter
		while till - now > 20 do step(20) end
		step(math.max(till - now, 0) + 0.01)
	end
	local function onward(run) -- to the next moment when something happens by itself
		run = run or Auction.run
		if Clock.phase ~= "Auction" and (not run or run.id == "big") then jump(Clock.ends)
		elseif run.stage == "reveal" and not run.lot.result then jump(run.began + LOT.STAMP)
		else jump(run.ends) end
	end
	local function phase(name) -- until this part of the day begins
		local n = 0
		while Clock.phase ~= name do
			onward()
			n += 1
			t.ok(n < 100, name .. " never comes")
		end
	end
	local function stage(name, lot, run) -- until lot number so and so (nothing: the one that runs) is in this stage
		run = run or Auction.run
		local n = 0
		lot = lot or math.max(run.n, 1)
		while run.n < lot or run.stage ~= name do
			onward(run)
			n += 1
			t.ok(n < 60 and run.n <= lot, name .. " of lot " .. lot .. " never comes")
		end
		return run
	end
	local function stamp(run) -- until the truth is out
		run = stage("reveal", nil, run)
		if not run.lot.result then onward(run) end
		return run.lot.result
	end

	---------------------------------------------------------------- people and things
	local dice = Random.new(11)
	local function thing(o) -- a perfect Boltbot, bought from a customer. fake = "Good": a fake of this kind. All other fields go into the thing as they are
		o = table.clone(o or {})
		local item = Forge.make(dice, { id = o.id or "boltbot", fake = o.fake ~= nil, tier = o.fake, odd = o.odd, wear = false })
		item.from, item.paid, item.tested, item.sticker = "customer", 70, { weight = true }, "REAL"
		o.id, o.fake, o.odd = nil, nil, nil
		for k, v in o do item[k] = v end
		return item
	end
	local function enter(player)
		Profiles.enter(player)
		if Profiles.get(player) then box[player] = device(Bus.helloFor(player)) end
		return player
	end
	local function come(name, coins, data) -- somebody who has learned everything. data = what is different in his saved game
		local player, new = Fake.player(name), Profiles.learned(Profiles.new())
		new.coins, new.eye = coins or 1000, 5000 -- so many Eye Points: no new rank brings a gift in the middle of a scene
		new.extra.nights = 1 -- and the free throws after the first evening he has already
		for k, v in data or {} do new[k] = v end
		games:update("User_" .. player.UserId, function() return new end)
		return enter(player)
	end
	local function quit(player) -- leaves the server
		Fake.leave(player)
		Profiles.leave(player)
		look()
	end
	local function back(player) return enter(Fake.player(player.Name, player.UserId)) end -- the same person comes again
	local function saved(player) return peek(games, "User_" .. player.UserId) end
	local function put(player, o) return Stock.add(player, thing(o)) end
	local function where(uid) -- who has it now, and the thing. nil = it is gone
		for player, data in Profiles.all() do
			if data.items[uid] then return player.Name, data.items[uid] end
			if data.auction and data.auction.item.uid == uid then return "stage", data.auction.item end
		end
		return nil
	end

	local function photo() -- everything that a wish could change
		local out = { lot = Auction.run and copy(Auction.run:view()), sign = board(), trips = #trips, people = {} }
		for player, data in Profiles.all() do
			local run = runs[player.UserId] or Auction.run
			out.people[player.Name] = { data = copy(data), free = Stock.coins(player), mine = run and run:mine(player.UserId), talks = Desk.deal(player) ~= nil }
		end
		return out
	end
	local function ask(player, name, data) -- a wish, as it comes from a device
		local ok, answer = Net.call(name, player, data)
		if answer == "error" then no("the wish", name, "is broken") end
		look()
		return ok, answer
	end
	local function yes(player, name, data, wanted) t.equal({ ask(player, name, data) }, { true, wanted }, player.Name .. ": " .. name) end
	local function refuse(player, name, data, reason) -- he hears why, and nothing at all has changed
		local before = photo()
		t.equal({ ask(player, name, data) }, { false, reason }, player.Name .. ": " .. name)
		t.equal(differ(photo(), before, "after the no"), nil)
	end

	local function fresh(special) -- everybody goes home, and a new day begins
		Store.trouble, quiet, tonight, stamped, flow = nil, true, special, nil, nil
		for player in table.clone(Profiles.all()) do task.spawn(quit, player) end
		for _, q in { asleep, runs, box, houses, trips, drawer, wrong } do table.clear(q) end
		for _, model in stageModels() do model:Destroy() end
		workspace:SetAttribute("Reveal", nil)
		Bus.errors = 0
		now += 1
		Clock.day += 1
		Clock.start(now)
		mark()
	end
	local function scene(name, fn, special)
		t.test(name, function()
			fresh(special and thing(special))
			fn()
			look()
			for player, data in Profiles.all() do -- nothing is left over
				t.equal(next(data.buys), nil, player.Name .. " has an open sale")
				t.ok(not data.auction or not data.auction.sale, player.Name .. " has an open sale")
			end
		end)
	end
	local function evening(...) -- these people stand at the stage when the bell is over, and the first thing lies on the table
		phase("Bell")
		for _, player in { ... } do yes(player, "stand") end
		phase("Auction")
		step()
		t.equal({ Auction.run.n, Auction.run.stage }, { 1, "inspect" })
		return Auction.run
	end
	local function bot(i) -- the id of computer bidder number i
		local n = 0
		for _, p in Auction.run.people do
			n += p.bot and 1 or 0
			if n == i then return p.id end
		end
		error("there is no computer bidder number " .. i)
	end
	local function say(who, word)
		if type(who) == "number" then t.equal({ Auction.run:call(bot(who), word == "fake") }, { true, word })
		else yes(who, "call", { fake = word == "fake" }, word) end
	end
	local function bid(who, price)
		if type(who) == "number" then t.equal({ Auction.run:bid(bot(who), price) }, { true, price })
		else yes(who, "bid", { price = price }, price) end
	end

	---------------------------------------------------------------- sending in
	scene("send: one thing, another one, nothing. The sign and his screens know it at once", function()
		local ann, ben = come("Ann"), come("Ben")
		local a, b = put(ann), put(ann, { id = "winklo" })
		t.ok(Stock.move(ann, b.uid, 2, 100))
		yes(ann, "send", { uid = a.uid })
		t.equal({ a.at, b.at, board() }, { "auction", 2, { "Ann" } })
		yes(ann, "send", { uid = a.uid })
		t.equal({ a.at, board() }, { "auction", { "Ann" } }, "twice is not more than once")
		t.equal(Bus.helloFor(ann).me.send, a.uid, "also when his game starts again")
		yes(ann, "send", { uid = b.uid })
		t.equal({ a.at, b.at, b.price, board() }, { "back", "auction", nil, { "Ann" } }, "the other one instead, from the shelf")
		local c = put(ben)
		yes(ben, "send", { uid = c.uid })
		t.equal(#board(), 2)
		yes(ann, "send", {})
		t.equal({ b.at, board(), box[ann].me.send }, { "back", { "Ben" }, nil })
		yes(ann, "send")
		phase("Bell")
		yes(ann, "send", { uid = a.uid })
		t.equal(#board(), 2, "also while the bell rings")
		yes(ben, "send", {})
	end)
	scene("send: what must not go, and then everything stays as it was", function()
		local ann, ben = come("Ann"), come("Ben")
		local good, trophy = put(ann), put(ann, { fake = "Good", trophy = true, state = "fake" })
		local odd, ran, his = put(ann, { odd = "count", state = "odd" }), put(ann, { ran = game.JobId }), put(ben)
		for _, before in { false, good.uid } do -- with and without something that waits already
			if before then yes(ann, "send", { uid = before }) end
			refuse(ann, "send", { uid = trophy.uid }, "A trophy is not for sale!")
			refuse(ann, "send", { uid = odd.uid }, "Too precious for the auction. Put it on your shelf!")
			refuse(ann, "send", { uid = ran.uid }, STAGE)
			refuse(ann, "send", { uid = his.uid }, "gone")
			refuse(ann, "send", { uid = "nothing" }, "gone")
			refuse(ann, "send", { uid = 5 }, "bad data")
		end
		local maybe, known = put(ben, { odd = "count" }), put(ben, { fake = "Good", state = "fake" })
		yes(ben, "send", { uid = maybe.uid }) -- nobody knows that it is a Factory Error, and a no would tell him
		yes(ben, "send", { uid = known.uid }) -- a proven fake may try to fool people
		phase("Auction")
		refuse(ann, "send", { uid = good.uid }, LATE)
		refuse(ann, "send", {}, LATE)
		phase("Results")
		refuse(ann, "send", { uid = good.uid }, LATE)
	end)
	scene("send, stand: not while somebody is learning, not without a saved game, not when it could not be saved for long", function()
		local ann = come("Ann")
		local item = put(ann)
		ann:SetAttribute("Learning", true)
		refuse(ann, "send", { uid = item.uid }, LEARN)
		phase("Bell")
		refuse(ann, "stand", {}, LEARN)
		ann:SetAttribute("Learning", nil)
		yes(ann, "send", { uid = item.uid })
		yes(ann, "stand")
		Store.trouble = function() return "no answer" end
		local ben = Fake.player("Ben")
		enter(ben) -- his game could not be loaded: he plays, but nothing of it is ever saved
		local new = put(ben)
		phase("Auction"); step()
		stage("bid", 4)
		t.no(Profiles.safe(ann), "her last good save is too old")
		refuse(ann, "bid", { price = Auction.run:next(ann.UserId) }, UNSAFE)
		yes(ann, "call", { fake = true }, "fake")
		refuse(ann, "stand", {}, UNSAFE)
		phase("Shop")
		for _, p in { ann, ben } do
			local mine = p == ann and item or new
			refuse(p, "send", { uid = p == ann and put(ann).uid or new.uid }, UNSAFE)
			t.equal(mine.at, "back")
		end
		phase("Bell")
		refuse(ben, "stand", {}, UNSAFE)
		Store.trouble = nil
		go(Config.SAVE.every + 1)
		t.ok(Profiles.safe(ann)); t.no(Profiles.safe(ben))
		yes(ann, "stand")
		local nobody = Fake.player("Nobody") -- his game is still loading
		for _, wish in { "send", "stand", "leave", "call", "lotTest", "line", "skip", "bid" } do
			t.equal({ ask(nobody, wish, { fake = true, tool = "lamp", n = 1, price = 50 }) }, { false, "loading" }, wish)
		end
	end)
	scene("what waits for the auction is locked, and afterwards it is free again", function()
		local ann = come("Ann")
		local item = put(ann)
		yes(ann, "send", { uid = item.uid })
		for wish, data in { shelve = { slot = 1 }, unshelve = {}, price = { price = 100 }, scrap = {}, claim = { what = "count" } } do
			data.uid = item.uid
			refuse(ann, wish, data, WAITS)
		end
		yes(ann, "sticker", { uid = item.uid, mark = "FAKE" })
		phase("Auction"); phase("Shop") -- nobody comes, everything goes back
		yes(ann, "shelve", { uid = item.uid, slot = 1 })
	end)

	---------------------------------------------------------------- the stage
	scene("nobody comes: the stage waits 30 seconds, then everything goes back", function()
		local ann, ben = come("Ann", nil, { waited = 2 }), come("Ben")
		local a, b = put(ann), put(ben)
		yes(ann, "send", { uid = a.uid }); yes(ben, "send", { uid = b.uid })
		phase("Bell")
		yes(ann, "stand"); yes(ann, "leave")
		phase("Auction")
		local began = now
		t.ok(Auction.busy())
		go(DAY.WAIT - 1)
		t.equal({ Auction.run.stage, Auction.run.n, a.at, box[ann].lot.stage }, { "wait", 0, "auction", "wait" })
		go(1.4)
		t.equal({ Auction.run.stage, Auction.run.n, a.at, b.at, board() }, { "over", 0, "back", "back", {} })
		t.no(Auction.busy())
		t.equal(Clock.phase, "Results")
		t.near(now - began, DAY.WAIT, 0.5)
		t.equal({ Profiles.get(ann).waited, Profiles.get(ben).waited }, { 2, 0 }, "nobody was left out")
		t.equal(box[ann].toasts, { "Your Boltbot is back. Come to the stage when the bell rings!" })
		t.equal(box[ann].results, nil, "there was no auction")
		phase("Shop")
		t.equal({ box[ann].lot, Auction.run }, { false, nil })
	end)
	scene("stand: from the bell until the last lot begins", function()
		local ann, ben, cat = come("Ann"), come("Ben"), come("Cat")
		refuse(ann, "stand", {}, BELL)
		phase("Auction")
		yes(ben, "stand") -- the stage waits for the first one
		step()
		t.equal({ Auction.run.n, Auction.run.stage }, { 1, "inspect" })
		stage("inspect", LOT.COUNT - 1)
		yes(ann, "stand")
		t.ok(box[ann].lotMe, "he plays in the lot that they are looking at")
		stage("bid")
		yes(cat, "stand")
		t.equal({ box[cat].lotMe, box[cat].count.lotMe }, {}, "too late for this one, so his screen stays closed")
		t.equal({ box[cat].toasts, box[ann].toasts }, { { "You are in! The next item comes in a moment." }, {} }, "but he hears that it has worked")
		t.equal({ ask(cat, "call", { fake = true }) }, { false, "late" })
		stage("inspect", LOT.COUNT)
		t.ok(box[cat].lotMe, "but in for the next one")
		yes(ann, "leave")
		refuse(ann, "stand", {}, LATE)
		phase("Results")
		refuse(ann, "stand", {}, LATE)
		phase("Shop")
		refuse(ann, "stand", {}, BELL)
	end)
	scene("who has gone home again while the bell rang is brought back when the show begins", function()
		local ann, ben = come("Ann"), come("Ben")
		phase("Bell"); yes(ann, "stand"); yes(ben, "stand"); yes(ben, "leave")
		yes(ann, "go", { to = "shop" }); t.ok(Desk.open(ann, Deal.new({ kind = "counter", item = thing(), tools = {}, now = now, rng = dice, ask = 80, low = 60 })))
		phase("Auction"); step()
		local n = Shops.plot(ann)
		t.equal(trips[#trips], { ann, workspace.Map.Yard["Auction yard"]["Bid stand " .. n]["BidSpot_" .. n].CFrame }); t.equal(Desk.deal(ann), nil, "the talk is put aside")
		t.ok(box[ann].lotMe); t.equal({ box[ben].lotMe }, {}, "Ben did not want to")
	end)
	scene("he waits for his first item at home and serves somebody: the next item comes, and that customer has to wait", function()
		local ann, ben = come("Ann"), come("Ben")
		evening(ann); say(ann, "real"); stage("bid", 1); yes(ben, "stand"); yes(ben, "go", { to = "shop" })
		t.ok(Desk.open(ben, Deal.new({ kind = "counter", item = thing(), tools = {}, now = now, rng = dice, ask = 80, low = 60 }))); step(); t.ok(Desk.deal(ben), "nobody disturbs him before")
		stage("inspect", 2); t.ok(box[ben].lotMe); t.equal(Desk.deal(ben), nil, "or it would stay behind the window of the auction")
	end)
	scene("stand ends a talk and brings him to the stand with the number of his shop, leave brings him home", function()
		local ann = come("Ann")
		phase("Bell")
		local deal = Deal.new({ kind = "stall", item = thing(), tools = {}, now = now, rng = dice, ask = 80, low = 80, fixed = true })
		t.ok(Desk.open(ann, deal))
		t.ok(Desk.deal(ann) == deal)
		yes(ann, "stand")
		t.equal({ Desk.deal(ann), deal.over, Profiles.get(ann).coins }, { nil, nil, 1000 }, "it is only put aside")
		local n = Shops.plot(ann)
		local spot = workspace.Map.Yard["Auction yard"]["Bid stand " .. n]["BidSpot_" .. n]
		t.equal(trips[#trips], { ann, spot.CFrame })
		phase("Auction"); step()
		local mine = 0
		for _, p in box[ann].lot.people do if p.spot == n then mine += 1; t.equal(p.id, ann.UserId) end end
		t.equal(mine, 1)
		yes(ann, "leave")
		t.equal(trips[#trips], { ann, "shop" })
		t.equal(box[ann].lotMe, false)
		t.equal(#box[ann].lot.people, 5 - 1, "nobody stands at his place")
	end)
	scene("a computer bidder makes room, and finds another stand for the next lot", function()
		local people = { come("Ann") }
		evening(people[1])
		t.equal(#Auction.run.people, AUCTION.bidders)
		for _, name in { "Ben", "Cat", "Dan", "Eve", "Fay", "Gus", "Hal" } do -- look checks that never two stand at the same place
			table.insert(people, come(name))
			yes(people[#people], "stand")
		end
		t.equal(#trips, Config.PLOTS + 1, "everybody was brought to his stand, Ann once more when the show began")
		stage("inspect", 2)
		t.equal(#Auction.run.people, Config.PLOTS + AUCTION.botsLeast, "two computer bidders are always there")
		for i = 3, 8 do yes(people[i], "leave") end
		stage("inspect", 3)
		t.equal(#Auction.run.people, AUCTION.bidders)
		for _, p in Auction.run.people do t.ok(p.spot, p.name .. " has a stand again") end
	end)
	scene("a player without a shop cannot stand anywhere", function()
		for i = 1, Config.PLOTS do come("P" .. i) end
		local ninth = come("Ninth") -- he is sent away, but his wishes can still come
		phase("Bell")
		refuse(ninth, "stand", {}, "loading")
	end)
	scene("leave and stand again: the same purse, tests, call and row", function()
		local ann, ben = come("Ann", 1001), come("Ben", 5000)
		houses = { thing(), thing(), thing() }
		evening(ann, ben)
		say(ann, "real")
		stage("bid")
		bid(ann, 40)
		stage("inspect", 2)
		t.equal({ box[ann].lotMe.purse, box[ann].lotMe.row, box[ann].lotMe.next, box[ann].lotMe.left }, { 500 - 40, 1, ROW[2], 2 }, "half of her 1001 coins, minus what she has paid. Purses are whole numbers")
		say(ann, "fake")
		local ok, shown = ask(ann, "lotTest", { tool = "scale" })
		t.equal({ ok, shown }, { true, "120 g" })
		local before = box[ann].lotMe
		yes(ann, "leave")
		t.equal(box[ann].lotMe, false)
		refuse(ann, "call", { fake = false }, "late")
		yes(ann, "stand")
		t.equal(box[ann].lotMe, before)
		yes(ann, "leave")
		quit(ann)
		ann = back(ann)
		t.equal(box[ann].lotMe, nil, "she has to come to the stage first")
		yes(ann, "stand")
		t.equal(box[ann].lotMe, before, "also after she was gone from the server")
		yes(ann, "snack", { id = "popcorn" })
		yes(ann, "leave"); yes(ann, "stand")
		t.equal(box[ann].lotMe.left, 1, "the lot that runs stays as it is")
		stage("inspect", 3)
		t.equal({ box[ann].lotMe.left, box[ann].lotMe.row, box[ann].lotMe.purse }, { 3, 0, 460 }, "one more test, and a wrong call starts the row again")
	end)
	scene("an evening counts only for whoever stands there until the end", function()
		local ann, ben, cat = come("Ann"), come("Ben"), come("Cat")
		evening(ann, ben, cat)
		yes(ben, "leave"); yes(cat, "leave"); stage("inspect", 2); yes(cat, "stand")
		phase("Results")
		local function nights(player) return Profiles.get(player).extra.nights end
		t.equal({ nights(ann), nights(ben), nights(cat) }, { 2, 1, 2 })
		t.ok(box[ben].results and box[ann].results, "the winners are for everybody who was there")
	end)
	scene("popcorn: one more test in every lot", function()
		local ann = come("Ann")
		yes(ann, "snack", { id = "popcorn" })
		local run = evening(ann)
		for n = 1, 2 do
			t.equal(box[ann].lotMe.left, 3)
			for _, tool in { "scale", "lamp", "book" } do t.ok(ask(ann, "lotTest", { tool = tool })) end
			stage("inspect", n + 1)
		end
		t.equal(run.n, 3)
	end)

	---------------------------------------------------------------- what costs Robux (Offers): only show, it changes no price, no call and no coin
	local function desk() local x = workspace.Map.Stage["Auction stage"]["Host desk"].HostSpot return x.CFrame end
	local function spotOf(run, player) for _, p in run.people do if p.id == player.UserId then return p.spot end end return nil end
	scene("the host of tonight stands at the big desk, and only for one evening", function()
		local ann, ben = come("Ann", nil, { extra = { hosts = 2, nights = 1 } }), come("Ben")
		yes(ann, "offer", { act = "host", music = "jazz", lights = "blue" }, 1)
		phase("Bell"); step()
		t.equal(workspace:GetAttribute("Host"), "Ann", "everybody can see it as soon as the bell rings")
		yes(ben, "stand"); yes(ann, "stand")
		t.equal(trips[#trips], { ann, desk() })
		phase("Auction"); step()
		local at = {}; for _, q in trips do at[q[1].Name] = q[2] end -- the show brings both to their places once more, in any order
		t.equal(at.Ann, desk()); t.ok(at.Ben ~= desk())
		t.equal({ spotOf(Auction.run, ann), spotOf(Auction.run, ben) }, { 9, Shops.plot(ben) })
		t.equal({ Profiles.get(ann).extra.hosts, workspace:GetAttribute("HostMusic"), workspace:GetAttribute("HostLights") }, { 1, "jazz", "blue" })
		say(ann, "real"); yes(ann, "leave"); yes(ann, "stand")
		t.equal({ trips[#trips][2], spotOf(Auction.run, ann) }, { desk(), 9 }, "she goes and comes back: it is still her evening")
		stage("inspect", 2); say(ann, "fake")
		phase("Shop"); step()
		t.equal(workspace:GetAttribute("Host"), nil)
		evening(ann, ben)
		t.equal({ spotOf(Auction.run, ann), workspace:GetAttribute("Host"), Profiles.get(ann).extra.hosts }, { Shops.plot(ann), nil, 1 }, "she has another show, but has not taken her turn")
	end)
	scene("the first host in the line does not come: the next one hosts, and she keeps her show", function()
		local ann, ben = come("Ann", nil, { extra = { hosts = 1, nights = 1 } }), come("Ben", nil, { extra = { hosts = 1, nights = 1 } })
		yes(ann, "offer", { act = "host" }, 1); yes(ben, "offer", { act = "host" }, 2)
		phase("Bell"); yes(ben, "stand")
		t.ok(trips[#trips][2] ~= desk(), "until the bell stops she can still come")
		phase("Auction"); step()
		t.equal(trips[#trips], { ben, desk() }); t.equal(spotOf(Auction.run, ben), 9)
		t.equal({ workspace:GetAttribute("Host"), Profiles.get(ann).extra.hosts, Profiles.get(ben).extra.hosts }, { "Ben", 1, 0 })
		yes(ann, "stand"); t.equal(spotOf(Auction.run, ann), Shops.plot(ann))
	end)
	scene("nobody was there when the bell stopped, and then the host comes", function()
		local ann, ben = come("Ann", nil, { extra = { hosts = 1, nights = 1 } }), come("Ben")
		yes(ann, "offer", { act = "host" }, 1)
		phase("Auction"); step()
		t.equal({ Auction.run.stage, workspace:GetAttribute("Host") }, { "wait", nil })
		yes(ann, "stand"); t.equal({ trips[#trips][2], spotOf(Auction.run, ann), workspace:GetAttribute("Host") }, { desk(), 9, "Ann" })
	end)
	scene("nobody was there when the bell stopped. The second one in the line comes first: he hosts, and she keeps her show", function()
		local ann, ben, cat = come("Ann", nil, { extra = { hosts = 1, nights = 1 } }), come("Ben", nil, { extra = { hosts = 1, nights = 1 } }), come("Cat")
		yes(ann, "offer", { act = "host" }, 1); yes(ben, "offer", { act = "host" }, 2)
		phase("Auction"); step(); t.equal(Auction.run.stage, "wait")
		yes(ben, "stand"); t.equal({ trips[#trips][2], spotOf(Auction.run, ben), workspace:GetAttribute("Host") }, { desk(), 9, "Ben" })
		yes(ann, "stand"); yes(cat, "stand"); t.equal({ spotOf(Auction.run, ann), Profiles.get(ann).extra.hosts, box[ann].me.extra.turn, workspace:GetAttribute("Host") }, { Shops.plot(ann), 1, 1, "Ben" })
	end)
	scene("the host loses the connection and comes back: it is still her evening", function()
		local ann, ben = come("Ann", nil, { extra = { hosts = 1, nights = 1 } }), come("Ben")
		yes(ann, "offer", { act = "host" }, 1); evening(ann, ben); t.equal(spotOf(Auction.run, ann), 9)
		quit(ann); step(); ann = back(ann); yes(ann, "stand")
		t.equal({ trips[#trips], spotOf(Auction.run, ann), Profiles.get(ann).extra.hosts }, { { ann, desk() }, 9, 0 })
	end)
	scene("throws: when the stamp has come down, tomatoes only at a busted fake, three for one thing", function()
		local ann, ben, cat = come("Ann", nil, { extra = { throws = 5, nights = 1 } }), come("Ben"), come("Cat", nil, { extra = { throws = 5, nights = 1 } })
		houses = { thing({ fake = "Good" }), thing(), thing({ fake = "Good" }) }
		evening(ann, ben)
		say(ann, "fake"); say(ben, "fake")
		refuse(ann, "throw", { what = "rose" }, "late")
		t.ok(stamp().busted)
		refuse(ann, "throw", { what = "rose" }, "late") -- the stamp is still falling
		go(LOT.FALL + 0.2)
		refuse(ann, "throw", { what = "coin" }, "unknown"); refuse(ann, "throw", {}, "bad data")
		yes(ann, "throw", { what = "tomato" }, nil)
		t.equal({ box[ben].throw, box[cat].throw }, { { by = ann.UserId, what = "tomato", n = 1 }, { by = ann.UserId, what = "tomato", n = 1 } })
		refuse(ben, "throw", { what = "tomato" }, "You have no throws left!"); refuse(cat, "throw", { what = "tomato" }, "late") -- Cat does not take part
		yes(ann, "throw", { what = "rose" }); yes(ann, "throw", { what = "confetti" })
		refuse(ann, "throw", { what = "tomato" }, "That is enough for this one!")
		t.equal({ Profiles.get(ann).extra.throws, box[ann].me.extra.throws }, { 2, 2 })
		stage("inspect", 2); refuse(ann, "throw", { what = "rose" }, "late")
		stamp(); go(LOT.FALL + 0.2)
		refuse(ann, "throw", { what = "tomato" }, "Tomatoes are only for busted fakes!"); yes(ann, "throw", { what = "rose" })
		stage("inspect", 3); say(ann, "real"); t.no(stamp().busted); go(LOT.FALL + 0.2)
		refuse(ann, "throw", { what = "tomato" }, "Tomatoes are only for busted fakes!"); yes(ann, "throw", { what = "confetti" }); refuse(ann, "throw", { what = "rose" }, "You have no throws left!")
		phase("Shop"); refuse(ann, "throw", { what = "rose" }, "late")
	end)
	scene("the seller has twelve sentences, her own effect and golden signs. Nobody sees the effect before the stamp", function()
		local ann, ben = come("Ann"), come("Ben")
		for _, id in { "stars", "gold" } do t.ok(Offers.gift(ann, id)) end
		local item = put(ann)
		yes(ann, "send", { uid = item.uid })
		evening(ann, ben)
		t.equal({ #box[ann].lotMe.lines, box[ben].lotMe.lines }, { 12, nil })
		local all = {}
		for _, text in box[ann].lotMe.lines do t.no(all[text], "twice: " .. text); all[text] = true end
		-- before anybody reads it, the filter of Roblox has seen it
		table.clear(filter.asked); refuse(ben, "line", { n = 1 }, "This is not your item!"); refuse(ann, "line", { n = 13 }, "unknown"); t.equal(filter.asked, {})
		filter.no = true; refuse(ann, "line", { n = 12 }, "Try another one!"); filter.no = nil; filter.broken = true; refuse(ann, "line", { n = 12 }, "Try another one!"); filter.broken = nil
		t.equal(box[ben].lot.line, nil); table.clear(filter.asked)
		yes(ann, "line", { n = 12 }, box[ann].lotMe.lines[12]); t.equal(box[ben].lot.line, box[ann].lotMe.lines[12]); t.equal(filter.asked, { { "Ann", box[ann].lotMe.lines[12] } })
		refuse(ann, "line", { n = 1 }, "again"); t.equal(#filter.asked, 1)
		for _, p in box[ben].lot.people do t.equal(p.gold, p.id == ann.UserId or nil) end
		t.equal(box[ben].lot.fx, nil)
		stamp(); t.equal({ box[ann].lot.fx, box[ben].lot.fx }, { "stars", "stars" })
		stage("inspect", 2); stamp(); t.equal(box[ben].lot.fx, nil, "a thing of the game has no effect")
	end)
	scene("the filter of Roblox needs a moment: a second press does nothing, and a late sentence never lands on the next item", function()
		local function slowly(player, n) -- he asks, and the answer is not there yet
			local w = {}
			filter.slow = true; w.thread = task.spawn(function() w.got = { ask(player, "line", { n = n }) } end); filter.slow = nil
			return w
		end
		local ann, ben = come("Ann"), come("Ben")
		yes(ann, "send", { uid = put(ann).uid }); yes(ben, "send", { uid = put(ben).uid })
		evening(ann, ben)
		local one, two = ann, ben
		if box[ben].lotMe.mine then one, two = ben, ann end
		table.clear(filter.asked)
		local text, w = box[one].lotMe.lines[2], slowly(one, 2)
		t.equal({ w.got, box[two].lot.line }, {}, "nobody reads it before the answer is there"); refuse(one, "line", { n = 3 }, "late"); t.equal(#filter.asked, 1)
		task.spawn(w.thread); t.equal(w.got, { true, text }); t.equal(box[two].lot.line, text)
		stage("inspect", 2); t.ok(box[two].lotMe.mine)
		w = slowly(two, 1); stage("inspect", 3)
		local line = box[one].lot.line
		task.spawn(w.thread); t.equal(w.got, { false, "late" }); t.equal(box[one].lot.line, line)
	end)
	scene("Roblox does not let him trade: he looks and calls, but he does not bid and sends nothing in", function()
		local jon, ann = come("Jon"), come("Ann")
		local item = put(jon)
		refuse(jon, "send", { uid = item.uid }, "Roblox does not let you trade here."); yes(jon, "send", {})
		evening(jon, ann)
		say(jon, "real"); stage("bid")
		refuse(jon, "bid", { price = Auction.run:next(jon.UserId) }, "Roblox does not let you trade here. But your calls count!")
		bid(ann, (Auction.run:next(ann.UserId)))
	end)
	scene("Roblox has not said yet whether she may trade: not now", function()
		local kim, ann = come("Kim"), come("Ann")
		refuse(kim, "send", { uid = put(kim).uid }, "One moment, please! Try again.")
		evening(kim, ann); say(kim, "real"); stage("bid")
		refuse(kim, "bid", { price = Auction.run:next(kim.UserId) }, "One moment, please! Try again.")
	end)

	---------------------------------------------------------------- what a stamp brings. Ann, Ben, Cat and Dan are there with 1,000 coins each, and two computer bidders (1 and 2)
	-- sends = the thing of Ann, house or special = a thing of the game.  says, bids: who does what.  coins: what everybody gets and pays, and what for.
	-- at = who has it afterwards, nil = it is gone.  is = how it is then.  lot = what everybody sees.  done = what the other modules hear
	local FIELDS = { "state", "from", "paid", "sticker", "trophy", "fooled", "claimed" }
	local function outcome(name, o)
		scene(name, function()
			local who, item = {}, nil
			for _, n in { "Ann", "Ben", "Cat", "Dan" } do who[n] = come(n) end
			if o.sends then
				item = put(who.Ann, o.sends)
				yes(who.Ann, "send", { uid = item.uid })
			elseif o.house then
				item = thing(o.house)
				houses = { item }
			end
			local run = evening(who.Ann, who.Ben, who.Cat, who.Dan)
			if o.special then
				stage("inspect", LOT.COUNT)
				item = run.lot.item
				t.equal({ item.id, run.lot.special }, { o.special.id or "boltbot", true })
			end
			t.ok(run.lot.item == item)
			local uid = item.uid
			t.equal({ where(uid) }, { o.sends and "stage" or nil, o.sends and item or nil })
			for n, word in o.says or {} do say(who[n] or n, word) end
			stage("bid")
			for _, q in o.bids or {} do bid(who[q[1]] or q[1], q[2]) end
			mark()
			stamp()
			local new = {} -- [name] = he has sold or bought a real one: it is in his Guidebook now
			for _, text in o.done do
				local what, n = string.match(text, "^(%a+) (%a+)")
				if (what == "sold" or what == "bought") and not item.fake then new[n] = { "New in your Guidebook: " .. Catalog.items[item.id].name .. "!" } end
			end
			for n, p in who do
				local want, sum = o.coins and o.coins[n] or {}, 0
				t.equal(gains[p] or {}, want, "coins of " .. n)
				for _, k in want do sum += k end
				t.equal({ Profiles.get(p).coins, box[p].lotMe.coins }, { 1000 + sum, sum }, "what " .. n .. " sees")
				t.equal({ box[p].lotMe.refund, box[p].lotMe.saves }, o.refund and o.refund[n] and { o.refund[n], AUCTION.refunds - 1 } or {}, "what the game pays back to " .. n)
				t.equal(box[p].toasts, {}, "the screen of the auction tells everything")
				t.equal({ box[p].later, Profiles.get(p).found[item.id] or false }, { new[n] or {}, new[n] ~= nil }, "the Guidebook of " .. n)
			end
			local owner, it = where(uid)
			t.equal(owner, o.at, "who has it")
			if owner then
				local is = { at = it.at, ran = it.ran, tested = it.tested }
				for _, k in FIELDS do is[k] = it[k] end
				local want = { at = "back", ran = game.JobId, tested = o.is.from == "auction" and {} or { weight = true } }
				for k, v in o.is do want[k] = v end
				t.equal(is, want)
				t.equal(box[who[owner]].item and box[who[owner]].item.uid, uid, "he sees it in his back room")
			end
			for k, v in o.lot do t.equal(box[who.Dan].lot[k] or false, v, "lot." .. k) end
			local heard = {}
			for i, q in events do
				t.ok(q[1] == "called" and q[4].uid == uid or q[3].uid == uid, "it is about this thing")
				heard[i] = q[1] .. " " .. q[2].Name .. (q[1] == "called" and " " .. tostring(q[3]) .. " " .. q[5] or q[1] == "fooled" and " " .. q[4] or " " .. q[4] .. " " .. q[5])
			end
			table.sort(heard)
			t.equal(heard, o.done)
			-- and it stays like this
			local before = {}
			for n, p in who do before[n] = Profiles.get(p).coins end
			if run.n < run.of then stage("inspect", run.n + 1) else phase("Shop") end
			for n, p in who do t.equal(Profiles.get(p).coins, before[n]) end
			t.equal(where(uid), o.at)
		end, o.special)
	end
	local MINE = { from = "customer", paid = 70, sticker = "REAL" } -- as she has bought it
	local function hers(o) local out = table.clone(MINE); for k, v in o do out[k] = v end return out end

	outcome("a real one, a player buys it: the game doubles the price for the seller", {
		sends = { claimed = true }, says = { Cat = "fake", Dan = "real" }, bids = { { "Ben", 40 } },
		coins = { Ann = { auction = 80, row = 10 }, Ben = { auction = -40, row = 10 }, Dan = { row = 10 } },
		at = "Ben", is = { state = "real", from = "auction", paid = 40 },
		lot = { truth = "real", busted = false, price = 40, winner = "Ben", fooled = 0, caught = 0, tier = false },
		done = { "bought Ben 40 auction", "called Ben true lot", "called Cat false lot", "called Dan true lot", "sold Ann 40 auction" },
	})
	outcome("a real one, a computer bidder buys it", {
		sends = {}, bids = { { "Ben", 40 }, { 1, 50 } },
		coins = { Ann = { auction = 100, row = 10 }, Ben = { row = 10 } },
		lot = { truth = "real", busted = false, price = 50, fooled = 0, caught = 0 },
		done = { "called Ben true lot", "sold Ann 50 auction" },
	})
	outcome("a real one that nobody wants: it goes back", {
		sends = {}, says = { Cat = "fake", Dan = "real" },
		coins = { Ann = { row = 10 }, Dan = { row = 10 } },
		at = "Ann", is = hers({ state = "real" }),
		lot = { truth = "real", busted = false, price = false, winner = false, fooled = 0 },
		done = { "called Cat false lot", "called Dan true lot" },
	})
	outcome("busted: nobody pays, and it comes back as a trophy", {
		sends = { fake = "Good" }, says = { Cat = "fake", Dan = "fake", [1] = "real", [2] = "real" }, bids = { { "Ben", 40 } },
		coins = { Ann = { row = 10 }, Cat = { row = 10 }, Dan = { row = 10 } },
		at = "Ann", is = hers({ state = "fake", trophy = true, fooled = 0 }),
		lot = { truth = "fake", tier = "Good", busted = true, price = false, winner = false, fooled = 0, caught = 2 },
		done = { "called Ben false lot", "called Cat true lot", "called Dan true lot" },
	})
	outcome("a fake that fooled them, a player buys it: no bonus for the seller, and the game pays the buyer back", {
		sends = { fake = "Good", fooled = 3 }, says = { Cat = "real", Dan = "fake", [1] = "real", [2] = "fake" }, bids = { { "Ben", 40 } },
		coins = { Ann = { auction = 40, row = 10 }, Dan = { row = 10 } }, refund = { Ben = 40 },
		at = "Ben", is = { state = "fake", from = "auction", paid = 0, fooled = 3 + 3 },
		lot = { truth = "fake", busted = false, price = 40, winner = "Ben", fooled = 3, caught = 2 },
		done = { "bought Ben 40 auction", "called Ben false lot", "called Cat false lot", "called Dan true lot", "fooled Ann 3", "sold Ann 40 auction" },
	})
	outcome("a fake that fooled them, a computer bidder buys it: the seller gets the price and the fake", {
		sends = { fake = "Decent" }, says = { Cat = "real" }, bids = { { 1, 40 } },
		coins = { Ann = { auction = 40, row = 10 } },
		at = "Ann", is = hers({ state = "fake", trophy = true, fooled = 2 }),
		lot = { truth = "fake", busted = false, price = 40, fooled = 2, caught = 0 },
		done = { "called Cat false lot", "fooled Ann 2", "sold Ann 40 auction" },
	})
	outcome("a fake that fooled them, and nobody wants it", {
		sends = { fake = "Good" }, says = { Cat = "real", Dan = "real" },
		coins = { Ann = { row = 10 } },
		at = "Ann", is = hers({ state = "fake", trophy = true, fooled = 2 }),
		lot = { truth = "fake", busted = false, price = false, fooled = 2, caught = 0 },
		done = { "called Cat false lot", "called Dan false lot", "fooled Ann 2" },
	})
	outcome("the players do not agree: the computer bidders decide", {
		sends = { fake = "Good" }, says = { Cat = "real", Dan = "fake", [1] = "fake" },
		coins = { Ann = { row = 10 }, Dan = { row = 10 } },
		at = "Ann", is = hers({ state = "fake", trophy = true, fooled = 0 }),
		lot = { busted = true, fooled = 0, caught = 2 },
		done = { "called Cat false lot", "called Dan true lot" },
	})
	outcome("still a tie: it has fooled them", {
		sends = { fake = "Good" }, says = { Cat = "real", Dan = "fake", [1] = "fake", [2] = "real" }, bids = {},
		coins = { Ann = { row = 10 }, Dan = { row = 10 } },
		at = "Ann", is = hers({ state = "fake", trophy = true, fooled = 2 }),
		lot = { busted = false, fooled = 2, caught = 2, price = false },
		done = { "called Cat false lot", "called Dan true lot", "fooled Ann 2" },
	})
	outcome("nobody says anything: that is a tie too", {
		sends = { fake = "Lazy" }, coins = { Ann = { row = 10 } },
		at = "Ann", is = hers({ state = "fake", trophy = true, fooled = 0 }),
		lot = { busted = false, fooled = 0, caught = 0, price = false }, done = {},
	})
	outcome("a Factory Error counts as real, and is paid like a normal one", {
		sends = { odd = "count" }, says = { Cat = "fake" }, bids = { { "Ben", 50 }, { 1, 65 }, { "Ben", 85 }, { 1, 110 }, { "Ben", 120 } },
		coins = { Ann = { auction = 130, row = 10 }, Ben = { auction = -120, row = 10 } },
		at = "Ben", is = { state = "odd", from = "auction", paid = 120 },
		lot = { truth = "odd", busted = false, price = 120, fooled = 0, caught = 0 },
		done = { "bought Ben 120 auction", "called Ben true lot", "called Cat false lot", "sold Ann 120 auction" },
	})
	outcome("a Factory Error that nobody wants comes back, and now she knows it", {
		sends = { odd = "color" }, coins = { Ann = { row = 10 } },
		at = "Ann", is = hers({ state = "odd" }), lot = { truth = "odd", price = false }, done = {},
	})
	outcome("a real thing of the game", {
		house = {}, says = { Ann = "real", Cat = "fake" }, bids = { { "Ben", 25 } },
		coins = { Ann = { row = 10 }, Ben = { auction = -25, row = 10 } },
		at = "Ben", is = { state = "real", from = "auction", paid = 25 },
		lot = { truth = "real", price = 25, winner = "Ben", seller = false, sellerId = false },
		done = { "bought Ben 25 auction", "called Ann true lot", "called Ben true lot", "called Cat false lot" },
	})
	outcome("a real thing of the game, and a computer bidder buys it", {
		house = {}, bids = { { 2, 25 } }, lot = { truth = "real", price = 25 }, done = {},
	})
	outcome("a real thing of the game that nobody wants", {
		house = {}, says = { Ann = "real" }, coins = { Ann = { row = 10 } }, lot = { truth = "real", price = false }, done = { "called Ann true lot" },
	})
	outcome("a fake of the game, busted: here the computer bidders count too", {
		house = { fake = "Good" }, says = { Ann = "real", Cat = "fake", [1] = "fake", [2] = "fake" }, bids = { { "Ben", 40 } },
		coins = { Cat = { row = 10 } },
		lot = { truth = "fake", busted = true, price = false, fooled = 0, caught = 3 },
		done = { "called Ann false lot", "called Ben false lot", "called Cat true lot" },
	})
	outcome("a fake of the game that fooled them: the buyer gets at most 300 back", {
		house = { fake = "Good", id = "aibark" }, says = { Cat = "fake" }, bids = { { "Ben", 200 }, { 1, 260 }, { "Ben", 340 } },
		coins = { Ben = { auction = -40 }, Cat = { row = 10 } }, refund = { Ben = 300 },
		at = "Ben", is = { state = "fake", from = "auction", paid = 40, fooled = 2 },
		lot = { truth = "fake", busted = false, price = 340, winner = "Ben", fooled = 2, caught = 1 },
		done = { "bought Ben 340 auction", "called Ben false lot", "called Cat true lot" },
	})
	outcome("a fake of the game for a computer bidder is gone", {
		house = { fake = "Good" }, bids = { { 1, 40 } }, lot = { truth = "fake", busted = false, price = 40, fooled = 1 }, done = {},
	})
	outcome("the last thing of the evening is the special one: twice as many Eye Points for a right call", {
		special = { id = "grimjaw" }, says = { Ann = "real", Cat = "fake" }, bids = { { "Ben", 375 } },
		coins = { Ann = { row = 10 }, Ben = { auction = -375, row = 10 } },
		at = "Ben", is = { state = "real", from = "auction", paid = 375 },
		lot = { truth = "real", special = true, level = "Epic", price = 375 },
		done = { "bought Ben 375 auction", "called Ann true special", "called Ben true special", "called Cat false special" },
	})
	outcome("the special one is a fake", {
		special = { id = "grimjaw", fake = "Perfect" }, says = { Cat = "fake" }, bids = { { "Ben", 500 } },
		coins = { Ben = { auction = -200 }, Cat = { row = 10 } }, refund = { Ben = 300 },
		at = "Ben", is = { state = "fake", from = "auction", paid = 200, fooled = 1 },
		lot = { truth = "fake", tier = "Perfect", special = true, busted = false, price = 500, fooled = 1, caught = 1 },
		done = { "bought Ben 500 auction", "called Ben false special", "called Cat true special" },
	})
	outcome("the special one, and nobody wants it", { special = { id = "grimjaw" }, lot = { truth = "real", special = true, price = false }, done = {} })

	---------------------------------------------------------------- the doubled price and the refund
	scene("the game doubles the price up to 1.3 x what the thing looks worth, and only for things of a customer or a stall", function()
		local WORN = { kind = "scratched", k = 0.8, seed = 1 }
		for i, q in {
			{ {}, { 40 }, 80 }, { { from = "stall" }, { 40 }, 80 }, { { from = "auction" }, { 40 }, 40 }, { { from = "gift" }, { 40 }, 40 }, { { bonus = true }, { 40 }, 40 },
			{ {}, { 50, 65 }, 130 }, { {}, { 50, 65, 85, 110 }, 130 }, { {}, { 50, 65, 85, 110, 145 }, 145 },
			{ { wear = WORN }, { 50 }, 100 }, { { wear = WORN }, { 50, 65 }, 105 }, { { wear = WORN }, { 50, 65, 85, 110 }, 110 }, -- 1.3 x 80 is 104, as a price 105
			{ { fake = "Good" }, { 50 }, 50 }, { { id = "aibark" }, { 200, 260, 340 }, 520 },
		} do
			fresh()
			local ann = come("Ann")
			local item = put(ann, q[1])
			yes(ann, "send", { uid = item.uid })
			evening(ann)
			stage("bid")
			for n, price in q[2] do bid(n % 2 + 1, price) end
			mark()
			stamp()
			t.equal(gains[ann], { auction = q[3], row = 10 }, "case " .. i)
		end
	end)
	scene("the game pays back the first three fakes, then no more", function()
		local ann = come("Ann", 5000)
		for i = 1, 4 do houses[i] = thing({ fake = "Good" }) end
		evening(ann)
		for n = 1, 4 do
			stage("bid", n)
			bid(ann, 50)
			mark()
			stamp()
			t.equal(gains[ann] or {}, n <= 3 and {} or { auction = -50 }, n .. ". fake")
			t.equal({ box[ann].lotMe.coins, box[ann].lotMe.refund, Profiles.get(ann).refunds }, { n <= 3 and 0 or -50, n <= 3 and 50 or nil, math.min(n, 3) })
			t.equal(box[ann].lotMe.saves, n <= 3 and 3 - n or nil, "so often it will still help her")
			t.equal(box[ann].lotMe.purse, 2500 - 50 * n, "his purse for tonight counts the whole price")
		end
	end)

	---------------------------------------------------------------- the first own fake on the stage
	local function newcomer(name, coins) return come(name, coins, { first = Profiles.new().first }) end -- he has never brought a fake
	local function sends(player, o) local item = put(player, o); yes(player, "send", { uid = item.uid }) return item end
	local function heard() for _, q in events do if q[1] == "fooled" then return q[4] end end return nil end -- what Boards and Progress hear of it
	scene("she is alone with the computer, and it is her first own fake: all of them believe it, and nobody writes about it", function()
		quiet = false
		local ann = newcomer("Ann")
		local item = sends(ann, { fake = "Lazy" }) -- nearly nobody would fall for this one
		local run = evening(ann)
		t.equal({ run.lot.bots, box[ann].lotMe.easy }, { "real" }, "it tells her nothing before the stamp")
		stage("bid"); t.equal({ Profiles.get(ann).first.believed, box[ann].me.first.believed }, { false, false })
		go(LOT.BID / 2) -- time for the computer to bid
		mark(); box[ann].me.first = nil -- it has to come anew with the stamp
		stamp()
		local lot = box[ann].lot
		t.equal({ lot.fooled, lot.caught, lot.busted, lot.callers, item.fooled }, { AUCTION.bidders - 1, 0, false, AUCTION.bidders - 1, AUCTION.bidders - 1 }); t.ok(lot.price, "and somebody buys it")
		t.equal({ box[ann].lotMe.easy, Bus.helloFor(ann).lotMe.easy }, { true, true })
		t.equal({ Profiles.get(ann).first.believed, box[ann].me.first.believed }, { true, true })
		t.equal(heard(), nil); t.equal(gains[ann], { row = 10, auction = lot.price }, "coins as always")
		-- the next one has to be good enough by itself
		phase("Shop"); quiet = true
		sends(ann, { fake = "Good" }); run = evening(ann)
		t.equal({ run.lot.bots, run.lot.easy }, {})
		say(1, "real"); mark(); stamp()
		t.equal({ box[ann].lotMe.easy, heard() }, { nil, 1 })
	end)
	scene("when they go easy on her, and when not", function()
		for _, q in {
			{ "a Common one", { fake = "Good" }, easy = true, believed = true },
			{ "a Rare one", { id = "aibark", fake = "Perfect" }, easy = true, believed = true },
			{ "an Epic one is too dear for that", { id = "grimjaw", fake = "Good" }, believed = true, hears = 1 },
			{ "somebody else takes part", { fake = "Good" }, ben = true, believed = true, hears = 1 },
			{ "she had one already", { fake = "Good" }, old = true, believed = true, hears = 1 },
			{ "a real one", {}, believed = false },
			{ "a Factory Error is real too", { odd = "count" }, believed = false },
		} do
			fresh()
			local ann = (q.old and come or newcomer)("Ann", 5000)
			local ben = q.ben and come("Ben") or nil
			sends(ann, q[2])
			local run = evening(ann, ben)
			t.equal({ run.lot.easy, run.lot.bots }, q.easy and { true, "real" } or {}, q[1])
			say(1, "real"); mark(); stamp()
			t.equal({ box[ann].lotMe.easy, Profiles.get(ann).first.believed, heard() }, { q.easy, q.believed, q.hears }, q[1])
			if ben then t.equal(box[ben].lotMe.easy, nil) end
		end
	end)
	scene("somebody comes while she shows her first fake: his call counts as always", function()
		for _, word in { "fake", "real" } do
			fresh()
			local ann, ben = newcomer("Ann"), come("Ben")
			local item = sends(ann, { fake = "Good" })
			local run = evening(ann)
			yes(ben, "stand"); step()
			t.equal(run.lot.easy, true)
			say(1, "real"); say(2, "real"); say(ben, word); mark(); stamp()
			t.equal({ box[ben].lot.busted, item.trophy, item.fooled }, word == "fake" and { true, true, 0 } or { false, true, 3 })
			t.equal({ box[ann].lotMe.easy, box[ben].lotMe.easy, heard(), Profiles.get(ann).first.believed }, { true, nil, nil, true })
		end
	end)
	scene("she leaves before the stamp, or the highest bidder does: the next one is still her first", function()
		local ann = newcomer("Ann")
		local item = sends(ann, { fake = "Good" })
		evening(ann); stage("bid"); say(1, "real")
		quit(ann); go(1); ann = back(ann)
		t.equal({ where(item.uid) }, { "Ann", item.uid and Stock.get(ann, item.uid) }); t.equal(Profiles.get(ann).first.believed, false)
		phase("Shop")
		sends(ann, { fake = "Good" }); local run = evening(ann); t.equal(run.lot.easy, true)
		local ben = come("Ben"); yes(ben, "stand"); step(); stage("bid"); bid(ben, 40); quit(ben)
		t.equal({ run.lot.result.ran, box[ann].lotMe.easy, Profiles.get(ann).first.believed }, { "bidder", nil, false })
		phase("Shop"); sends(ann, { fake = "Good" }); t.equal(evening(ann).lot.easy, true)
	end)

	---------------------------------------------------------------- a sale between two players when the store has a bad day
	local function noSaves(_, key) if string.find(key, "User_") then return "no answer" end end
	local function sale(o, before) -- Ann sells to Ben for 40, right after the stamp -> ann, ben, the thing as she had it
		local ann, ben = come("Ann"), come("Ben")
		local item = put(ann, o)
		yes(ann, "send", { uid = item.uid })
		evening(ann, ben)
		stage("bid")
		bid(ben, 40)
		stage("reveal")
		mark()
		Store.trouble = before
		stamp()
		return ann, ben, item
	end
	scene("the saved games cannot be written: no sale. The doubled price is not used up", function()
		local ann, ben, item = sale({}, noSaves)
		t.equal({ gains[ann], gains[ben], events }, { { row = 10 }, { row = 10 }, { { "called", ben, true, item, "lot" } } })
		t.ok(where(item.uid) == "Ann")
		t.equal({ item.state, item.from, item.paid, item.sticker, item.trophy }, { "real", "customer", 70, "REAL" })
		t.equal(box[ann].toasts, { "The sale did not work. Your Boltbot is in your back room." })
		t.equal(box[ben].toasts, { "The sale did not work. You keep your coins!" })
		Store.trouble = nil
		phase("Shop")
		item.ran = "another server" -- tomorrow she is on another one and tries again
		yes(ann, "send", { uid = item.uid })
		evening(ann)
		stage("bid")
		bid(1, 40)
		mark()
		stamp()
		t.equal(gains[ann], { auction = 80, row = 10 })
	end)
	scene("the same with a fake: it is not a trophy, and the refund is not used up", function()
		local ann, ben, item = sale({ fake = "Good" }, noSaves)
		t.equal({ gains[ann], gains[ben], Profiles.get(ben).refunds }, { { row = 10 }, nil, 0 })
		t.ok(where(item.uid) == "Ann")
		t.equal({ item.state, item.trophy, item.fooled }, { "fake", nil, 1 })
	end)
	scene("the record comes late: until then nothing moves, and the show goes on", function()
		local ann, ben, item = sale({}, function(_, key) if not string.find(key, "User_") then sleep(20) end end)
		t.equal({ gains[ann], gains[ben], #events }, { { row = 10 }, { row = 10 }, 1 })
		t.equal({ Stock.all(ben), Stock.coins(ben), where(item.uid) }, { 1010, 970, "stage", item })
		stage("inspect", 2)
		go(3)
		t.equal(gains[ben], { row = 10 })
		go(20)
		t.equal({ gains[ann], gains[ben] }, { { auction = 80, row = 10 }, { auction = -40, row = 10 } })
		local owner, new = where(item.uid)
		t.equal({ owner, new.from, new.paid, new.bonus }, { "Ben", "auction", 40, true })
		t.equal({ events[2][1], events[2][2], events[2][4], events[2][5] }, { "sold", ann, 40, "auction" })
		t.equal({ events[3][1], events[3][2], events[3][4], events[3][5] }, { "bought", ben, 40, "auction" })
		t.ok(events[3][3] == new, "who hears of it gets the thing that lies in his back room")
	end)
	scene("as long as a sale is open she can send in nothing new", function()
		local ann, ben, item = sale({}, function(_, key) if not string.find(key, "User_") then sleep(300) end end)
		local other = put(ann)
		phase("Shop")
		refuse(ann, "send", { uid = other.uid }, OPEN)
		refuse(ann, "send", {}, OPEN)
		t.equal({ Stock.all(ben), Stock.coins(ben) }, { 1010, 970 })
		phase("Bell"); phase("Shop")
		yes(ann, "send", { uid = other.uid })
		t.equal(where(item.uid), "Ben")
	end)
	scene("a thing stands on the stage of a server only once, whoever has it now", function()
		local ann, ben, item = sale({})
		houses = { thing() }
		local new = houses[1]
		stage("bid", 2)
		bid(ann, 40)
		phase("Shop")
		t.equal({ where(item.uid), where(new.uid) }, { "Ben", "Ann", (select(2, where(new.uid))) })
		refuse(ben, "send", { uid = item.uid }, STAGE)
		refuse(ann, "send", { uid = new.uid }, STAGE)
	end)

	---------------------------------------------------------------- somebody leaves the server in the middle. Ann sells, Ben has the highest bid, Cat has only called
	for _, when in { "inspect", "bid", "reveal", "after the stamp" } do
		for _, people in { { "Ann" }, { "Ben" }, { "Cat" }, { "Ann", "Ben" }, { "Ben", "Ann" }, { "Ann", "Ben", "Cat" } } do
			if when == "inspect" and people[1] == "Ben" then continue end -- nobody has a bid there
			scene(table.concat(people, " and ") .. " leave: " .. when, function()
				local who = { Ann = come("Ann"), Ben = come("Ben"), Cat = come("Cat"), Dan = come("Dan") }
				local uid = put(who.Ann).uid
				yes(who.Ann, "send", { uid = uid })
				local run = evening(who.Ann, who.Ben, who.Cat, who.Dan)
				say(who.Cat, "fake")
				if when ~= "inspect" then
					stage("bid")
					bid(who.Ben, 40)
				end
				if when == "reveal" then stage("reveal") elseif when == "after the stamp" then stamp() end
				mark()
				for _, n in people do quit(who[n]) end
				step()
				if when == "inspect" and people[1] == "Cat" then stage("bid"); bid(who.Ben, 40) end
				local ran = when ~= "after the stamp" and (people[1] == "Ann" and "seller" or people[1] == "Ben" and "bidder") or nil
				local lot = box[who.Dan].lot
				t.equal(lot.ran, ran)
				if ran then
					t.equal({ lot.stage, lot.truth, box[who.Dan].lotMe.coins }, { "reveal" })
					t.near(run.ends - now, LOT.REVEAL - LOT.STAMP, 0.21)
				end
				stage("inspect", 2)
				phase("Shop")
				for n, p in who do if not Profiles.get(p) then who[n] = back(p) end end
				local sold = not ran
				t.equal(where(uid), sold and "Ben" or "Ann")
				local item = Stock.get(who[sold and "Ben" or "Ann"], uid)
				t.equal({ item.state, item.from, item.at }, { sold and "real" or nil, sold and "auction" or "customer", "back" })
				t.equal(item.ran, ran ~= "bidder" and game.JobId or nil, "only when nobody has seen the truth he may send it in again")
				if ran and table.find(people, "Ann") then t.equal(box[who.Ann].news, { { text = "Your Boltbot got no stamp. It is in your back room.", kind = "info", icon = "hammer" } }, "she reads it when she comes again, also when the highest bidder went a moment before her") end
				local row = sold and 10 or 0
				t.equal({ Stock.coins(who.Ann), Stock.coins(who.Ben), Stock.coins(who.Cat), Stock.coins(who.Dan) }, { 1000 + (sold and 80 or 0) + row, 1000 - (sold and 40 or 0) + row, 1000, 1000 })
			end)
		end
	end
	scene("who has called and gone still counts", function()
		local ann, ben, cat, dan = come("Ann"), come("Ben"), come("Cat"), come("Dan")
		yes(ann, "send", { uid = put(ann, { fake = "Good" }).uid })
		evening(ann, ben, cat, dan)
		say(cat, "fake"); say(dan, "fake")
		stage("bid")
		bid(ben, 40)
		quit(cat)
		t.equal(stamp().busted, true, "two against one")
		t.equal({ Profiles.get(dan).coins, saved(cat).coins }, { 1010, 1000 }, "but only who is here gets coins")
	end)
	scene("the thing of somebody who has gone is not taken, and the sign forgets him", function()
		local ann, ben = come("Ann"), come("Ben")
		local a, b = put(ann), put(ben)
		yes(ann, "send", { uid = a.uid }); yes(ben, "send", { uid = b.uid })
		phase("Bell")
		yes(ann, "stand"); yes(ben, "stand")
		quit(ann)
		t.equal(board(), { "Ben" })
		phase("Auction"); step()
		t.ok(Auction.run.lot.item == b)
		for _, p in Auction.run.people do t.ok(p.id ~= ann.UserId, "she does not stand there either") end
		stage("inspect", 2)
		t.equal(Auction.run.lot.seller, nil)
		ann = back(ann)
		t.equal(Stock.get(ann, a.uid).at, "back")
	end)

	---------------------------------------------------------------- somebody only goes away from the stage
	for _, q in {
		{ "sold", {}, { "Ben" }, "Your Boltbot was sold for $80!", "You bought Boltbot for $40!" },
		{ "a fake is sold", { fake = "Good" }, { "Ben" }, "Your Boltbot was sold for $40!", "You bought Boltbot for $40. It is a FAKE!" },
		{ "busted", { fake = "Good" }, { "Ben" }, "Busted! Your Boltbot is a trophy now.", nil, true },
		{ "no bid", {}, {}, "Nobody bought your Boltbot. It is in your back room.", nil },
	} do
		scene("who leaves the stage still sells and buys, and hears of it: " .. q[1], function()
			local ann, ben, cat, dan = come("Ann"), come("Ben"), come("Cat"), come("Dan")
			yes(ann, "send", { uid = put(ann, q[2]).uid })
			evening(ann, ben, cat, dan)
			if q[6] then say(cat, "fake"); say(dan, "fake") end
			yes(ann, "leave")
			stage("bid")
			for _ in q[3] do bid(ben, 40) end
			yes(ben, "leave")
			mark()
			stamp()
			t.equal({ box[ann].toasts, box[ben].toasts, box[cat].toasts }, { { q[4] }, { q[5] }, {} })
			local new = q[1] == "sold" and { "New in your Guidebook: Boltbot!" } or {}
			t.equal({ box[ann].later, box[ben].later, box[cat].later }, { new, new, {} })
			t.equal({ box[ann].lotMe, box[ben].lotMe }, { false, false })
		end)
	end
	scene("she has left the stage, and then the highest bidder leaves the server", function()
		local ann, ben, cat = come("Ann"), come("Ben"), come("Cat")
		local item = put(ann)
		yes(ann, "send", { uid = item.uid })
		evening(ann, ben, cat)
		yes(ann, "leave")
		stage("bid")
		bid(ben, 40)
		mark()
		quit(ben)
		t.equal(box[ann].toasts, { "The highest bidder has left. Your Boltbot is in your back room." })
		t.equal({ where(item.uid) }, { "Ann", item })
		phase("Shop"); yes(ann, "send", { uid = item.uid })
	end)

	---------------------------------------------------------------- whose turn it is
	scene("who was left out most often comes first. Who had no turn goes first next time, but only if he was there", function()
		local people, uids = {}, {}
		for i, q in { { "Ann", 0 }, { "Ben", 1 }, { "Cat", 3 }, { "Dan", 2 }, { "Eve", 5 }, { "Fay", 0 }, { "Gus", 4 } } do
			local p = come(q[1], nil, { waited = q[2] })
			local item = put(p)
			people[q[1]], uids[q[1]] = p, item.uid
			yes(p, "send", { uid = item.uid })
		end
		t.equal(board(), { "Eve", "Gus", "Cat", "Dan" })
		phase("Bell")
		for name, p in people do if name ~= "Eve" and name ~= "Fay" then yes(p, "stand") end end -- Eve never comes
		phase("Auction"); step()
		local order = {}
		for n = 1, 4 do
			stage("inspect", n)
			order[n] = Auction.run.lot.sellerName
			if n == 1 then yes(people.Dan, "leave") end -- he goes away before his turn
		end
		t.equal(order, { "Gus", "Cat", "Ben", "Ann" })
		stage("inspect", 5)
		yes(people.Fay, "leave") -- never was there
		mark()
		phase("Shop")
		local waited = {}
		for name, p in people do waited[name] = Profiles.get(p).waited end
		t.equal(waited, { Ann = 0, Ben = 0, Cat = 0, Gus = 0, Dan = 3, Eve = 5, Fay = 0 })
		for name, p in people do t.equal(Stock.get(p, uids[name]).at, "back", name) end
		t.equal(box[people.Dan].toasts, { "Your Boltbot had no turn. Send it again, then you go first!" })
		t.equal(box[people.Fay].toasts, { "Your Boltbot is back. Come to the stage when the bell rings!" })
		t.equal(board(), {})
	end)
	t.test("two who have waited equally long: chance decides, not who was faster. The sign shows it, and sending in again does not help", function()
		local first, again = 0, 0
		for _ = 1, 40 do
			fresh()
			local ann, ben = come("Ann"), come("Ben")
			local a, b = put(ann), put(ben)
			yes(ann, "send", { uid = a.uid }); yes(ben, "send", { uid = b.uid })
			local before = board()
			for _ = 1, 5 do yes(ann, "send", {}); yes(ann, "send", { uid = a.uid }) end
			if board()[1] ~= before[1] then again += 1 end
			evening(ann, ben)
			t.equal(Auction.run.lot.sellerName, before[1], "the sign was right")
			if before[1] == "Ann" then first += 1 end
		end
		t.ok(first > 8 and first < 32, "Ann was faster 40 times and first " .. first .. " times")
		t.equal(again, 0, "nobody can try until he is the first")
	end)
	scene("chance decides every day anew", function()
		local ann, ben = come("Ann"), come("Ben")
		local first = { Ann = 0, Ben = 0 }
		for _ = 1, 16 do
			yes(ann, "send", { uid = put(ann).uid }); yes(ben, "send", { uid = put(ben).uid })
			evening(ann, ben)
			first[Auction.run.lot.sellerName] += 1
			stage("inspect", 3) -- both have had their turn
			phase("Shop")
			t.equal({ Profiles.get(ann).waited, Profiles.get(ben).waited }, { 0, 0 })
		end
		t.ok(first.Ann > 0 and first.Ben > 0, "always the same one is first")
	end)
	scene("five things, four turns: one goes back", function()
		local people = {}
		for i, name in { "Ann", "Ben", "Cat", "Dan", "Eve" } do
			people[i] = come(name)
			yes(people[i], "send", { uid = put(people[i]).uid })
		end
		evening(table.unpack(people))
		phase("Shop")
		local left = 0
		for _, p in people do left += Profiles.get(p).waited end
		t.equal(left, 1)
	end)

	---------------------------------------------------------------- bids
	scene("two bids in the same moment: the first one has it", function()
		local ann, ben, cat = come("Ann"), come("Ben"), come("Cat")
		evening(ann, ben, cat)
		houses = {}
		stage("bid")
		local small, big = Auction.run:next(ann.UserId)
		bid(ann, big)
		refuse(ben, "bid", { price = big }, "late")
		refuse(ben, "bid", { price = small }, "late")
		small, big = Auction.run:next(ben.UserId)
		bid(ben, small)
		t.equal({ Stock.held(ann, "auction"), Stock.held(ben, "auction") }, { nil, small })
		refuse(ann, "bid", { price = small }, "late")
	end)
	scene("bids that do not count change nothing", function()
		local ann, ben, cat, dan, eve = come("Ann"), come("Ben"), come("Cat", 90), come("Dan", 85), come("Eve", 199)
		yes(ann, "send", { uid = put(ann).uid })
		houses = { thing({ id = "aibark" }) }
		evening(ann, ben, cat, dan)
		refuse(ben, "bid", { price = 40 }, "late")
		stage("bid")
		for _, price in { 0, 1, 24, 51, 200, 201 } do refuse(ben, "bid", { price = price }, "late") end
		refuse(ben, "bid", { price = 1001 }, POOR)
		refuse(ben, "bid", { price = 501 }, "late")
		for _, price in { -40, 40.5, 0 / 0, math.huge, "40", {} } do refuse(ben, "bid", { price = price }, "bad data") end
		refuse(ben, "bid", {}, "bad data")
		refuse(ann, "bid", { price = 40 }, OWN)
		refuse(cat, "bid", { price = 50 }, PURSE)
		refuse(eve, "bid", { price = 40 }, "late") -- she does not stand at the stage
		bid(ben, 40)
		refuse(ben, "bid", { price = 44 }, TOP)
		refuse(dan, "bid", { price = 90 }, POOR)
		refuse(ben, "call", { fake = true }, TOP)
		yes(ben, "call", { fake = false }, "real")
		yes(dan, "skip")
		refuse(dan, "bid", { price = 44 }, "You are out for this item!")
		stage("reveal")
		refuse(cat, "bid", { price = 44 }, "late")
		stamp()
		refuse(ben, "bid", { price = 44 }, "late")
		stage("bid", 2)
		refuse(ben, "bid", { price = 103 }, "late") -- between two prices that people see
		refuse(ben, "bid", { price = 480 }, "late")
		bid(ben, 200)
	end)
	scene("the purse is for the whole evening, and nobody can go higher than twice the normal price", function()
		local ann = come("Ann", 500)
		for i = 1, 4 do houses[i] = thing() end
		evening(ann)
		stage("bid")
		for i, price in { 50, 65, 85, 110, 145, 190 } do bid(i % 2 == 1 and 1 or ann, price) end
		bid(1, 200)
		refuse(ann, "bid", { price = 220 }, "late")
		t.equal({ box[ann].lot.small, box[ann].lot.big, box[ann].lot.top }, { nil, nil, 200 })
		stage("bid", 2)
		for i, price in { 50, 65, 85, 110, 145, 190 } do bid(i % 2 == 1 and 1 or ann, price) end
		stage("bid", 3)
		t.equal(box[ann].lotMe.purse, 60)
		bid(1, 50)
		refuse(ann, "bid", { price = 65 }, PURSE)
		bid(ann, 60)
		stage("inspect", 4)
		t.equal({ box[ann].lotMe.purse, Profiles.get(ann).coins }, { 0, 500 - 190 - 60 + 10 + 20 + 40 })
	end)
	for _, whose in { "hers", "a thing of the game" } do
		scene("he has spent all his other coins before the stamp, the held ones are enough: " .. whose, function()
			local ann, ben = come("Ann"), come("Ben", 100)
			put(ben) -- or the market would give him something
			if whose == "hers" then yes(ann, "send", { uid = put(ann).uid }) else houses = { thing() } end
			evening(ann, ben)
			local uid = Auction.run.lot.item.uid
			stage("bid")
			bid(ben, 50)
			t.ok(Stock.pay(ben, 50, "snack"))
			mark()
			stamp()
			t.equal({ where(uid), Profiles.get(ben).coins, Stock.coins(ben) }, { "Ben", 10, 10 })
			t.equal(gains[ben], { auction = -50, row = 10 })
		end)
	end
	scene("the coins of the highest bid cannot be spent, and coins that are spent cannot be bid", function()
		local ann = come("Ann", 500)
		houses = { thing({ id = "aibark" }), thing({ id = "aibark" }) }
		evening(ann)
		stage("bid")
		bid(ann, 200)
		refuse(ann, "tool", { id = "book" }, "Some of your coins are busy. Try again in a moment!")
		bid(1, 260)
		yes(ann, "tool", { id = "book" })
		stage("bid", 2)
		refuse(ann, "bid", { price = 200 }, POOR) -- her purse is still 250
	end)

	---------------------------------------------------------------- the whole evening
	scene("right calls in a row bring more and more. A wrong or a missing one starts again, the own thing counts too", function()
		local ann, ben, cat = come("Ann"), come("Ben"), come("Cat")
		yes(ann, "send", { uid = put(ann).uid })
		houses = { thing({ fake = "Good" }), thing(), thing({ fake = "Lazy" }) }
		evening(ann, ben)
		local truth = { "real", "fake", "real", "fake", "real" }
		local says = { [ann] = { nil, "fake", "real", "fake", "real" }, [ben] = { "real", "fake", "fake", "fake" }, [cat] = { nil, nil, "real", "fake", "real" } } -- Ben: wrong in lot 3, nothing in lot 5
		for n = 1, LOT.COUNT do
			stage("inspect", n)
			if n == 3 then yes(cat, "stand") end
			t.equal(box[ann].lotMe.next, ROW[n])
			for p, list in says do if list[n] then say(p, list[n]) end end
			stamp()
			for p, list in says do if box[p].lotMe then t.equal(box[p].lotMe.right, if list[n] then list[n] == truth[n] else nil, p.Name .. " in lot " .. n) end end
		end
		t.equal({ gains[ann], gains[ben], gains[cat] }, { { row = 10 + 20 + 40 + 80 + 150 }, { row = 10 + 20 + 0 + 10 + 0 }, { row = 10 + 20 + 40 } })
		local EYE = Config.EYE
		t.equal({ Profiles.get(ann).eye - 5000, Profiles.get(ben).eye - 5000, Profiles.get(cat).eye - 5000 }, { 3 * EYE.call + EYE.special, 3 * EYE.call, 2 * EYE.call + EYE.special }, "Eye Points: not for the own thing")
	end, {})
	scene("everybody who took part gets the results, and with the new day the show is gone", function()
		local ann, ben, cat, dan = come("Ann"), come("Ben"), come("Cat"), come("Dan")
		yes(ann, "send", { uid = put(ann, { fake = "Good" }).uid })
		houses = { thing(), thing({ id = "aibark" }) }
		evening(ann, ben, cat)
		say(cat, "real"); say(1, "real")
		stage("bid"); bid(ben, 40)
		stage("inspect", 2); say(cat, "real")
		stage("bid"); bid(ben, 45)
		stage("bid", 3); bid(ann, 200); say(cat, "real")
		yes(cat, "leave")
		phase("Results")
		local want = { day = Clock.day, eyes = { name = "Cat", by = cat.UserId, n = 2 }, bluff = { name = "Ann", by = ann.UserId, id = "boltbot", n = 3 }, bargain = { name = "Ben", by = ben.UserId, id = "boltbot", price = 45, worth = 100 } }
		for _, p in { ann, ben, cat } do t.equal({ box[p].results, box[p].count.results }, { want, 1 }, p.Name) end
		t.equal({ box[dan].results, box[dan].lotMe }, {}, "he has only watched")
		t.equal(box[dan].lot.stage, "over")
		phase("Shop")
		for _, p in { ann, ben, cat, dan } do t.equal({ box[p].lot, box[p].lotMe or false }, { false, false }) end
		t.equal({ Auction.run, Auction.busy() }, { nil, false })
		local hello = Bus.helloFor(dan)
		t.equal({ hello.lot, hello.lotMe }, {})
	end)
	scene("when all of them are ready the show goes on earlier, but everybody has time to see the result", function()
		local ann, ben = come("Ann"), come("Ben")
		evening(ann, ben)
		refuse(ann, "skip", {}, "Say REAL or FAKE first!")
		say(ann, "fake"); say(ben, "fake")
		yes(ann, "skip"); step()
		t.equal(Auction.run.stage, "inspect")
		yes(ben, "skip"); step()
		t.equal(Auction.run.stage, "bid")
		yes(ann, "skip"); yes(ben, "skip"); step()
		t.equal({ Auction.run.stage, Auction.run.lot.result }, { "reveal" })
		yes(ann, "skip"); yes(ben, "skip"); go(LOT.STAMP - 0.4)
		t.equal(Auction.run.lot.result, nil, "the stamp falls when it falls")
		go(0.6)
		t.ok(Auction.run.lot.result)
		yes(ann, "skip"); yes(ben, "skip"); go(1.4)
		t.equal(Auction.run.n, 1)
		go(1)
		t.equal({ Auction.run.n, Auction.run.stage }, { 2, "inspect" })
	end)
	scene("the stage lights up when the big stamp has come down, and not before", function()
		local ann = come("Ann")
		houses = { thing({ fake = "Good" }), thing() }
		evening(ann)
		stage("reveal")
		local told, lit
		for i = 1, 5 * LOT.REVEAL do
			step()
			if Auction.run.n > 1 then break end
			told = told or box[ann].lot.truth and i
			lit = lit or workspace:GetAttribute("Reveal") and i
			if lit then t.equal(workspace:GetAttribute("Reveal"), "FAKE") end
		end
		t.near((lit - told) * 0.2, LOT.FALL, 0.2)
		stage("inspect", 2)
		t.equal(workspace:GetAttribute("Reveal"), nil)
		stage("reveal"); stamp(); go(1)
		t.equal(workspace:GetAttribute("Reveal"), "REAL")
	end)
	scene("the special thing: everybody knows its level all day, and it is another one every day", function()
		local ann, last, made, out = come("Ann"), {}, nil, nil -- out = what Forge must not take
		local always = Forge.special
		function Forge.special(rng, taken)
			made, out = always(rng, taken), table.clone(taken)
			return made
		end
		for day = 1, 12 do
			phase("Bell"); phase("Shop")
			t.equal(workspace:GetAttribute("Special"), Catalog.items[made.id].level)
			for i = math.max(day - 3, 1), day - 1 do
				t.ok(last[i] ~= made.id, made.id .. " again")
				t.ok(out[last[i]], "Forge knows what was there " .. day - i .. " days ago")
			end
			last[day] = made.id
		end
		evening(ann)
		stage("inspect", LOT.COUNT)
		Forge.special = always
		t.ok(Auction.run.lot.item == made)
		t.equal({ box[ann].lot.special, box[ann].lot.level }, { true, workspace:GetAttribute("Special") })
	end)
	scene("the host says something about the things of the game, and about hers nothing until she has chosen her sentence", function()
		local Lines = require(Game.Lines)
		local ann, ben = come("Ann"), come("Ben")
		yes(ann, "send", { uid = put(ann).uid })
		evening(ann, ben)
		t.equal(box[ben].lot.line, nil)
		yes(ann, "line", { n = 3 }, box[ann].lotMe.lines[3])
		t.equal(box[ben].lot.line, box[ann].lotMe.lines[3])
		stage("inspect", 2)
		t.ok(table.find(Lines.all.house, box[ben].lot.line))
		stage("inspect", LOT.COUNT)
		t.ok(table.find(Lines.all.special, box[ben].lot.line))
	end)
	scene("who comes in the middle sees the show at once, who is learning does not", function()
		local ann = come("Ann")
		evening(ann)
		local ben, cat = come("Ben"), come("Cat")
		cat:SetAttribute("Learning", true)
		box[cat] = device(Bus.helloFor(cat))
		t.equal({ box[ben].lot, box[ben].lotMe }, { box[ann].lot })
		t.equal({ box[cat].lot, box[cat].lotMe }, {})
		say(ann, "real")
		stage("bid", 2)
		t.equal(box[cat].count.lot, nil)
		cat:SetAttribute("Learning", nil)
		step()
		t.equal(box[cat].lot, box[ann].lot)
	end)

	---------------------------------------------------------------- the small auction of the lesson
	local lessons = {} -- [player] = what Tutorial does when he leaves the server
	Bus.on("leaving", function(player) if lessons[player] then lessons[player]() end end)
	local function practice(player, lots, bidders) -- q.over: so often it has ended by itself.  q.stamps[n] = { his coins, he has that thing }, as it is when he hears of stamp number n
		local q, id = { over = 0, stamps = {} }, player.UserId
		player:SetAttribute("Learning", true)
		local stop = Auction.practice(player, lots, bidders or 3, function(who)
			t.ok(who == player)
			q.over += 1
			runs[id] = nil
		end, function(who, n)
			t.ok(who == player and n == #q.stamps + 1 and Stock.held(player, "auction") == nil)
			q.stamps[n] = { Profiles.get(player).coins, Stock.get(player, lots[n].item.uid) ~= nil }
		end)
		q.run = runs[id]
		function q.stop()
			stop()
			if runs[id] == q.run then runs[id] = nil end
		end
		return q
	end
	local function course() -- a thing of the game and his own fake, like in the lesson
		local own = thing({ id = "rubaduck", fake = "Good", from = "gift" })
		return { { item = thing({ fake = "Decent" }) }, { item = own, mine = true, bots = "real" } }, own
	end
	scene("practice: a fake of the game, then his own one, and the computer bidders fall for it", function()
		quiet = false
		local ann = newcomer("Ann", 300)
		local lots, own = course()
		local q = practice(ann, lots)
		step()
		t.equal({ box[ann].lot.run, box[ann].lot.n, box[ann].lot.of, #box[ann].lot.people, box[ann].lotMe.left, box[ann].lotMe.purse }, { "practice", 1, 2, 4, 2, 150 })
		t.near(q.run.ends - now, LOT.PRACTICE, 0.01, "nobody is hurried")
		for _, wish in { "send", "stand", "leave" } do refuse(ann, wish, {}, LEARN) end
		yes(ann, "call", { fake = true }, "fake")
		yes(ann, "skip"); step()
		t.near(q.run.ends - now, LOT.PRACTICE, 0.01, "also while they bid")
		yes(ann, "skip"); step()
		go(LOT.STAMP + 20); t.equal({ q.run.n, q.run.stage, q.stamps }, { 1, "reveal", { { 310, false } } }, "she reads as long as she wants"); yes(ann, "skip"); step()
		t.equal({ gains[ann], box[ann].lotMe.mine, #box[ann].lotMe.lines, box[ann].lotMe.row }, { { row = 10 }, true, 3, 1 })
		local ok, said = ask(ann, "line", { n = 2 })
		t.ok(ok and said == box[ann].lotMe.lines[2] and said == box[ann].lot.line)
		go(2.4)
		t.equal(q.run.stage, "bid")
		stamp(q.run)
		local price = q.run.lot.top
		t.ok(price >= 25, "somebody wants it")
		t.equal({ gains[ann], Profiles.get(ann).coins, q.stamps[2] }, { { row = 30, auction = price }, 330 + price, { 330 + price, true } })
		t.equal({ heard(), Profiles.get(ann).first.believed, box[ann].lotMe.easy }, { nil, false }, "it is only a lesson: nobody writes about it, and her first real one is still to come")
		t.equal({ where(own.uid) }, { "Ann", own })
		t.equal({ own.state, own.trophy, own.fooled, own.from }, { "fake", true, 3, "gift" })
		for _ = 1, 3 do if q.over == 0 then onward(q.run) end end
		t.equal({ q.over, box[ann].lot, box[ann].lotMe, next(drawer), ann:GetAttribute("Learning") }, { 1, false, false, nil, true })
		q.stop()
		go(1)
		t.equal({ q.over, gains[ann], where(own.uid) }, { 1, { row = 30, auction = price }, "Ann", own }, "stop does nothing any more")
	end)
	scene("practice: he believes the first one, buys it, and the game pays him back", function()
		local ann = come("Ann", 300)
		local q = practice(ann, (course()))
		stage("bid", 1, q.run)
		bid(ann, 50)
		stamp(q.run)
		t.equal({ gains[ann], box[ann].lotMe.refund, box[ann].lotMe.saves, Profiles.get(ann).refunds, q.stamps }, { nil, 50, 2, 1, { { 300, true } } })
		q.stop()
	end)
	for _, how in { "stop", "he leaves", "he leaves, and Tutorial calls stop" } do
		for n, stages in { { "wait", "inspect", "bid", "reveal", "stamp" }, { "inspect", "bid", "reveal", "stamp" } } do
			for _, when in stages do
				scene("practice ends in the middle: " .. how .. ", " .. when .. " of lot " .. n, function()
					local ann = come("Ann", 300)
					local lots, own = course()
					local q = practice(ann, lots)
					if when ~= "wait" then
						stage(when == "stamp" and "bid" or when == "reveal" and "bid" or when, n, q.run)
						if when ~= "inspect" then if n == 1 then bid(ann, 40) else t.ok(q.run:bid(q.run.people[2].id, 40)) end end
						if when == "reveal" then stage("reveal", n, q.run) elseif when == "stamp" then stamp(q.run) end
					end
					local sold = n == 2 and when == "stamp"
					if how == "stop" then q.stop(); look()
					else
						if how ~= "he leaves" then lessons[ann] = q.stop end
						quit(ann)
						runs[ann.UserId] = nil
						go(1)
						ann = back(ann)
					end
					go(1)
					q.stop()
					look()
					t.equal({ q.over, next(drawer) }, { 0 })
					t.equal(#q.stamps, when == "stamp" and n or n - 1, "who stops it hears of no stamp")
					local mine = Stock.get(ann, own.uid)
					t.ok(mine, "his own thing is in his back room")
					t.equal({ mine.at, mine.state, mine.trophy, mine.from }, { "back", sold and "fake" or nil, sold or nil, "gift" })
					t.equal(Stock.coins(ann), 300 + (sold and 40 + 10 or 0), "nothing is held any more")
					t.no(box[ann].lotMe)
					t.ok(not box[ann].lot or box[ann].lot.run == "big")
				end)
			end
		end
	end
	scene("no computer bidder has the name of a player who is here", function()
		local Lines = require(Game.Lines)
		local names = Lines.names
		local ann, cat = come("Ann"), come("Cat")
		Lines.names = { "Cat", "Bo", "Ann", "Kit", "Lu" } -- only three of them are free, so only three can come
		local ok, why = pcall(function()
			local q = practice(cat, (course()), 5)
			local n = { big = 0, small = 0 }
			evening(ann)
			for which, run in { big = Auction.run, small = q.run } do
				for _, p in run.people do
					if p.bot then n[which] += 1 end
					t.ok(not p.bot or p.name ~= "Cat" and (which == "small" or p.name ~= "Ann"), p.name .. " is there already")
				end
			end
			t.equal(n, { big = 3, small = 4 })
			q.stop()
		end)
		Lines.names = names
		t.ok(ok, why)
	end)
	scene("practice: a second one ends the first, and nothing of it is lost", function()
		local ann = come("Ann", 300)
		local lots, own = course()
		local p = practice(ann, lots)
		stage("bid", 2, p.run)
		t.ok(p.run:bid(p.run.people[2].id, 40))
		local q = practice(ann, (course()))
		step()
		t.equal({ where(own.uid) }, { "Ann", own })
		p.stop() -- has nothing to say any more
		step()
		t.equal({ box[ann].lot.n, box[ann].lotMe.n, p.over, q.over }, { 1, 1, 0, 0 })
		q.stop()
		look()
		t.equal(next(drawer), nil)
	end)
	scene("practice: an older sale that is still open stays what it is", function()
		local ann, ben, item = sale({}, function(_, key) if not string.find(key, "User_") then sleep(500) end end)
		phase("Shop")
		mark()
		local lots, own = course()
		local q = practice(ann, lots)
		stage("bid", 2, q.run)
		t.ok(q.run:bid(q.run.people[2].id, 40))
		stamp(q.run)
		t.equal({ where(own.uid) }, { "Ann", own })
		t.equal({ where(item.uid) }, { "stage", item })
		q.stop()
		ann:SetAttribute("Learning", nil)
		jump(now + 400)
		t.equal({ gains[ann].auction, where(item.uid) }, { 40 + 80, "Ben", (select(2, where(item.uid))) })
	end)
	scene("two learners and the big show at the same time: everybody sees his own one", function()
		quiet = false
		local ann, ben, cat, dan = come("Ann"), come("Ben"), come("Cat"), come("Dan")
		yes(ann, "send", { uid = put(ann).uid })
		local lots, own = course()
		evening(ann, ben)
		local p, q = practice(cat, lots), practice(dan, (course())) -- screens checks after every step what they get
		for i = 1, 60 do
			step(1)
			if i == 5 then
				local hello = Bus.helloFor(cat)
				t.equal({ hello.lot, hello.lotMe }, { box[cat].lot, box[cat].lotMe })
				say(cat, "fake"); say(dan, "real"); say(ben, "real")
			elseif i == 20 then q.stop(); dan:SetAttribute("Learning", nil) -- he presses SKIP and goes to the big one
			elseif i == 22 then
				t.equal(box[dan].lot.run, "big")
				yes(dan, "stand")
			end
		end
		onward(p.run)
		t.ok(box[dan].lotMe)
		for _ = 1, 12 do if p.over == 0 then onward(p.run) end end
		t.equal({ p.over, q.over, where(own.uid) }, { 1, 0, "Cat", own })
	end)

	---------------------------------------------------------------- wishes that make no sense, and wishes at the wrong time
	scene("nonsense at every moment: never an error, always a no, and nothing has changed", function()
		local BAD = {
			send = { { uid = 5 }, { uid = {} }, { uid = "a b" }, { uid = "" }, { uid = string.rep("x", 41) }, { uid = "\255" } },
			call = { {}, { fake = "yes" }, { fake = 1 } },
			lotTest = { {}, { tool = "tier" }, { tool = "weight" }, { tool = "fake" }, { tool = 1 } },
			line = { {}, { n = 0 }, { n = 13 }, { n = 1.5 }, { n = -1 }, { n = "1" }, { n = 1e12 } },
			bid = { {}, { price = 0 }, { price = 1 }, { price = -5 }, { price = 40.5 }, { price = 0 / 0 }, { price = math.huge }, { price = "40" }, { price = 1e12 } },
		}
		local GOOD = { call = { fake = true }, lotTest = { tool = "lamp" }, line = { n = 1 }, skip = {}, bid = { price = 40 } }
		local ann, ben, cat, dan = come("Ann"), come("Ben"), come("Cat"), come("Dan") -- Ann sells, Ben leads, Dan has not come to the stage, Eve is learning
		local eve = come("Eve")
		practice(eve, { { item = thing() }, { item = thing(), mine = true }, { item = thing() }, { item = thing() } })
		yes(ann, "send", { uid = put(ann).uid })
		local n = 0
		local function bother(when)
			for _, p in { ann, ben, cat, dan, eve } do
				local before = photo()
				for wish, list in BAD do
					for _, data in list do
						local ok = ask(p, wish, data)
						t.equal(ok, false, p.Name .. " " .. wish .. " " .. when)
						n += 1
					end
				end
				for wish, data in GOOD do if p == dan then t.equal({ ask(p, wish, data) }, { false, "late" }, wish .. " " .. when) end end
				t.equal(differ(photo(), before, p.Name .. " " .. when), nil)
			end
		end
		bother("in the shop")
		phase("Bell"); bother("while the bell rings")
		for _, p in { ann, ben, cat } do yes(p, "stand") end
		phase("Auction"); bother("before the first lot")
		step(); bother("in inspect")
		stage("bid"); bid(ben, 40); bother("in bid")
		stage("reveal"); bother("in reveal")
		stamp(); bother("after the stamp")
		stage("inspect", LOT.COUNT); bother("in the last lot")
		phase("Results"); bother("in the results")
		phase("Shop"); bother("on the next day")
		t.ok(n > 1000)
	end)

	---------------------------------------------------------------- many evenings by chance
	local hooks = {} -- what the evening that runs now wants to hear
	local trail = {} -- the last wishes, for the message when something is wrong
	for _, name in { "ready", "leaving", "phase", "claimed" } do Bus.on(name, function(...) if hooks[name] then hooks[name](...) end end) end -- "leaving": before all modules, the others after them
	local newest -- the last sale between two players: { q = what Auction wanted, id = its number, nil when it was over at once }
	local startSale = Sales.start
	function Sales.start(seller, buyer, q, done)
		newest = { q = q }
		startSale(seller, buyer, q, done)
		local note = Profiles.get(seller).auction
		newest.id = note and note.sale
	end

	--[[
		The bookkeeper. He sees what everybody sees after the stamp, knows the contract, and nothing about how Auction works.
		me = { id, name, here = player, ghost = player whose game could not be loaded, coming, saving = last saves that are on their way,
			coins, refunds, waited, eye, things = { [uid] = true },        so it has to be, without the sales that are still open
			crowd = he has said "stand" while the bell rang, took = the show where he has stood tonight, stands = and has not left the server since then, on = he stands there now,
			row = { [run] = n }, small = his practice auction, sees = how often he is right }
	]]
	local NAMES = { "Ann", "Ben", "Cat", "Dan", "Eve", "Fay", "Gus", "Hal", "Ida", "Jon", "Kim", "Leo" }
	local totals = { evenings = 0, lots = 0, ran = 0, unsafe = 0, back = 0, learned = 0, sales = 0, off = 0, left = 0, wishes = 0, yes = 0, checks = 0, ghosts = 0, paid = {} }
	-- weather of the store: "fine", "slow" or "rough".  The same seed plays nearly the same evening again, not exactly: tables with players as keys have no fixed order
	local function market(seed, days, weather)
		fresh()
		table.clear(hooks)
		table.clear(trail)
		quiet = false
		local rng = Random.new(seed)
		for i, part in PARTS do if part.rng then part.rng = Random.new(seed * 100 + i) end end
		local folk, made, open, once = {}, {}, {}, {} -- made[uid] = how a thing was when it came to the stage.  open = sales that are not finished.  once[uid] = it was in a saved game
		local loading, bad, row = 0, 0, {} -- bad = until then the store gives no answer at all.  row[key] = so often it has failed there one after the other
		local function chance(p) return rng:NextNumber() < p end
		local function one(list) return list[rng:NextInteger(1, #list)] end
		local function people() -- always in the same order
			local out = {}
			for _, me in folk do if me.here then table.insert(out, me) end end
			table.sort(out, function(a, b) return a.id < b.id end)
			return out
		end

		------------------------------------------------ things and people
		local function anything() -- of any kind, also things that must not go to the auction
			local id = Catalog.launch[rng:NextInteger(1, #Catalog.launch)]
			local level = Catalog.items[id].level
			local odd = (level == "Common" or level == "Rare") and chance(0.08) and "count" or nil
			local item = Forge.make(rng, { id = id, fake = odd and false or nil, odd = odd })
			item.from, item.paid = one({ "customer", "customer", "customer", "stall", "auction", "gift" }), rng:NextInteger(10, 500)
			if chance(0.15) then item.state = item.fake and "fake" or odd and "odd" or "real" end
			if item.state == "fake" and chance(0.4) then item.trophy, item.fooled = true, rng:NextInteger(0, 5) end
			if chance(0.05) then item.bonus = true end
			made[item.uid] = { from = item.from, bonus = item.bonus, looks = Rules.looks(item), fooled = item.fooled or 0 }
			return item
		end
		for i = 1, #NAMES do
			local me = { id = seed * 1000 + i, name = NAMES[i], things = {}, row = {}, saving = 0, sees = rng:NextNumber(), learns = i > 9 or nil }
			local data = Profiles.new()
			if chance(0.5) then Profiles.learned(data) end -- the others have never brought a fake to the stage
			me.coins, me.refunds, me.waited, me.eye = one({ 0, 70, 300, 1200, 8000, 60000 }), rng:NextInteger(0, 3), rng:NextInteger(0, 2), rng:NextInteger(0, 2200)
			data.coins, data.refunds, data.waited, data.eye, data.tut = me.coins, me.refunds, me.waited, me.eye, Config.LEARNED
			for _ = 1, rng:NextInteger(0, 5) do
				local item = anything()
				item.at = "back"
				data.items[item.uid], me.things[item.uid] = item, true
			end
			games:update("User_" .. me.id, function() return data end)
			folk[me.id] = me
		end

		------------------------------------------------ the sales between two players
		local function share(me, s, sold) -- what this sale means for him
			if not sold then return end
			if me == s.seller then me.coins += s.gets; me.things[s.uid] = nil
			else
				me.coins -= s.pays
				me.refunds += s.refund and 1 or 0
				me.things[s.uid] = true
			end
		end
		local function outcome(s) -- the record decides. No record and no note any more: it was called off
			local record = s.id and peek(records, s.id)
			if not s.id then return Profiles.get(s.b.player) ~= nil and Stock.get(s.b.player, s.uid) ~= nil end
			return record ~= nil and not record.off
		end
		local function sides() -- whose note is gone by now: his half of the sale has happened
			for s in open do
				for _, q in { s.a, s.b } do
					local me = q.me
					local data = me.here and Profiles.get(me.here)
					if q.done or not data or s.id and (q == s.a and data.auction and data.auction.sale == s.id or q == s.b and data.buys[s.id]) then continue end
					local sold = outcome(s)
					if s.sold ~= nil and s.sold ~= sold then no("one of them thinks that", s.uid, "was sold, and the other one does not") end
					s.sold, q.done = sold, true
					if sold then made[s.uid] = s.after end
					share(me, s, sold)
				end
				if s.a.done and s.b.done then
					open[s] = nil
					totals[s.sold and "sales" or "off"] += 1
				end
			end
		end

		------------------------------------------------ coming and going
		hooks.ready = function(player, data)
			local me = folk[player.UserId]
			if not me then return end
			if me.learns then player:SetAttribute("Learning", true) end
			local lost = data.news[1] and data.news[1].text == UNSAFE
			box[player] = device(Bus.helloFor(player))
			if lost then
				me.ghost = player -- his saved game stays as it is, whatever he does
				totals.ghosts += 1
				return
			end
			me.here = player
			if Auction.run and me.took == Auction.run then totals.back += 1 end
			sides()
		end
		hooks.claimed = function(player, _, answer) -- he has proven a Factory Error
			local me = folk[player.UserId]
			if answer == "odd" and me and me.here == player then me.eye += Config.EYE.odd end
		end
		hooks.leaving = function(player)
			local me = folk[player.UserId]
			if not me then return end
			sides()
			if me.small then me.things[me.own], me.small, runs[me.id] = me.things[me.own] or not me.decided or nil, nil, nil end
			me.here, me.ghost, me.crowd, me.stands, me.on = nil, nil, nil, nil, nil
		end
		hooks.phase = function(name)
			for _, me in folk do
				if name == "Shop" then me.took, me.stands, me.on = nil, nil, nil
				elseif name == "Auction" and me.crowd then me.took, me.stands, me.on, me.crowd = Auction.run, true, true, nil end
			end
		end
		local function arrive(me)
			local player = Fake.player(me.name, me.id)
			me.coming = true
			loading += 1
			task.spawn(function()
				Profiles.enter(player)
				loading -= 1
				me.coming = nil
				if player.kicked then Profiles.leave(player) end
			end)
		end
		local function depart(me)
			local player = me.here or me.ghost
			me.saving += 1
			me.left = now
			Fake.leave(player)
			task.spawn(function()
				Profiles.leave(player)
				me.saving -= 1
			end)
			totals.left += 1
		end

		------------------------------------------------ the stamp
		stamped = function(run)
			local view, lot, small = run:view(), run.lot, run.id == "practice"
			if view.ran then totals.ran += 1 return end -- nobody pays, nobody gets anything, and the row stays as it is
			local item, uid, fake = lot.item, lot.item.uid, lot.item.fake ~= nil
			local seller, top = folk[view.sellerId], folk[view.topId]
			local real, against, allReal, allAgainst = 0, 0, 0, 0
			for id, word in view.said do
				local child = folk[id] and 1 or 0
				if word == "real" then real += child; allReal += 1 else against += child; allAgainst += 1 end
			end
			local busted = fake and allAgainst > allReal
			if seller and real ~= against then busted = fake and against > real end
			local price = not busted and view.top or nil
			t.equal({ view.truth, view.busted, view.price, view.winnerId, view.fooled, view.caught },
				{ fake and "fake" or item.odd and "odd" or "real", busted, price, price and view.topId or nil, fake and not busted and allReal or 0, fake and allAgainst or 0 }, "the result")
			totals.lots += 1
			if seller and fake and not small then t.ok(Profiles.get(seller.here).first.believed, "his first fake has had its stamp") end
			local brings = {} -- [me] = coins, for lotMe
			for id, me in folk do
				if me.took ~= run and me.small ~= run then continue end
				local right = view.said[id] and (view.said[id] == "fake") == fake or false
				local n = (id == view.sellerId or right) and (me.row[run] or 0) + 1 or 0
				me.row[run] = n
				if not (me.small == run or me.stands) then continue end
				local coins = n > 0 and ROW[math.min(n, #ROW)] or 0
				me.coins += coins
				brings[me] = coins
				totals.paid.row = (totals.paid.row or 0) + coins
				if right then me.eye += view.special and Config.EYE.special or Config.EYE.call end
			end
			local q = made[uid] or { from = "game", fooled = 0 }
			local buyer = price and top or nil
			local refund = buyer and fake and buyer.refunds < AUCTION.refunds and math.min(price, AUCTION.refundMost) or 0
			local bonus = seller and price and not fake and not q.bonus and (q.from == "customer" or q.from == "stall") and math.max(math.min(price, Rules.round(1.3 * q.looks) - price), 0) or 0
			totals.paid.bonus, totals.paid.refund = (totals.paid.bonus or 0) + bonus, (totals.paid.refund or 0) + refund
			if buyer then brings[buyer] += refund - price end
			if seller then brings[seller] += (price or 0) + bonus end
			-- how the thing has to be from now on. While a sale is open it is still hers
			local is = { is = true, state = view.truth, fooled = q.fooled + view.fooled, trophy = fake and not buyer or nil, from = q.from, bonus = q.bonus, looks = q.looks }
			local his = table.clone(is)
			his.from, his.paid = "auction", price and price - refund
			made[uid] = buyer and not seller and his or is
			if seller and buyer then
				local s = { id = newest.id, uid = uid, pays = price - refund, gets = price + bonus, refund = refund > 0 or nil, seller = seller, after = his, a = { me = seller, player = seller.here }, b = { me = buyer, player = buyer.here } }
				t.equal({ newest.q.pays, newest.q.gets, newest.q.refund, newest.q.item.uid }, { s.pays, s.gets, refund > 0, uid }, "what Auction wants from Sales")
				open[s] = true
				sides()
			elseif buyer then
				buyer.coins -= price - refund
				buyer.refunds += refund > 0 and 1 or 0
				buyer.things[uid] = true
			elseif seller then
				seller.coins += (price or 0) + bonus
				if price and not fake then seller.things[uid] = nil elseif small then seller.things[uid], seller.decided = true, true end
				if small then seller.decided = true end
			end
			for me, coins in brings do -- what his screen says about it
				local mine = run:mine(me.id)
				if mine then me.shown = { run = run, n = view.n, coins = coins, refund = me == buyer and refund > 0 and refund or nil } end
			end
		end
		flow = function(player, by, why) -- the other coins: gifts, tools, what an expert takes
			local me = folk[player.UserId]
			if me and me.here == player and why ~= "row" and why ~= "auction" then me.coins += by end
		end

		------------------------------------------------ is everything where it belongs?
		local function same(me, coins, refunds, things, data, what, how) -- how = the way the things have to be, normally made
			local n = 0
			for uid, item in things do
				n += 1
				if not me.things[uid] then no(what, me.name, "has", uid, "and it is not his") end
				local is = (how or made)[uid]
				if is and is.is then
					for _, k in { "state", "trophy", "from", "paid" } do if (is[k] ~= nil or k == "trophy") and item[k] ~= is[k] then no(what, uid, "of", me.name, k, "is", item[k], "and not", is[k]) end end
					if (item.fooled or 0) ~= is.fooled then no(what, uid, "has fooled", item.fooled, "and not", is.fooled) end
				end
			end
			for _ in me.things do n -= 1 end
			if n ~= 0 then no(what, me.name, "has", n, "things more than he should") end
			if coins ~= me.coins then no(what, me.name, "has", coins, "coins and should have", me.coins) end
			if refunds ~= me.refunds then no(what, me.name, "had", refunds, "refunds and not", me.refunds) end
			if data.eye ~= me.eye or data.waited ~= me.waited then no(what, me.name, "has", data.eye, "Eye Points and waits since", data.waited, "and not", me.eye, me.waited) end
		end
		local function check() -- everybody who is here
			sides()
			for _, me in people() do
				local data = Profiles.get(me.here)
				local things, counted = table.clone(data.items), 0
				if data.auction then things[data.auction.item.uid] = data.auction.item end
				for s in open do if s.b.me == me and not s.b.done and s.refund then counted += 1 end end -- it counts from the note on
				-- a sale that is open: he has it still, but it looks already as after the stamp
				same(me, data.coins, data.refunds - counted, things, data, "")

				local got = me.shown
				if got then
					local mine = box[me.here].lotMe
					if mine and mine.n == got.n and got.run == (me.small or Auction.run) and (mine.coins ~= got.coins or mine.refund ~= got.refund) then no(me.name, "reads", mine.coins, mine.refund, "and it was", got.coins, got.refund) end
				end
			end
			totals.checks += 1
		end
		local function comeback(me) -- what he would find if he came back now -> coins, refunds, things, saved game
			local data = peek(games, "User_" .. me.id)
			local things, coins, refunds = table.clone(data.items), data.coins, data.refunds
			local function record(id) local r = peek(records, id) return r and not r.off and r or nil end
			if data.auction then
				local r = data.auction.sale and record(data.auction.sale)
				if r then coins += r.gets else things[data.auction.item.uid] = data.auction.item end
			end
			local off = 0
			for id, how in data.buys do
				local r = record(id)
				if r then coins -= r.pays; things[r.item.uid] = r.item else off += 1; refunds -= how == "refund" and 1 or 0 end
			end
			return coins, refunds, things, data, off
		end
		local function away() -- everybody who is not here and whose last save is done
			for _, me in folk do
				if me.here or me.coming or me.saving > 0 then continue end
				local before, how = { me.coins, me.refunds, table.clone(me.things) }, table.clone(made)
				for s in open do
					for _, q in { s.a, s.b } do
						if q.me == me and not q.done then
							local sold = outcome(s)
							share(me, s, sold)
							if sold then how[s.uid] = s.after end

						end
					end
				end
				local coins, refunds, things, data = comeback(me)
				same(me, coins, refunds, things, data, "while away,", how)
				me.coins, me.refunds, me.things = table.unpack(before)
			end
		end
		local function crash() -- if the server died now: nothing may be there twice, and nothing that was saved may be lost
			local count, alive = {}, {}
			for _, me in folk do
				local _, _, things = comeback(me)
				for uid in things do count[uid] = (count[uid] or 0) + 1 end
				for uid in me.things do alive[uid] = true end
			end
			for uid, n in count do
				if n > 1 then no("if the server died now", uid, "would be there", n, "times") end
				once[uid] = true
			end
			for uid in once do if alive[uid] and not count[uid] then no("if the server died now", uid, "would be lost") end end
		end

		------------------------------------------------ what people do
		local function wish(me, name, data)
			local player = me.here or me.ghost
			totals.wishes += 1
			table.insert(trail, me.name .. " " .. name .. " " .. (data and (data.uid or data.price or data.tool or data.n or data.id or data.fake ~= nil and tostring(data.fake)) or ""))
			if #trail > 14 then table.remove(trail, 1) end
			local ok, answer = ask(player, name, data)
			trail[#trail] ..= " -> " .. tostring(ok) .. " " .. tostring(answer)
			if ok then totals.yes += 1 elseif answer == UNSAFE then totals.unsafe += 1 end
			if ok and me.here then
				if name == "stand" then if Clock.phase == "Bell" then me.crowd = true else me.took, me.stands, me.on = Auction.run, true, true end
				elseif name == "leave" then me.crowd, me.on = nil, nil
				elseif name == "scrap" then me.things[data.uid] = nil end
			end
			return ok, answer
		end
		local ALL = { "send", "stand", "leave", "call", "lotTest", "line", "skip", "bid", "shelve", "unshelve", "price", "sticker", "claim", "scrap", "snack", "tool" }
		local function act(me)
			local player = me.here or me.ghost
			local data, run = Profiles.get(player), me.small or Auction.run
			local uids = {}
			for uid in data.items do table.insert(uids, uid) end
			table.sort(uids)
			local uid = #uids > 0 and one(uids) or "nothing"
			if chance(0.08) then -- something that makes no sense now
				local all = people()
				local other = #all > 0 and one(all)
				local theirs = other and next(Profiles.get(other.here).items)
				local n = one({ 0, 1, 2, 3, 25, 50, 100, 101, 5000, 1e12 })
				return wish(me, one(ALL), { uid = chance(0.5) and uid or theirs, slot = n, price = n, n = n, tool = one({ "scale", "lamp", "tier" }), fake = chance(0.5), mark = "REAL", what = one({ "count", "tier" }), id = one({ "popcorn", "scale", "tier" }) })
			end
			local x, lot = rng:NextNumber(), run and run.lot
			if lot and (me.small or me.on) then
				local mine = lot.seller == me.id
				if run.stage == "inspect" then
					if mine then return wish(me, x < 0.5 and "line" or "skip", { n = rng:NextInteger(1, 3) }) end
					if x < 0.5 then return wish(me, "call", { fake = (lot.item.fake ~= nil) == chance(me.sees) }) end
					if x < 0.7 then return wish(me, "lotTest", { tool = one({ "scale", "lamp", "book" }) }) end
					if x < 0.95 then return wish(me, "skip") end
				elseif run.stage == "bid" then
					local small, big = run:next(me.id)
					if x < 0.6 and small then return wish(me, "bid", { price = one({ small, big, Rules.round((small + big) / 2) }) }) end
					if x < 0.7 then return wish(me, "bid", { price = one({ lot.top or 1, (lot.top or 0) + 1, 2 * Rules.price(lot.item.id), data.coins + 1 }) }) end
					if x < 0.75 then return wish(me, "call", { fake = chance(0.5) }) end
					if x < 0.85 then return wish(me, "skip") end
				elseif x < 0.5 then return wish(me, "skip")
				elseif x < 0.6 then return wish(me, "call", { fake = chance(0.5) }) end
				if x > 0.985 and not me.small then return wish(me, "leave") end
			elseif Clock.phase == "Shop" then
				if x < 0.4 then return wish(me, "send", { uid = uid }) elseif x < 0.45 then return wish(me, "send") end
				if x < 0.7 then return wish(me, one({ "shelve", "shelve", "unshelve", "sticker", "claim" }), { uid = uid, mark = "FAKE", what = "count" }) end
				if x < 0.73 then return wish(me, "scrap", { uid = uid }) end
				if x < 0.8 then return wish(me, "snack", { id = "popcorn" }) end
				if x < 0.82 then return wish(me, "tool", { id = "scale" }) end
			elseif Clock.phase ~= "Results" then
				if x < 0.7 and not me.crowd then return wish(me, "stand") elseif x < 0.85 then return wish(me, "send", { uid = uid }) elseif x < 0.88 then return wish(me, "leave") end
			end
		end
		local function lesson(me) -- somebody who is learning begins with his small auction
			local lots = {}
			for n = 1, 3 do lots[n] = { item = anything() } end
			local own = lots[rng:NextInteger(1, 3)]
			own.mine, own.bots, own.item.state, own.item.trophy, own.item.ran = true, one({ "real", "fake" }), nil, nil, nil
			made[own.item.uid].is = nil
			me.own, me.decided = own.item.uid, nil
			local function over()
				totals.learned += 1
				runs[me.id], me.small, me.learns = nil, nil, nil
				me.here:SetAttribute("Learning", nil)
			end
			local stop = Auction.practice(me.here, lots, 3, over)
			me.small = runs[me.id]
			me.stop = function() -- SKIP
				if not me.decided then me.things[me.own] = true end
				stop()
				over()
				look()
			end
		end

		------------------------------------------------ one step
		if weather ~= "fine" then
			Store.trouble = function(_, key)
				sleep(chance(0.05) and rng:NextNumber() * 20 or rng:NextNumber() * 2)
				if weather == "slow" then return nil end
				if now >= bad and (not chance(0.4) or loading > 0 and (row[key] or 0) >= 3) then row[key] = nil return nil end
				row[key] = (row[key] or 0) + 1
				return "no answer", chance(0.5)
			end
		end
		local function minute(seconds) -- one step, and what belongs to it
			local run = Auction.run
			local n, over, ready, most = run and run.n, run and run.stage == "over", {}, -1
			local here = people()
			for _, me in here do
				for _, item in Profiles.get(me.here).items do
					if item.at == "auction" then
						ready[me] = true
						if me.on then most = math.max(most, me.waited) end
					end
				end
			end
			step(seconds)
			if run and run.n > n then -- a new thing lies on the table: whose is it?
				local seller = folk[run.lot.seller]
				if run.n == run.of then t.ok(not seller and run.lot.special)
				else
					t.equal(seller and seller.waited or -1, most, "who was left out most often comes first")
					t.ok(not seller or ready[seller] and seller.on, "it was his turn")
				end
				if seller then seller.waited = 0 end
			end
			if run and run.stage == "over" and not over then for me in ready do if me.stands then me.waited += 1 end end end
			check()
		end
		for _, me in folk do if chance(0.6) and #people() + loading < Config.PLOTS then arrive(me) end end
		local steps, last = 0, Clock.day + days
		while Clock.day < last do
			steps += 1
			if steps > days * 6000 then error("the days never end") end
			local run, busy = Auction.run, {} -- busy = his sale is open: now it is the most interesting to leave, and to come back
			for s in open do busy[s.a.me], busy[s.b.me] = true, true end
			for _, me in people() do
				if me.learns and not me.small and chance(0.05) then lesson(me) elseif me.small and chance(0.004) then me.stop() end
				if chance(Clock.phase == "Bell" and 0.3 or run and 0.2 or 0.25) then act(me) end
				if me.here and Clock.phase == "Shop" and chance(0.05) then
					local item = Stock.add(me.here, anything())
					me.things[item.uid] = true
				end
				if me.here and chance(busy[me] and 0.05 or 0.0015) then depart(me) end
			end
			local count = loading
			for _, me in folk do count += (me.here or me.ghost) and 1 or 0 end
			for _, me in folk do
				if me.ghost and chance(0.1) then act(me) end -- he may try everything, but nothing of it counts
				if me.ghost and chance(0.03) then depart(me)
				elseif not me.here and not me.ghost and not me.coming and count < Config.PLOTS and chance(busy[me] and 0.1 or 0.01) and (now >= bad or chance(0.6)) then
					count += 1
					arrive(me)
				end
			end
			if weather == "rough" and now >= bad and loading == 0 and chance(0.005) then bad = now + rng:NextNumber() * 130 end
			minute(Clock.phase == "Shop" and 1 + rng:NextNumber() * 3 or run and run.stage == "bid" and 0.2 or 0.2 + rng:NextNumber() * 0.8)
			if chance(0.04) then away(); crash(); look() end
			if steps % 50 == 0 then t.breathe() end
		end
		totals.evenings += days

		------------------------------------------------ the end: the store is well again, everybody goes home and comes back once more. Then nothing may be open any more
		Store.trouble = nil
		local function calm(what) -- until nobody waits for the store
			for _ = 1, 400 do
				minute(1)
				local busy = #asleep > 0 or loading > 0
				for _, me in folk do busy = busy or me.saving > 0 end
				if not busy then return end
			end
			error(what .. ": somebody waits for ever")
		end
		calm("the end")
		for _, me in folk do if me.here or me.ghost then depart(me) end end
		calm("everybody has left")
		away(); crash()
		for group = 0, 1 do -- there are only 8 shops
			local some = {}
			for i = 1, #NAMES do if i % 2 == group then table.insert(some, folk[seed * 1000 + i]) end end
			for _, me in some do arrive(me) end
			calm("everybody comes back")
			for _, me in some do
				t.ok(me.here, me.name .. " can play again")
				t.equal(Stock.coins(me.here), Profiles.get(me.here).coins, me.name .. " has all coins free")
				depart(me)
			end
			calm("everybody has left again")
		end
		sides(); away(); crash(); look()
		local left = 0
		for _ in open do left += 1 end
		t.equal(left, 0, "sales that never end")
		for _, me in folk do
			local data = peek(games, "User_" .. me.id)
			t.equal({ data.auction, next(data.buys), data.lock }, {}, me.name .. ": no note and no lock is left")
		end
		stamped, flow = nil, nil
		table.clear(hooks)
	end
	for _, q in { { "fine", 3, 2 }, { "slow", 5, 2 }, { "rough", 8, 2 } } do
		t.test("many evenings by chance, the store is " .. q[1], function()
			for seed = 1, q[2] do
				local ok, why = xpcall(market, function(e) return tostring(e) .. "\n" .. debug.traceback(nil, 2) end, seed, q[3], q[1])
				if not ok then error("seed " .. seed .. ": " .. tostring(why) .. "\nthe last wishes:\n" .. table.concat(trail, "\n"), 0) end
			end
		end)
	end
	t.test("the evenings by chance were not boring", function() -- so often it has really happened: normally three times as much
		for what, least in { lots = 70, sales = 15, off = 3, ran = 10, back = 30, ghosts = 12, unsafe = 40, learned = 12, yes = 4000 } do
			t.ok(totals[what] >= least, what .. " only " .. totals[what])
		end
	end)
	t.log(totals)
end
