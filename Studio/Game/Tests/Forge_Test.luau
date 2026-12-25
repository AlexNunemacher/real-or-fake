-- Forge: what must be true for every item, all shares against Config, the fair rule, the odd things of the Catalog, strange lists, and that tests and flaws tell the truth and nothing more
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Catalog, Rules = require(Game.Config), require(Game.Catalog), require(Game.Rules)
	local Forge, Fake = require(Server.Forge), require(script.Parent.Fake)
	local ALL, CUSTOMERS = { scale = true, lamp = true, book = true }, 20000
	local launch = {}
	for _, id in Catalog.launch do launch[id] = true end
	local WORDS = { tier = true, eyes = true } -- all that may stand in item.fake
	for _, list in { Config.SEEN, Config.HIDDEN } do for _, what in list do WORDS[what] = true end end

	---------------------------------------------------------------- how a player finds out
	local function seen(item) -- so many mistakes can be seen
		local n = 0
		for _, what in Config.SEEN do if item.fake and item.fake[what] or item.odd == what then n += 1 end end
		return n
	end
	local function small(item) return Catalog.items[item.id].level == "Common" or Catalog.items[item.id].level == "Rare" end -- only these can be Factory Errors
	local function right(item, what) -- he compares what the tool shows with the Guidebook
		local q, value = Catalog.items[item.id], Forge.read(item, what)
		if what == "weight" then return value == Rules.weight(q.weight[1]) end
		if what == "uv" then return value.mark == q.uv.mark and value.at == q.uv.at end
		if q.serial[1] == "" then return value == "" end
		return string.match(value, "^(.*)%-%d%d%d%d%d$") == q.serial[1]
	end
	local function provable(item, tools)
		if seen(item) > 0 then return true end
		for tool, what in Config.FINDS do if tools[tool] and not right(item, what) then return true end end
		return false
	end

	-- true for every item, wherever it comes from. dark = a customer brings it to somebody without a UV lamp
	local function sound(item, dark)
		local q, fake, w = Catalog.items[item.id], item.fake, item.wear
		t.ok(#item.uid == 10 and string.match(item.uid, "^%w+$"), "uid")
		t.ok(item.at == "back" and next(item.tested) == nil and item.state == nil, "a new item")
		local n, flaws = seen(item), Forge.flaws(item)
		if fake then
			local seenBy = Config.TIERS[fake.tier].seen
			t.ok(n >= seenBy[1] and n <= seenBy[2], "number of visible mistakes")
			for k, v in fake do t.ok(WORDS[k] and (k == "tier" or k == "uv" or v == true), "strange word in fake") end
			t.ok(fake.uv == nil or q.uv.wrong[fake.uv], "a mark that does not exist")
			t.ok(next(flaws), "a fake with nothing wrong")
			t.equal(item.odd, nil, "fake and Factory Error")
		elseif not item.odd then t.equal(flaws, {}, "a real one") end
		for what in flaws do t.ok(WORDS[what], "strange word in flaws") end
		for _, what in Config.SEEN do
			local bad = fake and fake[what] or item.odd == what
			t.ok((flaws[what] ~= nil) == (bad and true or false) and (not bad or fake and fake.eyes or flaws[what] == q[what][2]), "flaws, visible")
		end
		for _, what in Config.HIDDEN do
			local _, wrong = Forge.read(item, what)
			t.ok(wrong == not right(item, what) and wrong == (flaws[what] ~= nil) and wrong == (fake ~= nil and fake[what] ~= nil), "flaws, hidden")
		end
		if item.odd then t.ok(n == 1 and right(item, "uv"), "a Factory Error has one visible mistake and a right mark")
		elseif small(item) and not dark then t.no(n == 1 and right(item, "uv"), "this fake looks like a Factory Error") end
		if w then
			local range = Config.WEAR.kinds[w.kind]
			t.ok(range and w.k >= range[1] and w.k <= range[2] and w.seed % 1 == 0, "wear")
		end
		return item
	end

	---------------------------------------------------------------- shares
	local function share(got, n, want, note) t.near(got / math.max(n, 1), want, 4.5 * math.sqrt(want * (1 - want) / math.max(n, 1)) + 1e-9, note) end
	local function percent(got, n, want) return string.format("%.1f%% (%.1f)", 100 * got / math.max(n, 1), 100 * want) end
	local function add(list, key) list[key] = (list[key] or 0) + 1 end
	local function parts(weights) -- { a = 3, b = 1 } -> { a = 0.75, b = 0.25 }
		local sum, out = 0, {}
		for _, w in weights do sum += w end
		for k, w in weights do out[k] = w / sum end
		return out
	end
	local function tiersOf(level, rank, tools) -- what Config says about the fakes of a level
		local p = parts(Config.LEVELS[level].tiers)
		local better = (p.Lazy or 0) * Config.HARDER[rank]
		local out = { Lazy = (p.Lazy or 0) - better, Decent = p.Decent or 0, Good = (p.Good or 0) + better, Perfect = p.Perfect or 0 }
		if next(tools) == nil then out.Good += out.Perfect; out.Perfect = 0 end
		return out
	end

	for i, o in {
		{ level = 1, tools = {}, rank = 1, rich = 1 },
		{ level = 1, tools = { scale = true }, rank = 2, rich = 0.7 },
		{ level = 1, tools = { lamp = true }, rank = 3, rich = 1.5 },
		{ level = 1, tools = ALL, rank = 1, rich = 1 },
		{ level = 2, tools = { book = true }, rank = 4, rich = 1 },
		{ level = 2, tools = {}, rank = 5, rich = 1.5 },
		{ level = 2, tools = ALL, rank = 5, rich = 1.5 },
	} do
		local names = {}
		for tool in o.tools do table.insert(names, tool) end
		table.sort(names)
		local title = string.format("%d customers, shop %d, rank %d, rich %.1f, tools: %s", CUSTOMERS, o.level, o.rank, o.rich, #names > 0 and table.concat(names, " ") or "none")
		t.test(title, function()
			local rng = Random.new(100 + i)
			local last, levels, ids, fakes, tiers, kinds, worn, odd, single, marked = nil, {}, {}, {}, {}, {}, 0, 0, 0, 0
			for _ = 1, CUSTOMERS do
				local item = sound(Forge.customer(rng, { level = o.level, tools = o.tools, rich = o.rich, rank = o.rank, last = last }), not o.tools.lamp)
				local level = Catalog.items[item.id].level
				t.ok(launch[item.id], "not in the game yet")
				t.ok(item.id ~= last, "the same thing twice in a row")
				t.ok(not item.fake or provable(item, o.tools), "nobody can prove this fake")
				last = item.id
				add(levels, level); add(ids, item.id)
				if item.fake then add(fakes, level); tiers[level] = tiers[level] or {}; add(tiers[level], item.fake.tier) end
				if item.fake and small(item) and seen(item) == 1 then single += 1; marked += item.fake.uv and 1 or 0 end
				if item.wear then worn += 1; add(kinds, item.wear.kind) end
				if item.odd then odd += 1; t.ok(o.tools.lamp and small(item), "a Factory Error for the wrong one") end
				t.breathe()
			end
			local weights, text = {}, {}
			for level, q in Config.LEVELS do weights[level] = q.bring[o.level] * (level == "Common" and 1 or o.rich) end
			local want, could, all = parts(weights), (levels.Common or 0) + (levels.Rare or 0), { got = {}, want = {}, n = 0, fakes = 0 }
			for _, level in Config.LEVEL_ORDER do
				local n, f = levels[level] or 0, fakes[level] or 0
				share(n, CUSTOMERS, want[level], level)
				if n > 0 then
					local real = o.tools.lamp and (level == "Common" or level == "Rare") and 1 - Config.ODD.chance or 1
					share(f, n, Config.LEVELS[level].fakes * real, "fakes " .. level)
					all.fakes += want[level] * Config.LEVELS[level].fakes * real
					for tier, p in tiersOf(level, o.rank, o.tools) do
						local got = tiers[level] and tiers[level][tier] or 0
						share(got, f, p, level .. " " .. tier)
						all.got[tier], all.want[tier] = (all.got[tier] or 0) + got, (all.want[tier] or 0) + p * f
					end
					all.n += f
					table.insert(text, level .. " " .. percent(n, CUSTOMERS, want[level]))
					local list = 0
					for id in launch do if Catalog.items[id].level == level then list += 1 end end
					for id in launch do if Catalog.items[id].level == level then share(ids[id] or 0, n, 1 / list, id) end end
				end
			end
			share(worn, CUSTOMERS, Config.WEAR.chance, "worn")
			for kind in Config.WEAR.kinds do share(kinds[kind], worn, 0.5, kind) end
			share(odd, could, o.tools.lamp and Config.ODD.chance or 0, "Factory Errors")
			share(marked, single, o.tools.lamp and 1 or Config.TIERS.Good.hidden, "wrong marks, when one mistake is visible")
			table.insert(text, "  fakes " .. percent(all.n, CUSTOMERS, all.fakes))
			t.log(title .. "   found (wanted):")
			for _, tier in { "Lazy", "Decent", "Good", "Perfect" } do table.insert(text, tier .. " " .. percent(all.got[tier] or 0, all.n, (all.want[tier] or 0) / all.n)) end
			t.log("    " .. table.concat(text, "  ") .. "  worn " .. percent(worn, CUSTOMERS, Config.WEAR.chance) .. "  odd " .. string.format("%.2f%% (%.2f)", 100 * odd / could, o.tools.lamp and 100 * Config.ODD.chance or 0)
				.. "  one mistake and a wrong mark " .. percent(marked, single, o.tools.lamp and 1 or Config.TIERS.Good.hidden))
		end)
	end

	t.test("hidden mistakes of every kind of fake", function()
		local rng, n = Random.new(9), 4000
		for tier, q in Config.TIERS do
			for _, o in { { level = "Common" }, { level = "Rare" }, { level = "Epic" }, { level = "Common", dark = true } } do
				local got = {}
				for _ = 1, n do
					local item = sound(Forge.make(rng, { level = o.level, dark = o.dark, fake = true, tier = tier, tools = ALL }), o.dark)
					t.equal(item.fake.tier, tier)
					for _, what in Config.HIDDEN do if item.fake[what] then add(got, what) end end
					t.breathe()
				end
				for _, what in Config.HIDDEN do
					local want = q.hidden
					if tier == "Perfect" then want += (1 - q.hidden) ^ 3 / 3 end -- when chance finds nothing, one of the three has to be wrong
					if what == "uv" and q.seen[2] == 1 and o.level ~= "Epic" and not o.dark then want = 1 end -- or it would look like a Factory Error
					share(got[what] or 0, n, want, table.concat({ tier, o.level, o.dark and "dark" or "", what }, " "))
				end
			end
		end
	end)
	t.test("a Perfect one shows itself to the only tool he has", function()
		local rng = Random.new(10)
		for tool, what in Config.FINDS do
			for _ = 1, 500 do
				local item = sound(Forge.make(rng, { fake = true, tier = "Perfect", tools = { [tool] = true } }))
				t.ok(item.fake.tier == "Perfect" and item.fake[what], tool)
			end
		end
		for _ = 1, 500 do t.equal(sound(Forge.make(rng, { fake = true, tier = "Perfect", tools = {} })).fake.tier, "Good") end
		for _ = 1, 500 do t.equal(sound(Forge.make(rng, { fake = true, tier = "Perfect", tools = { scale = false } })).fake.tier, "Good") end
	end)
	t.test("a customer when only the shop is known", function()
		local rng = Random.new(11)
		for _ = 1, 500 do
			local item = sound(Forge.customer(rng, { level = 1 }), true)
			t.ok(not item.odd and (not item.fake or seen(item) > 0), "somebody without tools")
		end
	end)

	---------------------------------------------------------------- the fair rule, not with many tries but with everything that is possible
	local function sets(words) -- { "a", "b" } -> { {}, { "a" }, { "b" }, { "a", "b" } }
		local all = { {} }
		for _, word in words do
			for i = 1, #all do
				local more = table.clone(all[i])
				table.insert(more, word)
				table.insert(all, more)
			end
		end
		return all
	end
	local function everyRow(make) -- calls make with dice that show only the lowest and the highest number, until every row of the two was there
		local row = {}
		repeat
			local n = 0
			make({ NextNumber = function()
				n += 1
				if n <= 10 then return 0 end -- these are for the uid
				row[n - 10] = row[n - 10] or 0
				return row[n - 10]
			end })
			while row[#row] == 0.999 do table.remove(row) end
			if row[1] then row[#row] = 0.999 end
		until not row[1]
	end
	t.test("the fair rule: every fake that is possible, for every set of tools", function()
		local places = { { tools = {} }, {} } -- a stall, the auction
		for _, own in sets({ "scale", "lamp", "book" }) do -- and a customer, for somebody who has these tools
			local tools = {}
			for _, tool in own do tools[tool] = true end
			table.insert(places, { tools = tools, dark = not tools.lamp })
		end
		local n, robots = 0, {}
		for _, id in Catalog.launch do
			for _, mistakes in sets(Config.SEEN) do
				for _, o in places do
					everyRow(function(rng)
						local item = Forge.make(rng, { id = id, fake = true, seen = mistakes, tools = o.tools, dark = o.dark, wear = false })
						n += 1
						t.ok(provable(item, o.tools or ALL), "nobody can prove this fake")
						t.no(small(item) and not o.dark and seen(item) == 1 and right(item, "uv"), "this fake looks like a Factory Error")
						if id == "boltbot" and not o.tools then
							local words = {}
							for word, v in item.fake do table.insert(words, word .. tostring(v)) end
							table.sort(words)
							robots[table.concat(words)] = true
						end
					end)
				end
				t.breathe()
			end
			for _, what in Config.SEEN do everyRow(function(rng) sound(Forge.make(rng, { id = id, odd = what, wear = false })) end) end
		end
		local different = 0
		for _ in robots do different += 1 end
		-- a mark can be right, missing or in the wrong place. 11 sets with more than one visible mistake: weight 2 x serial 2 x mark 3.
		-- 4 sets with one: 2 x 2 x 2, the mark is never right. None visible: 2 x 2 x 3, but not the one where nothing is wrong
		t.equal(different, 11 * 12 + 4 * 8 + 12 - 1, "every robot that the rule allows was there, and no other one")
		t.log(n .. " fakes, " .. different .. " different ones of the robot")
	end)

	---------------------------------------------------------------- the other places where items come from
	local function many(n, seed, make, look) -- shares of the levels
		local rng, levels = Random.new(seed), {}
		for _ = 1, n do
			local item = sound(make(rng))
			t.ok(launch[item.id], "not in the game yet")
			t.no(item.odd, "a Factory Error")
			if look then look(item) end
			add(levels, Catalog.items[item.id].level)
			t.breathe()
		end
		return levels
	end
	local function none(item) t.ok(not item.fake or item.fake.tier ~= "Perfect" and seen(item) > 0, "a Perfect one, where nobody has to have a tool") end
	t.test("stalls: Common things, one better thing a day, nothing Perfect", function()
		t.equal(many(4000, 21, function(rng) return Forge.stall(rng) end, none), { Common = 4000 })
		t.equal(many(200, 22, function(rng) return Forge.stall(rng, false) end, none), { Common = 200 })
		local got = many(6000, 23, function(rng) return Forge.stall(rng, true) end, none)
		for level, p in parts(Config.STALL.special) do share(got[level] or 0, 6000, p, level) end
		t.equal(got.Common or got.Mythic, nil)
	end)
	t.test("stalls: only what fits there, as long as something is left", function()
		local every, text = {}, {}
		for id in launch do every[id] = true end
		for name, families in Config.STALL.families do
			local taken, common = table.clone(every), 0
			for _, family in families do for _, id in Catalog.families[family] or {} do taken[id] = nil; if launch[id] and Catalog.items[id].level == "Common" then common += 1 end end end
			for i, special in { false, true } do
				many(300, 26 + i, function(rng) return Forge.stall(rng, special, taken) end, function(item) t.no(taken[item.id], name .. " does not sell this") end)
			end
			t.ok(common >= 3, name .. ": 6 places, at most two of the same, and only " .. common .. " different things")
			table.insert(text, name .. " " .. common)
		end
		table.sort(text)
		t.log("different Common things for the stalls: " .. table.concat(text, "  "))
		t.equal(many(300, 29, function(rng) return Forge.stall(rng, false, every) end), { Common = 300 }, "nothing is left: then one of these")
		for level in many(300, 30, function(rng) return Forge.stall(rng, true, every) end) do t.ok(Config.STALL.special[level], level) end
	end)
	t.test("auction: things of the game and the special one", function()
		local got = many(6000, 24, Forge.house)
		for level, p in parts(Config.AUCTION.house) do share(got[level] or 0, 6000, p, level) end
		local perfect = 0
		got = many(8000, 25, function(rng) return Forge.special(rng) end, function(item) if item.fake and item.fake.tier == "Perfect" then perfect += 1 end end)
		for level, p in parts(Config.AUCTION.special) do share(got[level] or 0, 8000, p, level) end
		t.ok(perfect > 500, "Perfect ones belong here")
	end)
	t.test("auction: nothing twice", function()
		local rng, taken = Random.new(26), {}
		local n = 0
		for _, id in Catalog.launch do if Config.AUCTION.special[Catalog.items[id].level] then n += 1 end end
		for _ = 1, n do
			local item = Forge.special(rng, taken)
			t.no(taken[item.id], "this one was there already")
			taken[item.id] = true
		end
		t.ok(launch[Forge.special(rng, taken).id], "when all were there it starts again")
	end)
	t.test("Fake of the Day: the same for everybody, always to be seen", function()
		local ids, fakes, again, before = {}, 0, 0, nil
		for day = 20000, 22999 do
			local item = Forge.daily(day)
			none(sound(item))
			t.ok(launch[item.id] and not item.odd and not item.wear)
			if day % 50 == 0 then t.equal(Forge.daily(day), item, "another one on the next server") end
			add(ids, item.id)
			if item.fake then fakes += 1 end
			if item.id == before then again += 1 end
			before = item.id
			t.breathe()
		end
		for id in launch do t.ok((ids[id] or 0) > 40, id .. " never comes") end
		local want = 0
		for id in launch do want += Config.LEVELS[Catalog.items[id].level].fakes / #Catalog.launch end
		share(fakes, 3000, want, "fakes")
		t.log(string.format("Fake of the Day, 3000 days: %.1f%% fake, the same thing as the day before: %d times", fakes / 30, again))
	end)

	---------------------------------------------------------------- strange lists of things
	local function with(list, fn) -- as if only these were in the game
		local old = Catalog.launch
		Catalog.launch = list
		local ok, err = pcall(fn)
		Catalog.launch = old
		if not ok then error(err, 0) end
	end
	local function customers(last, n)
		local rng, got = Random.new(31), {}
		for _ = 1, n or 300 do got[Forge.customer(rng, { level = 2, tools = ALL, rich = 1.5, rank = 3, last = last }).id] = true end
		return got
	end
	t.test("levels with one thing or none", function()
		with({ "boltbot", "aibark" }, function()
			t.equal(customers(), { boltbot = true, aibark = true })
			t.equal(customers("boltbot"), { aibark = true }, "the only Common one was the last one")
			t.equal(customers("aibark"), { boltbot = true })
		end)
		with({ "boltbot" }, function()
			t.equal(customers("boltbot"), { boltbot = true }, "there is nothing else")
			local rng = Random.new(1)
			for _, item in { Forge.stall(rng), Forge.stall(rng, true), Forge.house(rng), Forge.special(rng, { boltbot = true }), Forge.daily(5), Forge.make(rng, { level = "Epic" }) } do t.equal(item.id, "boltbot") end
		end)
		with({ "boltbot", "machinoman" }, function() t.equal(customers("boltbot"), { boltbot = true }, "a customer never has a Mythic one") end)
		with({ "winklo", "grimjaw", "blazard" }, function()
			local rng = Random.new(2)
			for _ = 1, 100 do t.equal(Forge.special(rng, { grimjaw = true }).id, "blazard") end
		end)
	end)

	---------------------------------------------------------------- one certain item
	t.test("make does what it is told", function()
		local rng = Random.new(41)
		for _ = 1, 300 do
			local item = sound(Forge.make(rng, { id = "theodore1902", fake = false, wear = false }))
			t.equal({ item.id, item.fake, item.odd, item.wear }, { "theodore1902" }, "also a thing that is not in the game yet")
			t.equal(Catalog.items[Forge.make(rng, { level = "Mythic" }).id].level, "Mythic")
			t.ok(launch[sound(Forge.make(rng)).id])
			for tier, q in Config.TIERS do
				item = sound(Forge.make(rng, { level = "Rare", fake = true, tier = tier, wear = "dirty" }))
				t.equal({ item.fake.tier, item.wear.kind }, { tier, "dirty" })
			end
			item = sound(Forge.make(rng, { id = "boltbot", fake = true, seen = { "color", "seams" } }))
			t.equal({ item.fake.tier, item.fake.count, item.fake.color, item.fake.label, item.fake.seams }, { "Decent", nil, true, nil, true }, "exactly these")
			t.equal(sound(Forge.make(rng, { fake = true, seen = { "label" } })).fake.tier, "Good")
			t.equal(sound(Forge.make(rng, { fake = true, seen = {} })).fake.tier, "Perfect")
			t.equal(sound(Forge.make(rng, { fake = true, seen = {}, tools = {} })).fake.tier, "Good", "nobody could prove it")
			item = Forge.make(rng, { level = "Rare", fake = true, tier = "Lazy", seen = { "label" } })
			t.ok(item.fake.tier == "Lazy" and item.fake.uv, "one visible mistake: the mark is wrong too, whatever it is called")
			for _, what in Config.SEEN do
				item = sound(Forge.make(rng, { odd = what }))
				t.equal({ item.odd, item.fake }, { what }, "a Factory Error is real")
			end
			t.no(Forge.make(rng, { fake = false }).odd, "never by chance")
		end
	end)
	t.test("the robot with three eyes", function()
		local rng = Random.new(42)
		for _, o in { { id = "boltbot", eyes = true }, { id = "boltbot", fake = true, seen = { "count" }, eyes = true, tier = "Lazy" } } do
			for _ = 1, 200 do
				local item = Forge.make(rng, o)
				t.ok(item.fake and item.fake.eyes and item.fake.count)
				t.equal(Forge.flaws(item).count, "There are 3 eyes")
			end
		end
	end)
	t.test("the same dice, the same item", function()
		local makers = {
			function(rng) return Forge.customer(rng, { level = 2, tools = { lamp = true }, rich = 1.2, rank = 3, last = "winklo" }) end,
			Forge.stall, Forge.house, Forge.special, Forge.make, Forge.uid,
		}
		for i, make in makers do
			for seed = 1, 60 do t.equal(make(Random.new(seed)), make(Random.new(seed)), "maker " .. i) end
			t.no(make(Random.new(1)) == make(Random.new(2)))
		end
		for _, n in { 0, 0.5, 0.999999, 1 } do -- dice that always show the same must not break or stop anything
			local rng = { NextNumber = function() return n end }
			for i = 1, 4 do sound(makers[i](rng)) end
			for tier in Config.TIERS do sound(Forge.make(rng, { fake = true, tier = tier, tools = { book = true } })) end
			t.equal(#makers[6](rng), 10)
		end
	end)
	t.test("no name twice", function()
		local rng, names = Random.new(43), {}
		for _ = 1, 30000 do
			local uid = Forge.uid(rng)
			t.no(names[uid], "twice")
			names[uid] = true
		end
	end)

	---------------------------------------------------------------- what tools show, and the words for it
	t.test("all 47 things, every mark", function()
		local rng = Random.new(51)
		for _, id in Catalog.order do
			local q = Catalog.items[id]
			for _ = 1, 60 do sound(Forge.make(rng, { id = id })) end
			for i, w in q.uv.wrong do
				local value, wrong = Forge.read({ id = id, fake = { uv = i } }, "uv")
				t.equal({ value, wrong }, { { mark = w[1], at = w[2] }, true }, id)
			end
			local old = { id = id, fake = { uv = 9 } } -- saved long ago, and now the list in the Catalog is shorter
			local value, wrong = Forge.read(old, "uv")
			t.ok(wrong and not (value.mark == q.uv.mark and value.at == q.uv.at) and Forge.flaws(old).uv, "an old item with a mark that is gone")
			for _ = 1, 40 do
				for _, text in Forge.flaws(Forge.make(rng, { id = id, fake = true, tier = "Lazy" })) do
					t.ok(#text <= 45 and not string.find(text, "nil") and not string.find(text, "  "), id .. ": " .. text)
				end
			end
			t.breathe()
		end
	end)
	t.test("the odd ones", function()
		local rng = Random.new(52)
		local function all(id) -- one with every hidden mistake, one with none
			for _ = 1, 50000 do
				local bad = Forge.make(rng, { id = id, fake = true, tier = "Lazy" })
				if bad.fake.weight and bad.fake.uv and bad.fake.serial then return Forge.make(rng, { id = id, fake = false }), bad end
			end
			error("never all three")
		end
		local good, bad = all("machinoman") -- its fake is heavier
		t.equal({ Forge.read(good, "weight") }, { "95 g", false }); t.equal({ Forge.read(bad, "weight") }, { "120 g", true })
		t.equal(Forge.flaws(bad).weight, "120 g instead of 95 g")
		t.ok(string.match(good.serial, "^00%-%d%d%d%d%d$") and string.match(bad.serial, "^OO%-%d%d%d%d%d$"))
		good, bad = all("henryslostcrown") -- only the fake has a number
		t.equal({ Forge.read(good, "serial") }, { "", false }); t.ok(string.match(Forge.read(bad, "serial"), "^H%-%d%d%d%d%d$"))
		t.equal(Forge.flaws(bad).serial, "A real one has no number")
		t.equal(Forge.tests(good, { serial = true }), { serial = "" }, "no number is an answer too")
		t.equal(Forge.make(rng, { id = "henryslostcrown", fake = true, tier = "Perfect", tools = { lamp = true } }).fake.tier, "Perfect")
		good, bad = all("boltbot")
		t.ok(string.match(good.serial, "^B%-%d%d%d%d%d$") and string.match(bad.serial, "^8%-%d%d%d%d%d$"))
		t.equal({ Forge.read(good, "uv") }, { { mark = "star", at = "left foot" }, false })
		t.equal(Forge.flaws(bad).serial, "The number starts with 8 instead of B")
		t.equal(Forge.flaws({ id = "boltbot", fake = { uv = 1 } }), { uv = "The hidden mark is missing" })
		t.equal(Forge.flaws({ id = "boltbot", fake = { uv = 2 } }), { uv = "The hidden mark is in the wrong place" })
		t.equal(Forge.flaws({ id = "goldenboltbot", fake = { uv = 1 } }), { uv = "The hidden mark is the wrong one" })
	end)
	t.test("tests show only what was tested, and never whether it is wrong", function()
		local rng = Random.new(53)
		for _ = 1, 500 do
			local item = Forge.make(rng, { id = "boltbot", fake = true })
			t.equal(Forge.tests(item, nil), {}); t.equal(Forge.tests(item, {}), {})
			t.equal(Forge.tests(item, { weight = false, tier = true, count = true, fake = true }), {}, "words that are no tests")
			t.equal(Forge.tests(item, { weight = true }), { weight = (Forge.read(item, "weight")) })
			local all = Forge.tests(item, { weight = true, uv = true, serial = true })
			t.equal(all, { weight = (Forge.read(item, "weight")), uv = (Forge.read(item, "uv")), serial = item.serial })
			t.equal(Fake.secret(all), nil); t.equal(Fake.secret(Forge.flaws(item)), nil)
			for _, word in { "tier", "count", "", "scale" } do t.equal({ Forge.read(item, word) }, { nil, false }) end
		end
		local item = Forge.make(rng, { id = "boltbot", fake = false })
		Forge.read(item, "uv").mark = "changed"
		t.equal(Catalog.items.boltbot.uv.mark, "star", "nobody can change the Catalog by accident")
	end)
end
