-- A calculator for tuning prices, not a check: coins per market day for different kinds of player, with the real Config, Catalog and Rules.
-- To try other numbers, write them into N (the names are explained by the lines that use N) or into Config. The answer is in the log:  bash Tools/lab.sh run Economy_Test 100
local Game = game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Catalog, Rules = require(Game.Config), require(Game.Catalog), require(Game.Rules)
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

	-- one player who stays in his shop. who = { finds = 0..1 or "tools", look = seconds, haggle = bool, odd = bool }. Returns coins a day, part of the fakes found, things on the shelves
	local function play(who, level, tools, days, seed, f)
		local rng, info, L, day = Random.new(seed), Config.SHOP[level], Config.DAY.LENGTH, 1
		local coins, rep, eye, rank, now = 0, Config.REP.start, 0, 1, 0
		local shelf, back, returns, line = {}, {}, {}, {}
		local tCustomer, wait, busy, done = 3, 0, HUGE, nil
		local fakes, found, onShelf = 0, 0, 0
		f = f or 1
		local function reputation(k) rep = math.clamp(rep + (k == "deal" and N.deal or Config.REP[k]), 0, Config.REP.most) end
		local function pull() return Config.REP.pull[1] + (Config.REP.pull[2] - Config.REP.pull[1]) * rep / 100 end
		local function eyes(n) local a = eye; eye += n; rank = Rules.rank(eye); for _, r in Config.RANKS do if a < r.at and r.at <= eye then coins += r.gift end end end
		local function wish(q) return level < Config.SHOPPERS.patient and 1 or Config.SHOPPERS.wanted[q.level] end
		local function pace() -- how fast the shoppers come, the same sum as in Shoppers
			local n = 0
			for _, q in shelf do n += wish(q) end
			return pull() * (n <= 1 and n or 1 + N.more * (n - 1))
		end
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
			local speed = pace()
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
				local rich, w = Config.REP.rich[1] + (Config.REP.rich[2] - Config.REP.rich[1]) * rep / 100, {}
				for l, d in Config.LEVELS do w[l] = d.bring[level] * (l == "Common" and 1 or rich) end
				table.insert(line, { q = make(rng, Rules.pick(rng, w), tools, rank), ready = now + Config.CUSTOMERS.walk })
				tCustomer = now + Rules.between(rng, Config.CUSTOMERS.every) / pull() / (m == 2 and (N.night or Config.CUSTOMERS.night) or 1)
			elseif now == tShopper then
				if #shelf > 0 then
					local w = {}
					for k, q in shelf do w[k] = wish(q) end
					local i = Rules.pick(rng, w)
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
				for i = 1, 3 do local a, b, e = play(r[2], level, r[3], 250, 100 * i + level); c += a / 3; d += b / 3; s += e / 3; t.breathe() end
				local new = Config.SHOP[level + 1]
				out ..= string.format("  L%d %5.0f (finds %2.0f%%, %.1f on the shelves%s)", level, c, 100 * d, s, new and string.format(", the next shop after %.0f days", new.price / c) or "")
			end
			t.log(out)
		end
	end)

	t.test("what a seller gets at the auction, 5 computer bidders", function()
		local rng = Random.new(5)
		local function show(kind)
			local V, id, sum, busted = 1500, ids.Epic[1], 0, 0
			for i = 1, 4000 do
				local limits, says = {}, 0
				for b = 1, Config.AUCTION.bidders do
					local right = rng:NextNumber() < Config.BOTS.right[kind]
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
				if kind ~= "real" and says > Config.AUCTION.bidders - says then busted += 1
				elseif top then sum += kind == "real" and math.max(top, math.min(top * (1 + Config.AUCTION.bonus), V * Config.AUCTION.bonusMost)) or top end
				if i % 500 == 0 then t.breathe() end
			end
			t.log(string.format("%-8s the seller gets %.2f V, busted %2.0f%%", kind, sum / 4000 / V, busted / 40))
		end
		for _, k in { "real", "Decent", "Good", "Perfect" } do show(k) end
	end)
end
