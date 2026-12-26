--[[
	REAL OR FAKE - makes the items and knows everything about them: which thing it is, real or fake, what is wrong with it, what a tool shows on it.
	Only calculation. All chance comes from the rng that comes in, so the same rng always gives the same item. What stands in an item: HOW THE GAME CODE WORKS.md, section 7.

	Forge.customer(rng, { level = 1, tools = { scale = true }, rich = 1, rank = 1, last = "boltbot" })
	                                    what a customer brings. level = of the shop, tools = of the player, last = what the customer before him had
	Forge.stall(rng, special, taken)    something for the stalls. special = true: the better thing of the day
	Forge.special(rng, taken)           the last thing of an auction
	Forge.house(rng, taken)             what the game puts into the auction when the players send in too little
	    taken = { winklo = true }       none of these, as long as something else of the right level is left
	Forge.daily(day)                    the Fake of the Day, the same on every server
	Forge.make(rng, { ... })            a certain item. What you leave out is decided by chance:
	    id = "boltbot" or level = "Common"
	    fake = true or false      tier = "Good", seen = { "count" }: how good the fake is, and exactly these visible mistakes
	    tools = data.tools        one of these tools finds something on a Perfect one. With {} a Perfect one becomes a Good one
	    wear = "scratched", "dirty" or false
	    odd = "count"             a Factory Error: real, but with this visible mistake. Never by chance
	    eyes = true               the fake robot with three eyes, the first customer of the tutorial
	    dark = true               the fair rule about the UV mark does not count: for somebody who has no UV lamp
	Forge.uid(rng)                a name for an item that no other item has
	Forge.read(item, "weight")    -> value, wrong. What a tool shows: "80 g".  uv: { mark = "star", at = "left foot" } or {} (nothing glows).  serial: "8-48213" or "" (no number)
	Forge.tests(item, { weight = true })       -> { weight = "80 g" }
	Forge.flaws(item)             -> { count = "Only 5 big rivets", weight = "80 g instead of 120 g" }      everything that is wrong, in words. {} = nothing

	THE FAIR RULE   A customer never brings a fake that this player cannot prove with his eyes and his own tools.
	                A Common or Rare fake with exactly one visible mistake always has a wrong UV mark too. So there one visible mistake and a right mark is always a Factory Error.
	                Not promised for Epic and dearer things, they are never Factory Errors. And not for what a customer brings to somebody without a UV lamp (dark):
	                he cannot see the mark, and at the auction such a fake may fool the others.
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules = require(Game.Config), require(Game.Catalog), require(Game.Rules)
local Forge = {}

local GOODS = { Common = 1 } -- what usually lies on the stalls. The better thing of the day comes from Config.STALL.special
local ODD = { Common = true, Rare = true } -- only these can be Factory Errors: 20 x the price of a dearer one would be too much
local EYES = "There are 3 eyes" -- what is wrong with the first robot of the tutorial
local LETTERS = "abcdefghijklmnopqrstuvwxyz0123456789"
local KINDS = {} -- scratched and dirty come equally often
for kind in Config.WEAR.kinds do KINDS[kind] = 1 end

---------------------------------------------------------------- chance
local function whole(rng, a, b) return math.min(a + math.floor(rng:NextNumber() * (b - a + 1)), b) end -- a whole number from a to b

-- one of the things that are in the game now. weights = { Common = 80, Rare = 20 }, without = { [id] = true }
local function choose(rng, weights, without)
	for _, no in { without or {}, {} } do -- the second round only when nothing else is left
		local ids, levels = {}, {}
		for _, id in Catalog.launch do
			local level = Catalog.items[id].level
			if (weights[level] or 0) > 0 and not no[id] then
				ids[level] = ids[level] or {}
				table.insert(ids[level], id)
				levels[level] = weights[level]
			end
		end
		if next(levels) then return Rules.one(rng, ids[Rules.pick(rng, levels)]) end
	end
	return Rules.one(rng, Catalog.launch)
end

function Forge.uid(rng)
	local out = {}
	for i = 1, 10 do
		local n = whole(rng, 1, #LETTERS)
		out[i] = string.sub(LETTERS, n, n)
	end
	return table.concat(out)
end

---------------------------------------------------------------- what is wrong with a fake
local function tierOf(n) -- the kind of fake that has so many visible mistakes
	for tier, t in Config.TIERS do if n >= t.seen[1] and n <= t.seen[2] then return tier end end
end

local function mistakes(rng, q, o) -- q = the thing in the Catalog, o = see Forge.make
	local finds = {} -- the hidden mistakes that this player can find
	for _, what in Config.HIDDEN do if not o.tools or o.tools[Config.TOOL_OF[what]] then table.insert(finds, what) end end
	local tier, seen = o.tier or o.seen and tierOf(#o.seen) or Rules.pick(rng, Config.LEVELS[q.level].tiers), o.seen
	if tier == "Perfect" and #finds == 0 then tier, seen = "Good", nil end
	local t, fake = Config.TIERS[tier], { tier = tier }

	if not seen then
		local rest = table.clone(Config.SEEN)
		seen = {}
		for i = 1, whole(rng, t.seen[1], t.seen[2]) do seen[i] = table.remove(rest, whole(rng, 1, #rest)) end
	end
	for _, what in seen do fake[what] = true end
	if o.eyes then fake.count, fake.eyes = true, true end -- the row COUNT asks for the eyes then
	local n = 0
	for _, what in Config.SEEN do if fake[what] then n += 1 end end

	for _, what in Config.HIDDEN do
		local sure = what == "uv" and n == 1 and ODD[q.level] and not o.dark -- the fair rule: otherwise it would look like a Factory Error
		if sure or rng:NextNumber() < t.hidden then fake[what] = true end
	end
	local proof = n > 0
	for _, what in finds do proof = proof or fake[what] end
	if not proof then fake[Rules.one(rng, finds)] = true end -- the fair rule: he must be able to find something
	if fake.uv then fake.uv = whole(rng, 1, #q.uv.wrong) end -- some things have only one wrong mark
	return fake
end

---------------------------------------------------------------- making items
function Forge.make(rng, o)
	o = o or {}
	local id = o.id or o.level and choose(rng, { [o.level] = 1 }) or Rules.one(rng, Catalog.launch)
	local q = Catalog.items[id]
	local item = { uid = Forge.uid(rng), id = id, at = "back", tested = {} }
	local fake = o.fake
	if fake == nil then fake = o.eyes or not o.odd and rng:NextNumber() < Config.LEVELS[q.level].fakes end
	if fake then item.fake = mistakes(rng, q, o) else item.odd = o.odd end
	local letters = q.serial[item.fake and item.fake.serial and 2 or 1]
	item.serial = letters == "" and "" or letters .. "-" .. whole(rng, 10000, 99999)
	local wear = o.wear
	if wear == nil and rng:NextNumber() < Config.WEAR.chance then wear = Rules.pick(rng, KINDS) end
	if wear then item.wear = { kind = wear, k = Rules.between(rng, Config.WEAR.kinds[wear]), seed = whole(rng, 1, 9999) } end -- seed: the same scratches every time
	return item
end

function Forge.customer(rng, o)
	local weights, tools = {}, o.tools or {}
	for level, q in Config.LEVELS do weights[level] = q.bring[o.level] * (level == "Common" and 1 or o.rich or 1) end
	local id = choose(rng, weights, o.last and { [o.last] = true })
	local level = Catalog.items[id].level
	if tools.lamp and ODD[level] and rng:NextNumber() < Config.ODD.chance then return Forge.make(rng, { id = id, odd = Rules.one(rng, Config.SEEN) }) end
	local tier = Rules.pick(rng, Config.LEVELS[level].tiers)
	if tier == "Lazy" and rng:NextNumber() < Config.HARDER[o.rank or 1] then tier = "Good" end
	return Forge.make(rng, { id = id, tier = tier, tools = tools, dark = not tools.lamp })
end
-- tools = {}: everybody can look at the things on the stalls and at the Fake of the Day, also without a tool. So no Perfect ones
function Forge.stall(rng, special, taken) return Forge.make(rng, { id = choose(rng, special and Config.STALL.special or GOODS, taken), tools = {} }) end
function Forge.house(rng, taken) return Forge.make(rng, { id = choose(rng, Config.AUCTION.house, taken) }) end
function Forge.special(rng, taken) return Forge.make(rng, { id = choose(rng, Config.AUCTION.special, taken) }) end
function Forge.daily(day)
	Rules.drops(day) -- at midnight a new family has to be here first, or this server picks another thing than the others
	local rng = Random.new(day)
	return Forge.make(rng, { id = Rules.one(rng, Catalog.launch), tools = {}, wear = false })
end

---------------------------------------------------------------- looking at items
local function wrongMark(q, fake) return q.uv.wrong[fake.uv] or q.uv.wrong[1] end -- the other one is for old saved items, when the list in the Catalog has become shorter
function Forge.read(item, what)
	local q, fake = Catalog.items[item.id], item.fake or {}
	if what == "weight" then return Rules.weight(q.weight[fake.weight and 2 or 1]), fake.weight ~= nil end
	if what == "uv" then
		local mark = fake.uv and wrongMark(q, fake) or { q.uv.mark, q.uv.at }
		return { mark = mark[1], at = mark[2] }, fake.uv ~= nil
	end
	if what == "serial" then return item.serial, fake.serial ~= nil end
	return nil, false
end

function Forge.tests(item, tested)
	local out = {}
	for _, what in Config.HIDDEN do if tested and tested[what] then out[what] = (Forge.read(item, what)) end end
	return out
end

function Forge.flaws(item)
	local q, fake, out = Catalog.items[item.id], item.fake or {}, {}
	for _, what in Config.SEEN do if fake[what] or item.odd == what then out[what] = q[what][2] end end
	if fake.eyes then out.count = EYES end
	if fake.weight then out.weight = Rules.weight(q.weight[2]) .. " instead of " .. Rules.weight(q.weight[1]) end
	if fake.uv then
		local mark = wrongMark(q, fake)[1]
		out.uv = "The hidden mark is " .. (not mark and "missing" or mark == q.uv.mark and "in the wrong place" or "the wrong one")
	end
	if fake.serial then
		local real, wrong = q.serial[1], q.serial[2]
		out.serial = real == "" and "A real one has no number" or "The number starts with " .. wrong .. " instead of " .. real
	end
	return out
end

return Forge
