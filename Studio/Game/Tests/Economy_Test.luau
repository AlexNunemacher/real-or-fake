-- A calculator for tuning prices: coins per market day for different kinds of player, what a seller gets at the auction, and whole careers: on which day somebody who plays
-- 20 minutes a day builds his next shop. With the real Config, Catalog and Rules. The careers are a check too: that is the pace the game shall have.
-- To try other numbers, write them into N (the names are explained by the lines that use N) or into Config. The answer is in the log:  bash Tools/lab.sh run Economy_Test 100
local Game = game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Catalog, Rules, World = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(script.Parent.World)
	local ids = {}
	for _, id in Catalog.launch do local l = Catalog.items[id].level; ids[l] = ids[l] or {}; table.insert(ids[l], id) end
	local TOOL, HUGE = Config.TOOL_OF, 1e18
	local N = { sureUv = true, more = Config.SHOPPERS.more } -- what you want to try. These two are how the game does it today, the calculator does not know them by itself

	local function make(rng, level, tools, rank, noOdd)
		local id = Rules.one(rng, ids[level])
		local q = { id = id, V = Rules.price(id), seen = 0, hid = {}, k = 1, level = level }
		if rng:NextNumber() < Config.WEAR.chance then local kinds = { "dirty", "scratched" }; q.k = Rules.between(rng, Config.WEAR.kinds[Rules.one(rng, kinds)]) end
		local small = level == "Common" or level == "Rare"
		if tools.lamp and small and not noOdd and rng:NextNumber() < Config.ODD.chance then q.odd, q.seen, q.k = true, 1, 1
		elseif rng:NextNumber() < Config.LEVELS[level].fakes then
			local tier = Rules.pick(rng, Config.LEVELS[level].tiers)
			if tier == "Perfect" and not next(tools) then tier = "Good" end
			if tier == "Lazy" and rng:NextNumber() < Config.HARDER[rank] then tier = "Good" end
			local T = Config.TIERS[tier]
			local chance = N.hidden and N.hidden[tier] or T.hidden
			q.fake, q.seen = tier, rng:NextInteger(T.seen[1], T.seen[2])
			while true do
				local own = false
				for _, h in Config.HIDDEN do q.hid[h] = rng:NextNumber() < chance or nil; if q.hid[h] and tools[TOOL[h]] then own = true end end
				if tier ~= "Perfect" or own then break end
			end
			if T.uv and (not N.sureUv or (tools.lamp and small)) and rng:NextNumber() < T.uv then q.hid.uv = true end
		end
		q.worth = Rules.round(q.V * q.k)
		return q
	end
	local function chance(p) -- how likely a shopper buys at this part of the worth
		local L = Config.SHOPPERS.chance
		if p <= L[1][1] then return L[1][2] end
		for i = 2, #L do if p <= L[i][1] then local a, b = L[i - 1], L[i]; return a[2] + (b[2] - a[2]) * (p - a[1]) / (b[1] - a[1]) end end
		return 0
	end

	local function pull(rep) return Config.REP.pull[1] + (Config.REP.pull[2] - Config.REP.pull[1]) * rep / 100 end
	local function brings(level, rep) -- what the customers of a shop have with them: { [level of the thing] = weight }
		local rich, w = Config.REP.rich[1] + (Config.REP.rich[2] - Config.REP.rich[1]) * rep / 100, {}
		for l, d in Config.LEVELS do w[l] = d.bring[level] * (l == "Common" and 1 or rich) end
		return w
	end
	local function crowd(shelf, level) -- how many people want these things and can pay for them: each of them, together
		local w, all = {}, 0
		for i, q in shelf do w[i] = level < Config.SHOPPERS.patient and 1 or Config.SHOPPERS.wanted[q.level]; all += w[i] end
		return w, all
	end
	local function pace(shelf, level, rep) -- how fast the shoppers come, the same sum as in Shoppers
		local _, n = crowd(shelf, level)
		return pull(rep) * (n <= 1 and n or 1 + N.more * (n - 1))
	end

	-- one player who stays in his shop. who = { finds = 0..1 or "tools", look = seconds, haggle = bool, odd = bool }. Returns coins a day, part of the fakes found, things on the shelves
	local function play(who, level, tools, days, seed, f)
		local rng, info, L, day = Random.new(seed), Config.SHOP[level], Config.DAY.LENGTH, 1
		local coins, rep, eye, rank, now = 0, Config.REP.start, 0, 1, 0
		local shelf, back, returns, line = {}, {}, {}, {}
		local tCustomer, wait, busy, done = 3, 0, HUGE, nil
		local fakes, found, onShelf = 0, 0, 0
		f = f or 1
		local function reputation(k) rep = math.clamp(rep + (k == "deal" and N.deal or Config.REP[k]), 0, Config.REP.most) end
		local function eyes(n) local a = eye; eye += n; rank = Rules.rank(eye); for _, r in Config.RANKS do if a < r.at and r.at <= eye then coins += r.gift end end end
		wait = Rules.between(rng, Config.SHOPPERS.every)
		local function refill()
			while #shelf < info.slots and #back > 0 do
				local best = 1
				for i, q in back do if q.worth > back[best].worth then best = i end end
				local q = table.remove(back, best)
				table.insert(shelf, q)
			end
		end
		local function talk(q)
			local T, sees = 3, false
			if q.fake then
				if who.finds == "tools" then for h in q.hid do if tools[TOOL[h]] then sees = true end end else sees = rng:NextNumber() < who.finds end
				if sees then
					return T + who.look * 0.65 + 4, function()
						found += 1; eyes(Config.EYE[q.fake]); reputation("sent")
						coins += math.max(Config.HAGGLE.bountyLeast, Rules.round(q.V * Config.HAGGLE.bounty))
					end
				end
			elseif q.odd and who.odd then
				local price = Rules.round(q.V * Rules.between(rng, Config.HAGGLE.low) * Config.HAGGLE.flaw)
				return T + who.look + 8, function()
					if #back >= info.back then return end
					coins -= price; q.worth = q.V * Config.ODD.times; eyes(Config.EYE.odd); reputation("deal"); table.insert(back, q); refill()
				end
			end
			local k = who.haggle and q.k or 1
			local low, price = q.V * Rules.between(rng, Config.HAGGLE.low) * k, nil
			T += who.look
			if who.haggle then
				for _, x in { 0.56, 0.60, 0.62 } do T += 2.5; local o = Rules.round(q.V * k * x); if o >= low then price = o; break end end
			else -- offers 60% of V, then 62%, which is always enough
				T += 2.5; local o = Rules.round(q.V * 0.6); if o >= low then price = o else T += 2.5 end
			end
			price = price or math.ceil(low)
			return T, function()
				if #back >= info.back then return end
				coins -= price; reputation("deal"); table.insert(back, q); refill()
			end
		end
		local marks, m = { Config.DAY.SHOP + Config.DAY.BELL, L - Config.DAY.RESULTS, L }, 1
		while true do
			if busy == HUGE and line[1] then
				local at, T, fn = math.max(now, line[1].ready), talk(line[1].q)
				busy = at + T
				done = function() if line[1].q.fake then fakes += 1 end fn(); table.remove(line, 1); if line[1] then line[1].ready = math.max(line[1].ready, now + Config.CUSTOMERS.walk) end end
			end
			local tBack, iBack = HUGE, nil
			for i, r in returns do if r.at < tBack then tBack, iBack = r.at, i end end
			local tNew = #line < Config.CUSTOMERS.line and math.max(tCustomer, now) or HUGE
			local mark = (day - 1) * L + marks[m]
			local speed = pace(shelf, level, rep)
			local tShopper = speed > 0 and now + wait / speed or HUGE
			local nxt = math.min(mark, busy, tNew, tShopper, tBack)
			onShelf += #shelf * (nxt - now)
			wait -= (nxt - now) * speed
			now = nxt
			if now == mark then
				m += 1
				if m > 3 then m = 1; day += 1; if day > days then break end end
			elseif now == busy then busy = HUGE; done()
			elseif now == tNew then
				table.insert(line, { q = make(rng, Rules.pick(rng, brings(level, rep)), tools, rank), ready = now + Config.CUSTOMERS.walk })
				tCustomer = now + Rules.between(rng, Config.CUSTOMERS.every) / pull(rep) / (m == 2 and (N.night or Config.CUSTOMERS.night) or 1)
			elseif now == tShopper then
				if #shelf > 0 then
					local i = Rules.pick(rng, (crowd(shelf, level)))
					local q = shelf[i]
					if rng:NextNumber() < chance(f) then
						table.remove(shelf, i)
						if not q.fake then coins += Rules.round(q.worth * f); reputation("sold")
						elseif rng:NextNumber() < Config.SHOPPERS.notice[q.fake] then reputation("laugh"); coins += Rules.round(q.V * Config.FAKE_WORTH)
						else table.insert(returns, { at = now + Rules.between(rng, Config.SHOPPERS.back), q = q }) end -- the money is held until he comes back, so it never counts
						refill()
					end
				end
				wait = Rules.between(rng, Config.SHOPPERS.every)
			else
				local r = table.remove(returns, iBack)
				reputation("angry"); coins += Rules.round(r.q.V * Config.FAKE_WORTH)
			end

		end
		return coins / days, found / math.max(fakes, 1), onShelf / (days * L)
	end

	---------------------------------------------------------------- whole careers: he plays 20 minutes a day, and at night his shelves go on selling
	local gets = {} -- [kind] = what the computer bidders have paid for such a thing on many evenings, as part of its worth. 0 = nobody has bought it
	local ALL = { scale = true, book = true, lamp = true }
	local HANDS = 1.25 -- the hands of a real child are so much slower than those of the players in World
	local VISIT, LESSON = 1200, 240 -- seconds: so long he plays every day, and so long the lesson and his first two customers take

	-- how = World.KID or World.GUESS: how well he looks.  start = what he has after the lesson: { coins, eye, things, clock = second of the market day, easy = all computer bidders believe his first own fake }
	-- -> his coins and his tools at the end of the first day, { [shop level] = the day on which he builds it }
	local function career(how, start, days, seed)
		local rng, built, easy, first, owns = Random.new(seed), {}, start.easy, 0, 0
		local coins, eye, rank, rep, level, tools = start.coins, start.eye, 1, Config.REP.start, 1, {}
		local shelf, back, fakes, angry = {}, {}, {}, {} -- fakes = proven ones.  angry = { { at, q } }: buyers who come back
		local clock, line, come, wait, paid, repaid = 0, 1, 0, 30, 0, 0 -- line = customers at his counter.  come, wait = until the next customer, the next shopper.  paid, repaid = so many fakes the market has paid, at the shelf and at the auction
		for _, q in start.things do table.insert(q.proven and fakes or back, table.clone(q)) end
		local function reputation(k) rep = math.clamp(rep + Config.REP[k], 0, Config.REP.most) end
		local function eyes(n)
			for _, r in Config.RANKS do if eye < r.at and eye + n >= r.at then coins += r.gift end end
			eye += n; rank = Rules.rank(eye)
		end
		local function sees(q) -- one of the visible mistakes
			for _ = 1, q.seen do if rng:NextNumber() < how.see then return true end end
			return false
		end

		local function shopper(away) -- one of them looks at the shelves
			local each, all = crowd(shelf, level)
			if not shelf[1] or away and rng:NextNumber() >= all then return end
			local i = Rules.pick(rng, each)
			local q = shelf[i]
			if rng:NextNumber() >= chance(q.price / q.worth) then return end
			table.remove(shelf, i)
			if not q.fake then coins += q.price; reputation("sold")
			elseif away then table.insert(fakes, q)
			elseif rng:NextNumber() < Config.SHOPPERS.notice[q.fake] then reputation("laugh"); table.insert(fakes, q)
			else table.insert(angry, { at = clock + Rules.between(rng, Config.SHOPPERS.back), q = q }) end
		end
		local function pass(seconds) -- time goes by, the shelves sell and customers come
			local at = clock % Config.DAY.LENGTH
			local show = at >= Config.DAY.SHOP and at < Config.DAY.LENGTH - Config.DAY.RESULTS
			clock += seconds
			wait -= seconds * pace(shelf, level, rep)
			while wait <= 0 do wait += Rules.between(rng, Config.SHOPPERS.every); shopper() end
			while angry[1] and clock >= angry[1].at do
				local q = table.remove(angry, 1).q
				reputation("angry"); table.insert(fakes, q)
				if paid < Config.RESCUE.back then paid += 1; coins += math.min(q.price, Config.RESCUE.backMost) end
			end
			come -= seconds * pull(rep) * (show and Config.CUSTOMERS.night or 1)
			while come <= 0 do come += Rules.between(rng, Config.CUSTOMERS.every); line = math.min(line + 1, Config.CUSTOMERS.line) end
		end
		local function serve() -- one customer -> seconds
			local q = make(rng, Rules.pick(rng, brings(level, rep)), tools, rank, true)
			local seconds, found, k = Config.CUSTOMERS.walk + (5 * how.look + how.rest) * HANDS, sees(q), q.k < 1 and rng:NextNumber() < how.see and q.k or 1
			for _ = 2, Config.HAGGLE.hearts do if rng:NextNumber() < how.wrong * 2 then k *= Config.HAGGLE.miss end end -- he points at something that is fine, but never with his last heart
			for what, tool in TOOL do if tools[tool] then seconds += 2; found = found or q.hid[what] and rng:NextNumber() < 0.95 end end
			if found then
				coins += math.max(Rules.round(q.V * Config.HAGGLE.bounty), Config.HAGGLE.bountyLeast)
				eyes(Config.EYE[q.fake]); reputation("sent")
				return seconds + 3
			end
			local ask, low = q.V * Rules.between(rng, Config.HAGGLE.ask) * k, q.V * Rules.between(rng, Config.HAGGLE.low) * k
			for _ = 1, 2 do
				if rng:NextNumber() >= how.haggle then continue end
				seconds += 1.5
				if ask * 0.88 >= low then ask *= 0.88 break end
				ask -= (ask - low) * Rules.between(rng, Config.HAGGLE.step)
			end
			ask = Rules.round(ask)
			if ask <= coins and ask <= q.V * how.pay and #back + #fakes < Config.SHOP[level].back then coins -= ask; table.insert(back, q) end
			return seconds + 1.5
		end
		local function sell(q) -- his own thing at the stage. Best a proven fake
			local small = q.level == "Common" or q.level == "Rare"
			local part = Rules.one(rng, gets[q.fake and (easy and small and "easy" or q.fake) or "real"])
			if q.fake then coins += Rules.round(q.V * Config.FAKE_WORTH); easy = easy and not small -- one day the trophy goes into the bin
			elseif part == 0 then table.insert(back, q)
			elseif not q.won then part = math.max(part, math.min(part * (1 + Config.AUCTION.bonus), Config.AUCTION.bonusMost)) end
			coins += Rules.round(q.worth * part)
		end
		local function lot(special, purse) -- something of the game: he calls, and bids up to 90% of what it is worth -> was he right, what he has paid
			local q = make(rng, Rules.pick(rng, special and Config.AUCTION.special or Config.AUCTION.house), ALL, 1, true)
			local fake = sees(q)
			for _, what in { "weight", "serial" } do fake = fake or q.hid[what] and rng:NextNumber() < 0.9 or false end -- his two tests
			if rng:NextNumber() < how.wrong * 2 then fake = not fake end
			local right = fake == (q.fake ~= nil)
			if right then eyes(special and Config.EYE.special or Config.EYE.call) end
			if fake then return right, 0 end
			local best, says = 0, 0
			for _ = 2, Config.AUCTION.bidders do
				local real = (rng:NextNumber() < Config.BOTS.right[q.fake or "real"]) == (q.fake == nil)
				if not real then says += 1 end
				best = math.max(best, Rules.between(rng, real and Config.BOTS.believes or Config.BOTS.doubts))
			end
			local price = Rules.round(q.worth * math.max(best * (1 + Config.AUCTION.step), Config.AUCTION.start))
			if price > math.min(purse, q.V * 0.9) or q.fake and says > Config.AUCTION.bidders - says then return right, 0 end
			coins -= price; q.won = true
			if q.fake and repaid < Config.AUCTION.refunds then repaid += 1; coins += math.min(price, Config.AUCTION.refundMost) end
			table.insert(q.fake and fakes or back, q)
			return right, price
		end
		local function evening()
			local purse, row, own = coins * Config.AUCTION.half, 0, table.remove(fakes[1] and fakes or back, 1)
			for n = 1, Config.LOT.COUNT do
				local right, price = true, 0
				if n == 1 and own then sell(own) else right, price = lot(n == Config.LOT.COUNT, purse) end
				purse -= price
				row = right and row + 1 or 0
				if row > 0 then coins += Config.AUCTION.row[math.min(row, #Config.AUCTION.row)] end
			end
		end
		local function home() -- fills the shelf, empties the bin, and buys what the goal on his screen says -> has he built the next shop?
			while #shelf < Config.SHOP[level].slots and back[1] do
				local q = table.remove(back)
				q.price = Rules.round(q.worth * Rules.one(rng, Config.PRICE.choices))
				table.insert(shelf, q); pass(1.5 * HANDS)
			end
			while #back + #fakes > Config.SHOP[level].back - 2 and fakes[2] do coins += Rules.round(table.remove(fakes).V * Config.FAKE_WORTH) end
			for _, tool in Config.TOOLS do
				if tools[tool.id] then continue end
				if coins >= tool.price + 150 then coins -= tool.price; tools[tool.id] = true end -- he always keeps some coins for his customers
				return false
			end
			local shop = Config.SHOP[level + 1]
			if not shop or coins < shop.price + 200 then return false end
			coins -= shop.price; level += 1
			return true
		end

		for day = 1, days do
			clock = day == 1 and start.clock or rng:NextNumber() * Config.DAY.LENGTH -- he comes in the middle of some market day
			local stop, seen = clock + VISIT - (day == 1 and LESSON or 0), nil
			line, come = 1, 0
			local x = make(rng, "Common", ALL, 1, true) -- the Fake of the Day
			if sees(x) == (x.fake ~= nil) and rng:NextNumber() >= how.wrong * 2 then coins += Config.DAILY.right; eyes(Config.EYE.daily) else coins += Config.DAILY.wrong end
			while clock < stop do
				if home() then built[level] = day end
				if coins < Config.RESCUE.below and not shelf[1] and not back[1] then coins += Config.RESCUE.gift end
				local at, today = clock % Config.DAY.LENGTH, clock // Config.DAY.LENGTH
				if at >= Config.DAY.SHOP and at < Config.DAY.SHOP + Config.DAY.BELL and seen ~= today then -- the bell rings and his hands are free
					seen = today
					if rng:NextNumber() < how.goes then evening(); pass(Config.DAY.LENGTH - at) continue end
				end
				if line > 0 then line -= 1; pass(serve()) else pass(5) end
			end
			if day == 1 then first = coins; for _ in tools do owns += 1 end end
			if level == #Config.SHOP then break end
			for _, a in angry do table.insert(fakes, a.q) end
			table.clear(angry)
			for _ = 1, Config.SHOPPERS.awayMost do shopper(true) end -- the night
		end
		return first, owns, built
	end

	local function thing(more) local q = { level = "Common", V = 100, k = 1, worth = 100, seen = 0, hid = {} }; for k, v in more do q[k] = v end return q end
	-- after the lesson he has the reward for the robot, a card sold with profit, two right calls, his own fake sold to the computer bidders, and the shoe with the scratches ...
	local before = { coins = Config.START.coins + 10 + 30 + 30 + 80 - 64, eye = 7, clock = 0, things = { thing({ k = 0.79, worth = 79 }) } }
	-- ... and since 2026-12-26 also the gift, the robot that he has won, a fake that he keeps for his first real auction, and that auction comes soon
	local now = { coins = before.coins + Config.START.gift - 25 - 5, eye = 12, clock = Config.DAY.SHOP - Config.DAY.SOON, easy = true, things = { before.things[1], thing({ won = true }), thing({ fake = "Good", proven = true }) } }

	t.test("coins per market day, player stays in his shop", function()
		local lamp, all, none = { lamp = true }, { scale = true, lamp = true, book = true }, {}
		local rows = {
			{ "buys everything for 60 to 62%", { finds = 0, look = 0 }, none },
			{ "finds 60% of the fakes", { finds = 0.6, look = 16 }, none },
			{ "sharp, only his eyes", { finds = 1, look = 12, haggle = true }, none },
			{ "never looks, only the lamp button", { finds = "tools", look = 6, haggle = true }, lamp },
			{ "never looks, only the 3 tool buttons", { finds = "tools", look = 6, haggle = true }, all },
			{ "sharp with lamp and Factory Errors", { finds = 1, look = 12, haggle = true, odd = true }, lamp },
		}
		for _, r in rows do
			local out = r[1] .. ":"
			for level, shop in Config.SHOP do
				local c, d, s = 0, 0, 0
				for i = 1, 2 do local a, b, e = play(r[2], level, r[3], 60, 100 * i + level); c += a / 2; d += b / 2; s += e / 2; t.breathe() end
				local new = Config.SHOP[level + 1]
				out ..= string.format("  L%d %5.0f (finds %2.0f%%, %.1f on the shelves%s)", level, c, 100 * d, s, new and string.format(", the next shop after %.0f days", new.price / c) or "")
			end
			t.log(out)
		end
	end)

	t.test("what a seller gets at the auction, 5 computer bidders", function()
		local rng = Random.new(5)
		local function show(kind) -- easy = his first own fake: all of them believe it
			local V, id, sum, busted = 1500, ids.Epic[1], 0, 0
			gets[kind] = {}
			for i = 1, 1000 do
				local limits, says = {}, 0
				for b = 1, Config.AUCTION.bidders do
					local right = rng:NextNumber() < (Config.BOTS.right[kind] or 0)
					local real = right == (kind == "real")
					if not real then says += 1 end
					limits[b] = V * Rules.between(rng, real and Config.BOTS.believes or Config.BOTS.doubts)
				end
				local top, who, now, ends, added = nil, nil, Rules.between(rng, Config.BOTS.every), Config.LOT.BID, 0
				while now <= ends do
					local small, big = Rules.nextBids(id, top)
					if not small then break end
					local can = {}
					for b, l in limits do if b ~= who and l >= small then table.insert(can, b) end end
					if #can > 0 then
						who = Rules.one(rng, can); top = limits[who] >= big and big or small
						if ends - now < Config.LOT.LATE and added < Config.LOT.LATE_MOST then local x = math.min(Config.LOT.LATE - (ends - now), Config.LOT.LATE_MOST - added); ends += x; added += x end
					end
					now += Rules.between(rng, Config.BOTS.every)
				end
				if kind ~= "real" and says > Config.AUCTION.bidders - says then busted += 1; top = nil
				elseif top then sum += kind == "real" and math.max(top, math.min(top * (1 + Config.AUCTION.bonus), V * Config.AUCTION.bonusMost)) or top end
				table.insert(gets[kind], (top or 0) / V) -- without the bonus
				if i % 500 == 0 then t.breathe() end
			end
			t.log(string.format("%-8s the seller gets %.2f V, busted %2.0f%%", kind, sum / 1000 / V, busted / 10))
		end
		for _, k in { "real", "easy", "Lazy", "Decent", "Good", "Perfect" } do show(k) end
	end)

	t.test("the first visit and the first night on the real server: with these coins the careers begin", function()
		local w, how, MANY = World.new(t, { seed = 8 }), table.clone(World.KID), 6
		how.goes, how.tools = 1, false
		local coins, eye, me = 0, 0, nil
		for i = 1, MANY do
			if me then w:leave(me); w:run(1) end
			me = w:beginner("New" .. i, how)
			me.done.daily = true -- no Fake of the Day in between, the careers count it by themselves
			local came = w.now
			while me.data.first.guests < 2 and w.now - came < 300 do w:run(1) end
			t.equal({ me.data.tut, me.data.first.guests }, { Config.LEARNED, 2 }, "he is stuck")
			coins += me.data.coins / MANY; eye += me.data.eye / MANY
		end
		t.log("after the first two customers", { coins = coins, eye = eye })
		t.near(coins, now.coins, 40); t.near(eye, now.eye, 4)
		w:run(Config.DAY.SOON + Config.DAY.BELL + 60) -- his first real auction comes soon, and there he sells the fake
		t.equal({ me.data.first.believed, me.data.extra.sales }, { true, 1 })
		me = w:night(10)[me.player.Name]; w:run(5) -- World:check has an eye on every coin and every thing
		t.equal({ me.away.hours, me.data.tut, me.data.extra.nights }, { 10, Config.LEARNED, 0 }, "he went home before the end of the show")
		t.equal(w.m.Bus.errors, 0)
	end)

	t.test("careers: on which day the next shop comes", function()
		local MANY, DAYS = 24, 45
		local function row(name, how, start) -- -> { [shop level] = the day on which half of them have it }
			local coins, tools, days, half = 0, 0, {}, {}
			for i = 1, MANY do
				local first, owns, built = career(how, start, DAYS, 7000 + i)
				coins += first / MANY; tools += owns / MANY
				for s = 2, #Config.SHOP do days[s] = days[s] or {}; table.insert(days[s], built[s] or DAYS + 1) end
				t.breathe()
			end
			local out = string.format("%-17s %3.0f coins and %.1f tools after the first day", name, coins, tools)
			for s, list in days do
				table.sort(list); half[s] = list[MANY // 2]
				out ..= string.format(", %s: day %d (most of them %d to %d)", Config.SHOP[s].name, half[s], list[MANY // 8], list[MANY - MANY // 8])
			end
			t.log(out)
			return half
		end
		local harder, at = Config.HARDER[2], Config.RANKS[2].at
		for _, who in { "careful", "careless" } do
			local how = who == "careful" and World.KID or World.GUESS
			Config.HARDER[2], Config.RANKS[2].at = 0.25, 60
			row(who .. ", before", how, before)
			Config.HARDER[2], Config.RANKS[2].at = harder, at
			local days = row(who .. ", now", how, now)
			if who == "careful" then -- wanted: the second shop on day 4 to 6, the last one on day 18 to 24. The calculator can be wrong by a day
				t.ok(days[2] >= 3 and days[2] <= 7, "Corner Shop on day " .. days[2]); t.ok(days[4] >= 17 and days[4] <= 25, "Gallery on day " .. days[4])
			end
		end
	end)
end
