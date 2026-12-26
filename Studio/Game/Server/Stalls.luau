--[[
	REAL OR FAKE - the four stalls with collectibles: Toys, Lost, Antiques, Gadgets. Here the player is the customer. The price is fixed, and he may point
	at two things that are fine, then this keeper sells him nothing until tomorrow. New goods every morning, an empty place stays empty until then.
	One special thing a day, never in the same place of the same stall as the day before: people have to look for it.

	Stalls.start(now)   Stalls.step(now)
	Wish     stall: look at a thing. That starts a talk, the rest is the wish "deal" (Desk). Not during the first lesson: it happens at his own counter
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Lines, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines), require(Game.Net)
local S = script.Parent
local Bus, Live, Forge, Deal = require(S.Bus), require(S.Live), require(S.Forge), require(S.Deal)
local Profiles, Models, Desk = require(S.Profiles), require(S.Models), require(S.Desk)
local Stalls = { rng = Random.new() }

local PLACES, TWICE = 6, 2 -- places on a stall, and so often the same thing may lie there
local NEAR, FAR = 30, 40 -- studs: so close he has to stand to look at something, and from here on the talk ends
local places = {} -- [name] = { { spot = marker, tag = price tag }, ... } on the map
local goods = {} -- [name] = { { item, price, model, sold }, ... }
local hearts = {} -- [UserId] = { [name] = what is left today }. By UserId: leaving the server does not bring them back
local talks = {} -- [player] = { deal, good, name, slot }
local lastStar, lastSlot -- where the special thing lay yesterday
local clock = 0

---------------------------------------------------------------- the map
local function look(stall, i) -- the marker of this place, its price tag, and the example that lay there while the map was built
	local spot = stall:FindFirstChild("PickSlot_" .. i)
	local side = stall:FindFirstChild(i <= PLACES / 2 and "Front" or "Back")
	local best, found = { PriceTag = 3, Item = 1.5 }, {} -- not further away than this
	for _, x in side:GetChildren() do
		local kind = x.Name == "PriceTag" and "PriceTag" or x:IsA("Model") and x:HasTag("Item") and "Item"
		local d = kind and (x:GetPivot().Position - spot.Position).Magnitude
		if kind and d < best[kind] then best[kind], found[kind] = d, x end
	end
	if found.Item then Models.hide(found.Item, true) end
	return { spot = spot, tag = found.PriceTag }
end
local function away(player, name, slot, studs) -- does he stand further away than this?
	local spot, body = places[name] and places[name][slot], player.Character
	return spot ~= nil and body ~= nil and (body:GetPivot().Position - spot.spot.Position).Magnitude > studs
end

---------------------------------------------------------------- goods
local function show(name, i, special)
	local q, at, room = goods[name][i], places[name] and places[name][i], Config.ROOM.stall
	Live.set(Live.stall(name)[tostring(i)], { Id = q.item.id, Price = q.price, Special = special, Sold = false })
	if not at then return end
	q.model = Models.light(q.item, Models.world("Stalls", name), at.spot.CFrame, room[1], room[2], room[3])
	q.model.Name = tostring(i)
	if at.tag then Models.tag(at.tag, q.price) end
end
local function empty(name, i) -- sold, or in the bin
	local q, at = goods[name][i], places[name] and places[name][i]
	q.sold = true
	if q.model then q.model:Destroy() end
	if at and at.tag then Models.tag(at.tag, "SOLD") end
	Live.set(Live.stall(name)[tostring(i)], { Sold = true })
end

---------------------------------------------------------------- talks
local function forget(player) -- the talk is over or closed. How many hearts he has left counts until tomorrow
	local q = talks[player]
	local mine = hearts[player.UserId] or {}
	mine[q.name] = q.deal.hearts
	hearts[player.UserId], talks[player] = mine, nil
end
local function check(player) -- somebody else (the bell, a trip across the market) has closed it
	local q = talks[player]
	if q and Desk.deal(player) ~= q.deal then forget(player) end
end
local function close(player, text)
	Desk.close(player)
	forget(player)
	Net.send(player, "toast", { text = text, kind = "info", icon = "tag" })
end

local function morning() -- everything is new
	for player in table.clone(talks) do
		check(player)
		if talks[player] then close(player, "A new market day! Everything on the stalls is new.") end
	end
	hearts = {}
	-- one of all places holds the special thing of the day, on a stall where its family belongs
	local special, fitting = Forge.stall(Stalls.rng, true, {}), {}
	local function fits(name, id) return table.find(Config.STALL.families[name], Catalog.items[id].family) ~= nil end
	for _, name in Live.stalls do if fits(name, special.id) then table.insert(fitting, name) end end
	local star, slot = Rules.one(Stalls.rng, fitting[1] and fitting or Live.stalls), Stalls.rng:NextInteger(1, PLACES)
	if star == lastStar and slot == lastSlot then slot = slot % PLACES + 1 end -- not there again, one place further
	lastStar, lastSlot = star, slot
	for _, name in Live.stalls do
		for _, q in goods[name] or {} do if q.model then q.model:Destroy() end end
		goods[name] = {}
		local not_, count = {}, {} -- not_ = what may not lie here
		for _, id in Catalog.order do not_[id] = not fits(name, id) or nil end
		for i = 1, PLACES do
			local is = name == star and i == slot
			local item = is and special or Forge.stall(Stalls.rng, false, not_)
			count[item.id] = (count[item.id] or 0) + 1
			if count[item.id] >= TWICE then not_[item.id] = true end
			goods[name][i] = { item = item, price = Rules.round(Rules.price(item.id) * Rules.between(Stalls.rng, Config.STALL.price)) } -- the same for real and fake
			show(name, i, is)
		end
	end
end

function Stalls.step(now)
	clock = now
	for player, q in table.clone(talks) do
		check(player)
		if talks[player] and away(player, q.name, q.slot, FAR) then Desk.close(player); forget(player) end
	end
end

function Stalls.start(now)
	clock = now or 0
	local map = workspace:FindFirstChild("Map")
	for _, name in Live.stalls do
		local stall = map and map:FindFirstChild("Stalls") and map.Stalls:FindFirstChild("Stall " .. name)
		if stall then
			places[name] = {}
			for i = 1, PLACES do places[name][i] = look(stall, i) end
		end
	end
	Bus.on("phase", function(phase) if phase == "Shop" then morning() end end)
	Bus.on("leaving", function(player) if talks[player] then forget(player) end end)

	Net.handle("stall", { stall = "word", slot = "int" }, function(player, wish)
		local data = Profiles.get(player)
		if not data then return false, "loading" end
		if player:GetAttribute("Learning") then return false, "Finish your first day first!" end
		local name, slot = wish.stall, wish.slot
		local good = table.find(Live.stalls, name) and goods[name] and goods[name][slot]
		if not good then return false, "unknown" end
		check(player)
		if Desk.deal(player) then return false, "busy" end
		if away(player, name, slot, NEAR) then return false, "Go to the stall first!" end
		if good.sold then return false, Lines.say(Stalls.rng, "stallsold") end
		local left = hearts[player.UserId] and hearts[player.UserId][name] or Config.STALL.hearts
		if left <= 0 then return false, Lines.say(Stalls.rng, "stallgone") end

		local deal = Deal.new({ kind = "stall", item = good.item, tools = data.tools, now = clock, rng = Stalls.rng, ask = good.price, hearts = left, who = Lines.keepers[name] })
		talks[player] = { deal = deal, good = good, name = name, slot = slot }
		return Desk.open(player, deal, {
			may = function() return not good.sold, "Sold!" end,
			over = function()
				forget(player)
				if deal.over.how ~= "bought" and deal.over.how ~= "sent" then return end
				empty(name, slot)
				for other, q in table.clone(talks) do if q.good == good then close(other, Lines.say(Stalls.rng, "stallsold")) end end
			end,
		})
	end)
end

return Stalls
