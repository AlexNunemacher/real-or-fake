-- Sales: one player buys a thing of another one, so two saved games have to change. Here everything goes wrong that can go wrong, at every single moment:
-- a request fails, or only its answer is lost, or it arrives much too late. Somebody leaves, both leave, the server dies or closes, and they come back on another
-- server in any order while the old one still tries. Afterwards the thing is there exactly once, the coins have moved completely or not at all, and both know what happened.
local Http = game:GetService("HttpService")
local Server = game:GetService("ServerScriptService").Game
local Shared = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Rules = require(Shared.Config), require(Shared.Rules)
	local Bus, Forge, Store, Fake = require(Server.Bus), require(Server.Forge), require(Server.Store), require(script.Parent.Fake)
	local Profiles, Stock, Sales = require(Server.Profiles), require(Server.Stock), require(Server.Sales)
	local ANN, BOB = 1, 2 -- UserIds. Ann sells, Bob buys
	local NAMES, UID = { "Ann", "Bob", "Cat", "Dan", "Eve" }, "thing1"
	local PAYS, GETS = 130, 260 -- the market has paid a part of the price for him, and has put something on top for her
	local ENDS = { -- what somebody hears who was away: [UserId] = { it was sold, it was not }
		[ANN] = { "Your Boltbot was sold for " .. Rules.money(GETS) .. "!", "Your Boltbot is back from the auction." },
		[BOB] = { "You bought Boltbot for " .. Rules.money(PAYS) .. "! It is in your back room.", "The sale did not work. You keep your coins!" },
	}
	local LATE = 60 -- seconds: who comes back so late finds everything decided by the old server

	local function boltbot(uid)
		local item = Forge.make(Random.new(3), { id = "boltbot", fake = false, wear = false })
		item.uid, item.from, item.paid, item.tested = uid, "customer", 70, { weight = true }
		return item
	end
	local function player(id) return Fake.player(NAMES[id], id) end -- a new one for every visit, as in Roblox
	local function savedGame(coins, uids)
		local data = Profiles.new()
		data.coins, data.tut = coins, Config.LEARNED
		for _, uid in uids do data.items[uid] = boltbot(uid) end
		return data
	end
	-- what Auction does. The thing has left her back room when its lot began, now the stamp comes down
	local function sell(s, seller, buyer, uid, q, done)
		local item = s.Stock.remove(seller, uid)
		item.at = nil
		s.Profiles.get(seller).auction = { item = item }
		local new = table.clone(item)
		new.from, new.paid, new.tested = "auction", q.pays, {}
		s.Sales.start(seller, buyer, { item = new, pays = q.pays, gets = q.gets, refund = q.refund }, done or function() end)
		return new
	end

	---------------------------------------------------------------- the world: a clock, data stores as Roblox has them, and servers that run the real files
	local files = {} -- read once, started anew for every server
	for _, name in { "Bus", "Store", "Profiles", "Stock", "Sales" } do
		files[name] = assert(loadstring("local game, script, require, task, os, warn = ...; " .. Http:GetAsync("http://localhost:8766/Studio/Game/Server/" .. name .. ".luau", true), name))
	end
	local function same(a, b)
		if type(a) ~= "table" or type(b) ~= "table" then return a == b end
		for k, v in a do if not same(v, b[k]) then return false end end
		for k in b do if a[k] == nil then return false end end
		return true
	end
	local function trace(e) return tostring(e) .. "\n" .. debug.traceback(nil, 2) end

	-- trouble(number of the request, key) -> nil, or "fail": nothing is written    "lost": written, but no answer    "late": no answer, and it is written much later
	-- way(key) -> seconds to the store and back again
	local function world(way, trouble)
		local w = { now = 1e6, cloud = { Players_v1 = {}, Sales_v1 = {} }, asked = 0, wrong = {}, order = {}, news = {}, here = {} } -- order = the sales, by the time of their record
		local queue, ids = {}, 0 -- queue = what will happen, the next thing at the end
		function w.problem(text) if #w.wrong < 5 then table.insert(w.wrong, text) end end
		function w.at(seconds, fn)
			local when, i = w.now + seconds, #queue
			while i > 0 and queue[i][1] <= when do i -= 1 end
			table.insert(queue, i + 1, { when, fn })
		end
		function w.step() -- the next thing happens. false = nothing will happen any more
			local q = table.remove(queue)
			if not q then return false end
			w.now = q[1]
			q[2]()
			return true
		end
		function w.run(seconds) -- so long, or until it is quiet -> so many things have happened
			local till, n = seconds and w.now + seconds or math.huge, 0
			while #queue > 0 and queue[#queue][1] <= till do
				w.step()
				n += 1
				if n % 500 == 0 then t.breathe() end
				if n > 100000 then error("this world never gets quiet") end
			end
			if seconds then w.now = till end
			return n
		end
		function w.sleep(seconds, server) -- a thread of a dead server never wakes up again
			local thread = coroutine.running()
			w.at(seconds, function() if not server or server.alive then task.spawn(thread) end end)
			coroutine.yield()
		end
		function w.spawn(fn, ...)
			if type(fn) == "thread" then return task.spawn(fn, ...) end
			task.spawn(function(...)
				local ok, why = xpcall(fn, trace, ...)
				if not ok then w.problem(why) end
			end, ...)
		end
		function w.begin(id, coins, uids) w.cloud.Players_v1["User_" .. id] = { text = Http:JSONEncode(savedGame(coins, uids)) } end
		function w.saved(id) return Http:JSONDecode(w.cloud.Players_v1["User_" .. id].text) end
		function w.record(id) local q = w.cloud.Sales_v1[id]; return q and Http:JSONDecode(q.text) end

		-- UpdateAsync fetches the value, asks the function, and writes only when nobody was faster. Otherwise it begins again
		local function store(name, server)
			local d = w.cloud[name]
			return { UpdateAsync = function(_, key, fn)
				w.asked += 1
				local bad, far = trouble(w.asked, key), way(key)
				w.sleep(far, server)
				if bad == "fail" then error("502, nothing is written") end
				for _ = 1, 50 do
					local from = d[key]
					local new = fn(from and Http:JSONDecode(from.text), {})
					if new == nil then
						w.sleep(far, server)
						if bad then error("504, no answer") end
						return nil
					end
					local text, there = Http:JSONEncode(new), false
					w.at(bad == "late" and 7 or far, function() -- it arrives, also when the server dies in the meantime
						if d[key] ~= from then return end
						d[key], there = { text = text }, true
						if name ~= "Sales_v1" then return end
						if not from then table.insert(w.order, key) elseif not same(Http:JSONDecode(from.text), Http:JSONDecode(text)) then w.problem("a record was changed") end
					end)
					w.sleep(far * 2, server)
					if bad then error("504, no answer") end
					if there then return Http:JSONDecode(text), {} end
				end
				error("somebody is always faster")
			end }
		end

		function w.server()
			local s = { alive = true }
			local own, load = { Forge = Forge, Net = { handle = function() end, send = function() end } }, nil
			local function no() return false end
			local services = {
				RunService = { IsStudio = no, IsRunning = no }, Players = {}, HttpService = { GenerateGUID = function() ids += 1; return "sale" .. ids end },
				DataStoreService = { GetDataStore = function(_, name) return store(name, s) end },
				ReplicatedStorage = { Game = setmetatable({ Net = "Net" }, { __index = function(_, name) return Shared[name] end }) },
			}
			local place, folder = { GetService = function(_, name) return assert(services[name], name) end }, setmetatable({}, { __index = function(_, name) return name end })
			local function fetch(m) return type(m) == "string" and load(m) or require(m) end
			local tasks = { wait = function(seconds) w.sleep(seconds or 0.03, s) end, spawn = w.spawn }
			local times = { clock = function() return w.now end, time = function() return math.floor(w.now) end }
			load = function(name)
				own[name] = own[name] or files[name](place, { Parent = folder }, fetch, tasks, times, function() end)
				return own[name]
			end
			for name in files do s[name] = load(name) end
			s.Profiles.rng = Random.new(1)
			s.Bus.on("ready", function(p, data) -- without his saved game this visit does not count
				if not s.Profiles.safe(p) then return end
				w.here[p.UserId], w.news[p.UserId], data.news = true, data.news, {}
			end)
			s.Stock.start()
			s.Profiles.start()
			return s
		end
		return w
	end

	---------------------------------------------------------------- one sale, one trouble, one moment
	--[[
		o = { slow = UserId whose saved game is far away          busy = both are just being saved when the stamp comes down
			n, kind, times = the request with this number goes wrong, and so do the next tries (times = 5: the server gives up)
			after = so many things have happened since the stamp, and now:
			leave = { ANN, BOB }: they go          closes = the server closes as Main does it          dies = so many things later the server is dead
			back = seconds until they are there again          same = on the old server          turn = Bob comes back first }
	]]
	local worlds, sales, unpaid = 0, 0, 0
	local function play(o)
		local bad, left = nil, 0
		local w = world(function(key) return o.slow and key == "User_" .. o.slow and 0.9 or 0.1 end, function(n, key)
			if n == o.n then bad, left = key, o.times end
			if key ~= bad or left < 1 then return nil end
			left -= 1
			return o.kind
		end)
		w.begin(ANN, 300, { UID }); w.begin(BOB, 1000, {})
		w.asked = -100 -- the requests before the stamp do not count
		local one, two = w.server(), nil
		local at, me, saw, tell, said = {}, {}, {}, {}, nil -- at = where he is, me = his Player there, saw = he was there when it was decided, tell = he has to hear about it when he comes back (false: he must not)
		local function come(id, s)
			at[id], me[id], w.here[id], w.news[id] = s, player(id), false, {}
			w.spawn(s.Profiles.enter, me[id])
		end
		local function go(id)
			me[id].Parent = nil
			w.spawn(at[id].Profiles.leave, me[id])
			at[id] = nil
		end
		come(ANN, one); come(BOB, one)
		w.run()
		local seller, buyer = me[ANN], me[BOB]
		local function decided() return w.order[1] ~= nil and not w.record(w.order[1]).off end
		one.Bus.on("coins", function(_, _, why) if why == "auction" and not decided() then w.problem("coins have moved before the record was there") end end)
		one.Bus.on("stock", function(p, _, from) if p == buyer and from == nil and not decided() then w.problem("the thing has moved before the record was there") end end)
		if o.busy then
			w.spawn(one.Profiles.save, seller); w.spawn(one.Profiles.save, buyer)
			w.step(); w.step()
		end
		w.asked = 0
		sell(one, seller, buyer, UID, { pays = PAYS, gets = GETS, refund = true }, function(sold, item)
			if said ~= nil then w.problem("decided twice") end
			said, saw[ANN], saw[BOB] = sold, one.Profiles.get(seller) ~= nil, one.Profiles.get(buyer) ~= nil
			if item ~= (sold and one.Stock.get(buyer, UID) or nil) then w.problem("done gets another thing than the one in his back room") end
		end)
		if o.after then
			for _ = 1, o.after do w.step() end
			for _, id in o.leave or {} do
				tell[id] = not saw[id]
				go(id)
			end
			if o.closes then
				w.spawn(function()
					one.Store.flush(25)
					one.alive = false
				end)
			elseif o.dies then
				for _ = 1, o.dies do w.step() end
				one.alive, at = false, {}
			end
			if not o.same then two = w.server() end
			local i = 0
			for _, id in o.turn and { BOB, ANN } or { ANN, BOB } do
				if not at[id] then
					w.at(o.back + 0.15 * i, function() come(id, two or one) end)
					i += 1
				end
			end
		end
		o.moments = w.run()
		for id, s in table.clone(at) do
			if w.here[id] then
				s.Profiles.step(w.now) -- what was settled while loading is saved now
				if s.Stock.all(me[id]) ~= s.Stock.coins(me[id]) then w.problem("some coins are still held") end
			end
			w.run()
			go(id)
			w.run()
			if w.here[id] then continue end
			come(id, w.server()) -- his saved game had not come. Now it does
			w.run()
			go(id)
			w.run()
		end

		-- everything is quiet. What stands in the store?
		local a, b, record = w.saved(ANN), w.saved(BOB), w.order[1] and w.record(w.order[1])
		local sold = record ~= nil and not record.off
		local function wrong(text) w.problem(text .. ". Record: " .. (record and Http:JSONEncode(record) or "none")) end
		if a.auction or next(a.buys) or b.auction or next(b.buys) then wrong("a note is left") end
		if a.lock or b.lock then wrong("a saved game is still locked") end
		if a.coins ~= 300 + (sold and GETS or 0) then wrong("Ann has " .. a.coins .. " coins") end
		if b.coins ~= 1000 - (sold and PAYS or 0) then wrong("Bob has " .. b.coins .. " coins") end
		if (a.items[UID] ~= nil) == sold or (b.items[UID] ~= nil) ~= sold then wrong("the thing: Ann " .. tostring(a.items[UID] ~= nil) .. ", Bob " .. tostring(b.items[UID] ~= nil)) end
		local item = a.items[UID] or b.items[UID]
		if not item or item.at ~= "back" or item.from ~= (sold and "auction" or "customer") or item.paid ~= (sold and PAYS or 70) or (next(item.tested) == nil) ~= sold then wrong("the thing has changed") end
		if said ~= nil and said ~= sold then wrong("the old server says sold = " .. tostring(said)) end
		local whose = bad and tonumber(string.match(bad, "^User_(%d)")) -- whose saved game had the trouble. Only when it could not be written the sale may be called off.
		local gaveUp = whose and (o.times == 5 or o.kind == "lost" and tell[whose] ~= nil) -- the last save of somebody who leaves is written without a lock. When its answer gets lost, Profiles cannot know that it was his own
		local sudden = o.dies or o.closes and o.n -- Roblox gives a closing server 30 seconds. When the store has trouble that is not always enough
		if not sold and not sudden and not gaveUp and (o.back or LATE) >= LATE then wrong("after the stamp leaving changes nothing, but the sale was called off") end
		for id = ANN, BOB do
			local news, want = w.news[id], ENDS[id][sold and 1 or 2]
			if #news > 1 or news[1] and news[1].text ~= want then wrong(NAMES[id] .. " hears: " .. Http:JSONEncode(news)) end
			if sold and not saw[id] and not news[1] then wrong(NAMES[id] .. " does not know that it was sold") end
			if tell[id] ~= nil and not sudden and (news[1] ~= nil) ~= tell[id] then wrong(NAMES[id] .. (tell[id] and " was away and hears nothing" or " knows it already and hears it again")) end
		end
		if sold and b.refunds ~= 1 then wrong("the refund was not counted") end
		if not sold and b.refunds ~= 0 then
			if not w.news[BOB][1] then wrong("a refund that nobody has paid was counted") end
			unpaid += 1 -- called off while loading, and Profiles.settle does not take it back. See the log at the end
		end
		worlds += 1
		sales += sold and 1 or 0
		if #w.wrong > 0 then
			o.moments = nil
			error(Http:JSONEncode(o) .. "\n" .. table.concat(w.wrong, "\n"), 0)
		end
		return sold
	end

	local LEAVE = { { leave = { ANN } }, { leave = { BOB } }, { leave = { ANN, BOB } }, { leave = { BOB, ANN }, turn = true }, { leave = { ANN, BOB }, same = true } }
	local EVENTS = { { dies = 0, back = 95 }, { dies = 0, back = 95, turn = true }, { leave = { ANN }, dies = 3, back = 0.2 }, { leave = { BOB }, dies = 3, back = 0.2, turn = true }, { leave = { ANN, BOB }, closes = true, back = LATE } } -- after 95 seconds the lock of a dead server is old
	for _, q in LEAVE do
		for _, back in { 0.2, LATE } do
			local event = table.clone(q)
			event.back = back
			table.insert(EVENTS, event)
		end
	end
	local function each(base) -- this trouble with the store, and then every event at every single moment
		play(base)
		for _, event in EVENTS do
			for after = 0, base.moments do
				local o = table.clone(event)
				for k, v in base do o[k] = v end
				o.after, o.moments = after, nil
				play(o)
			end
			t.breathe()
		end
	end

	local t0 = os.clock()
	local function lap(name) t.log(string.format("%s: %.1f s, %d worlds", name, os.clock() - t0, worlds)); t0 = os.clock() end
	t.test("an ordinary sale", function()
		for _, o in { {}, { slow = ANN }, { slow = BOB }, { busy = true } } do t.equal(play(o), true) end
	end)
	t.test("somebody leaves, the server dies or closes, at every moment", function()
		for _, base in { {}, { slow = ANN }, { slow = BOB }, { busy = true } } do each(base) end
	end)
	lap("calm")
	for n, name in { "the note of the seller", "the note of the buyer", "the record", "the first save afterwards", "the second save afterwards" } do
		t.test("no luck with the store at " .. name .. ", and at the same time everything else", function()
			for _, kind in { "fail", "lost", "late" } do each({ n = n, kind = kind, times = 1 }); each({ n = n, kind = kind, times = 5 }) end
		end)
		lap(name)
	end
	t.test("the same for the last saves, for loading and for the question on the new server", function()
		for n = 6, 10 do each({ n = n, kind = "lost", times = 5 }) end
	end)
	lap("later requests")

	---------------------------------------------------------------- several sales
	local function quiet(w, people, ...) -- everybody leaves, then he comes once more without any trouble, and that is what counts -> { [UserId] = saved game }
		for _, s in { ... } do for p in table.clone(s.Profiles.all()) do p.Parent = nil; w.spawn(s.Profiles.leave, p) end end
		w.run()
		local s, out = w.server(), {}
		for id = 1, people do w.spawn(s.Profiles.enter, player(id)) end
		w.run()
		for p in table.clone(s.Profiles.all()) do w.spawn(s.Profiles.leave, p) end
		w.run()
		for id = 1, people do out[id] = w.saved(id) end
		return out
	end
	t.test("two people buy from each other in the same moment, and one of them buys a third thing", function()
		for after = 0, 40 do -- after = the server dies then. The last ones: never
			local w = world(function() return 0.1 end, function() return nil end)
			w.begin(1, 500, { "a" }); w.begin(2, 500, { "b" }); w.begin(3, 500, { "c" })
			local s, people = w.server(), {}
			for id = 1, 3 do people[id] = player(id); w.spawn(s.Profiles.enter, people[id]) end
			w.run()
			local ann, bob, cat = people[1], people[2], people[3]
			sell(s, ann, bob, "a", { pays = 100, gets = 150 }); sell(s, bob, ann, "b", { pays = 200, gets = 230 }); sell(s, cat, bob, "c", { pays = 390, gets = 400 })
			t.equal({ s.Stock.coins(ann), s.Stock.coins(bob), s.Stock.all(bob) }, { 300, 10, 500 }, "what he owes is held")
			for _ = 1, after do w.step() end
			if after < 38 then
				s.alive = false
				w.at(95, function() end)
			end
			local got = quiet(w, 3, if s.alive then s else nil)
			local sold = {}
			for _, id in w.order do local r = w.record(id); if not r.off then sold[r.item.uid] = true end end
			t.equal(got[1].coins, 500 + (sold.a and 150 or 0) - (sold.b and 200 or 0)); t.equal(got[2].coins, 500 + (sold.b and 230 or 0) - (sold.a and 100 or 0) - (sold.c and 390 or 0)); t.equal(got[3].coins, 500 + (sold.c and 400 or 0))
			for uid, from in { a = 1, b = 2, c = 3 } do
				local to = sold[uid] and ({ a = 2, b = 1, c = 2 })[uid] or from
				for id = 1, 3 do t.equal(got[id].items[uid] ~= nil, id == to, uid .. " after " .. after) end
			end
			if s.alive then t.equal(sold, { a = true, b = true, c = true }) end
			t.equal(w.wrong, {})
		end
	end)
	t.test("a storm: five people sell to each other on servers that die and close", function()
		local count = { sold = 0, off = 0, crashes = 0, closed = 0 }
		for seed = 1, 6 do
			local dice, calm, over = Random.new(seed), false, false
			local function chance(k) return dice:NextNumber() < k end
			local function pick(list) return list[dice:NextInteger(1, #list)] end
			local w = world(function() return chance(0.03) and 5 or 0.05 + 0.3 * dice:NextNumber() end, function()
				if calm then return nil end
				return chance(0.07) and "fail" or chance(0.07) and "lost" or chance(0.03) and "late" or nil
			end)
			local deals, servers = {}, {} -- [sale] = { seller, buyer, uid, pays, gets }
			for id = 1, 5 do w.begin(id, 1000, { "x" .. id, "y" .. id }) end
			local function open()
				local s = w.server()
				local function step()
					if not s.alive then return end
					s.Profiles.step(w.now)
					w.at(1, step)
				end
				local function auction()
					if not s.alive or over then return end
					local sellers, buyers, pays = {}, {}, dice:NextInteger(5, 150)
					for p, data in s.Profiles.all() do
						if not s.Profiles.safe(p) then continue end
						if not data.auction and next(data.items) then table.insert(sellers, p) end
						if s.Stock.coins(p) >= pays then table.insert(buyers, p) end
					end
					local a, b = #sellers > 0 and pick(sellers), #buyers > 0 and pick(buyers)
					if a and b and a ~= b then
						local uids, gets, id = {}, pays + dice:NextInteger(0, 50), nil
						for uid in s.Stock.items(a) do table.insert(uids, uid) end
						table.sort(uids)
						local uid = pick(uids)
						sell(s, a, b, uid, { pays = pays, gets = gets }, function(sold)
							count[sold and "sold" or "off"] += 1
							local r = w.record(id)
							if sold ~= (r ~= nil and not r.off) then w.problem("done says another thing than the record") end
						end)
						id = s.Profiles.get(a).auction.sale
						deals[id] = { a.UserId, b.UserId, uid, pays, gets }
					end
					w.at(2 + dice:NextNumber() * 8, auction)
				end
				w.at(60 + dice:NextNumber() * 300, function()
					if over then return end
					servers[table.find(servers, s)] = open()
					if chance(0.5) then
						s.alive = false
						count.crashes += 1
						return
					end
					count.closed += 1
					for p in table.clone(s.Profiles.all()) do p.Parent = nil; w.spawn(s.Profiles.leave, p) end
					w.spawn(function()
						s.Store.flush(25)
						s.alive = false
					end)
				end)
				step()
				auction()
				return s
			end
			for i = 1, 2 do servers[i] = open() end
			local function live(id) -- he comes, plays, goes, and comes back somewhere else
				while not over do
					local s, p = pick(servers), player(id)
					w.spawn(s.Profiles.enter, p)
					w.sleep(pick({ 0.3, 3, 20, 60, 150 }) * (0.5 + dice:NextNumber()))
					p.Parent = nil
					if s.alive then w.spawn(s.Profiles.leave, p) end
					w.sleep(pick({ 0.1, 1, 10 }))
				end
			end
			for id = 1, 5 do w.spawn(live, id) end
			w.run(1500)
			over, calm = true, true
			w.run(400) -- the last ones go
			for _, s in servers do for p in table.clone(s.Profiles.all()) do p.Parent = nil; w.spawn(s.Profiles.leave, p) end end
			w.run(200)
			for _, s in servers do s.alive = false end
			local got = quiet(w, 5)

			local coins, owner, sum = {}, {}, 0
			for id = 1, 5 do coins[id], owner["x" .. id], owner["y" .. id] = 1000, id, id end
			for _, id in w.order do
				local r, q = w.record(id), deals[id]
				if r.off then continue end
				coins[q[1]] += q[5]; coins[q[2]] -= q[4]
				t.equal(owner[q[3]], q[1], "he sold what was not his")
				owner[q[3]] = q[2]
				sum += 1
			end
			for id = 1, 5 do
				t.equal(got[id].coins, coins[id], NAMES[id] .. ", seed " .. seed)
				t.equal({ got[id].auction, got[id].buys, got[id].lost }, { nil, {}, {} })
				for uid, item in got[id].items do
					t.equal({ owner[uid], item.uid }, { id, uid }, "seed " .. seed)
					owner[uid] = nil
				end
			end
			t.equal(owner, {}, "nothing is missing"); t.equal(w.wrong, {}, "seed " .. seed); t.ok(sum > 20, sum)
		end
		t.log("in the storm:", count)
		for name, n in count do t.ok(n > 5, name) end
	end)
	lap("several sales")

	---------------------------------------------------------------- the same with the store in memory, as all other tests use it
	local here = { Profiles = Profiles, Stock = Stock, Sales = Sales }
	local now, waited = 1e6, {}
	Profiles.time = function() return now end
	local function pause(seconds) table.insert(waited, seconds) end
	Stock.start()
	Profiles.start()
	local function enter(id, coins, uids) -- with a game of ours, or with the one that he has -> player, data
		if coins then Store.open("Players_v1"):update("User_" .. id, function() return savedGame(coins, uids) end) end
		local p = player(id)
		Profiles.enter(p)
		return p, Profiles.get(p)
	end
	local function fresh() -- -> Ann, Bob
		Profiles.crash()
		Store.memory()
		Sales.wait = pause
		table.clear(waited)
		return (enter(ANN, 300, { UID })), (enter(BOB, 1000, {}))
	end
	local function state(ann, bob)
		local a, b = Profiles.get(ann), Profiles.get(bob)
		return { coins = { Stock.all(ann), Stock.coins(ann), Stock.all(bob), Stock.coins(bob) }, has = Stock.get(ann, UID) and "Ann" or Stock.get(bob, UID) and "Bob" or "nobody", note = a.auction ~= nil, buys = b.buys, refunds = b.refunds }
	end
	t.test("who gets what", function()
		local ann, bob = fresh()
		local log, got = {}, nil
		local stops = { Bus.on("coins", function(p, by, why) table.insert(log, { p.Name, by, why }) end), Bus.on("stock", function(p, item, from, to) table.insert(log, { p.Name, item.uid, from or "", to or "" }) end) }
		local new = sell(here, ann, bob, UID, { pays = PAYS, gets = GETS }, function(sold, item)
			got = item
			table.insert(log, { "done", sold })
		end)
		for _, stop in stops do stop() end
		t.equal(log, { { "Ann", UID, "back", "" }, { "Ann", GETS, "auction" }, { "Bob", -PAYS, "auction" }, { "Bob", UID, "", "back" }, { "done", true } })
		t.equal(state(ann, bob), { coins = { 300 + GETS, 300 + GETS, 1000 - PAYS, 1000 - PAYS }, has = "Bob", note = false, buys = {}, refunds = 0 })
		new.at = "back"
		t.ok(got and got == Stock.get(bob, UID)); t.equal(got, new, "the way the buyer gets it")
		for id, coins in { 300 + GETS, 1000 - PAYS } do
			local _, data = Store.open("Players_v1"):read("User_" .. id)
			t.equal({ data.coins, data.auction, data.buys }, { coins, nil, {} }, "it is saved at once")
		end
	end)
	t.test("until it is decided nobody can spend these coins or sell this thing", function()
		local ann, bob = fresh()
		local answer, done
		Store.trouble = function(_, key)
			if string.sub(key, 1, 5) == "User_" then return end
			answer = coroutine.running()
			coroutine.yield()
		end
		sell(here, ann, bob, UID, { pays = 900, gets = 950, refund = true }, function(sold) done = sold end)
		t.equal(state(ann, bob), { coins = { 300, 300, 1000, 100 }, has = "nobody", note = true, buys = Profiles.get(bob).buys, refunds = 1 }, "the refund counts at once, or he could get a fourth one meanwhile")
		t.no(Stock.pay(bob, 101, "tool")); t.equal(Stock.why(bob, 101), "Some of your coins are busy. Try again in a moment!"); t.ok(Stock.pay(bob, 100, "tool"))
		t.equal(done, nil)
		task.spawn(answer)
		t.equal(done, true); t.equal(state(ann, bob), { coins = { 1250, 1250, 0, 0 }, has = "Bob", note = false, buys = {}, refunds = 1 })
	end)
	t.test("a saved game that cannot be written: everything is as before, and it can be sold another time", function()
		for id = ANN, BOB do
			for _, written in { false, true } do -- written = only the answer is lost
				local ann, bob = fresh()
				local done
				Store.trouble = function(_, key) if key == "User_" .. id then return "no answer", written end end
				sell(here, ann, bob, UID, { pays = PAYS, gets = GETS, refund = true }, function(sold) done = sold end)
				t.equal(done, false); t.equal(state(ann, bob), { coins = { 300, 300, 1000, 1000 }, has = "Ann", note = false, buys = {}, refunds = 0 })
				t.equal({ Stock.get(ann, UID).at, Stock.get(ann, UID).from, waited }, { "back", "customer", {} })
				Store.trouble = nil
				sell(here, ann, bob, UID, { pays = PAYS, gets = GETS, refund = true }, function(sold) done = sold end)
				t.equal(done, true); t.equal(state(ann, bob), { coins = { 300 + GETS, 300 + GETS, 1000 - PAYS, 1000 - PAYS }, has = "Bob", note = false, buys = {}, refunds = 1 })
			end
		end
	end)
	t.test("no answer for the record: it asks again every 10 seconds until it knows", function()
		for _, written in { false, true } do
			local ann, bob = fresh()
			local asked, done = 0, nil
			Store.trouble = function(_, key)
				if string.sub(key, 1, 5) == "User_" then return end
				asked += 1
				if asked <= 15 then return "no answer", written end
			end
			sell(here, ann, bob, UID, { pays = PAYS, gets = GETS }, function(sold) done = sold end)
			t.equal({ done, waited }, { true, { 10, 10, 10 } }); t.equal(state(ann, bob).has, "Bob")
		end
	end)
	t.test("the server dies at a request, both come back in any order, and then the old server goes on trying", function()
		local ends = { [true] = 0, [false] = 0 }
		for n = 1, 6 do -- a sale needs five requests
			for _, written in { false, true } do
				for _, order in { { ANN, BOB }, { BOB, ANN } } do
					local ann, bob = fresh()
					local asked, dead, old = 0, false, nil
					Store.trouble = function()
						asked += 1
						if asked == n then
							dead = true
							Profiles.crash()
						end
						if dead then return "the server is dead", written and asked == n end
					end
					Sales.wait = function()
						old = coroutine.running()
						coroutine.yield()
					end
					sell(here, ann, bob, UID, { pays = PAYS, gets = GETS, refund = true })
					if n == 6 then Profiles.crash() end
					Store.trouble = nil
					now += Config.SAVE.lock
					local data, people = {}, {}
					for _, id in order do people[id], data[id] = enter(id) end
					if old then task.spawn(old) end
					t.equal(old ~= nil, n == 3)
					local sold, note = data[BOB].items[UID] ~= nil, n .. (written and " written" or " failed")
					local want = state(people[ANN], people[BOB])
					want.refunds = nil
					t.equal(want, { coins = sold and { 300 + GETS, 300 + GETS, 1000 - PAYS, 1000 - PAYS } or { 300, 300, 1000, 1000 }, has = sold and "Bob" or "Ann", note = false, buys = {} }, note)
					if n ~= 3 or written then t.equal(sold, n >= 3, note) end
					for id = ANN, BOB do for _, q in data[id].news do t.equal(q.text, ENDS[id][sold and 1 or 2], note) end end
					ends[sold] += 1
				end
			end
		end
		t.equal(ends, { [true] = 14, [false] = 10 })
	end)
	t.test("a buyer without the coins is a mistake in the code: it stops before anything has changed", function()
		local ann, bob = fresh()
		Stock.hold(bob, "auction", 950)
		t.throws(function() sell(here, ann, bob, UID, { pays = 51, gets = 60, refund = true }) end)
		t.equal({ Profiles.get(ann).auction.sale, Profiles.get(bob).buys, Profiles.get(bob).refunds, Stock.coins(bob) }, { nil, {}, 0, 50 })
	end)
	Profiles.crash()
	t.equal(Bus.errors, 0)
	lap("in memory")
	t.log("worlds:", worlds, "sold:", sales, "called off:", worlds - sales)
	if unpaid > 0 then t.log("REPORT: in", unpaid, "worlds the sale was called off while loading, but the refund that nobody has paid still counts as one of his three (Profiles.settle)") end
end
