-- stand-in for Forge: simple items, a third of them fake with one or two visible mistakes
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules = require(Game.Config), require(Game.Catalog), require(Game.Rules)
local Forge = {}
local count = 0
function Forge.uid() count += 1; return "u" .. count end
function Forge.make(rng, o)
	o = o or {}
	local id = o.id
	if not id then local list = {}; for _, k in Catalog.launch do if not o.level or Catalog.items[k].level == o.level then table.insert(list, k) end end id = Rules.one(rng, list) end
	local item = { uid = Forge.uid(rng), id = id, serial = Catalog.items[id].serial[1] .. "-48213", at = "back", tested = {} }
	local fake = o.fake
	if fake == nil then fake = not o.odd and rng:NextNumber() < 0.35 end
	if fake then
		item.fake = { tier = o.tier or "Good" }
		for _, k in o.seen or (o.tier == "Perfect" and {} or { "count" }) do item.fake[k] = true end
		item.fake.uv, item.fake.weight = 1, o.tier == "Perfect" or nil
	end
	item.odd = o.odd or nil
	if o.wear then item.wear = { kind = o.wear, k = 0.8, seed = 1 } end
	return item
end
function Forge.customer(rng, o) return Forge.make(rng, { level = (o and o.level or 1) == 2 and rng:NextNumber() < 0.4 and "Rare" or "Common" }) end
function Forge.stall(rng, special) return Forge.make(rng, { level = special and "Rare" or "Common" }) end
function Forge.house(rng) return Forge.make(rng, { level = "Common" }) end
function Forge.special(rng) return Forge.make(rng, { level = "Epic" }) end
function Forge.daily(day) return Forge.make(Random.new(day), { tier = "Good" }) end
function Forge.read(item, what)
	local c, bad = Catalog.items[item.id], item.fake ~= nil and item.fake[what] ~= nil and item.fake[what] ~= false
	if what == "weight" then return Rules.weight(c.weight[bad and 2 or 1]), bad end
	if what == "uv" then if bad then local w = c.uv.wrong[item.fake.uv]; return { mark = w[1], at = w[2] }, true end return { mark = c.uv.mark, at = c.uv.at }, false end
	return item.serial, bad
end
function Forge.tests(item, tested) local out = {}; for what in tested or {} do out[what] = Forge.read(item, what) end return out end
function Forge.flaws(item)
	local c, out = Catalog.items[item.id], {}
	for _, k in Config.SEEN do if item.fake and item.fake[k] or item.odd == k then out[k] = c[k][2] end end
	if item.fake and item.fake.uv then out.uv = "The hidden mark is wrong" end
	if item.fake and item.fake.weight then out.weight = Rules.weight(c.weight[2]) .. " instead of " .. Rules.weight(c.weight[1]) end
	return out
end
return Forge
