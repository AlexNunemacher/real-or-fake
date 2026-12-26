--[[
	REAL OR FAKE - the people who buy from the shelves, for every owner on his own, also while he is away or at the auction.
	A shopper walks to one of the things for sale, looks at it and decides with the price of this moment. He never knows more than the owner:
	a fake that nobody has proven is worth as much to him as a real one. Sometimes he sees it at the shelf and laughs. Otherwise he pays,
	comes back angry a little later and wants his money back. Until then the owner cannot spend it.

	Shoppers.start(now)   Shoppers.step(now)
	Shoppers.comeNow(player, uid)      somebody comes at once and buys this, whatever it costs (tutorial)
	Shoppers.undecided(player)         only for tests: whoever is at the shelves now decides like everybody else
	Shoppers.absent(player, 8) -> news or nil      only for the door for testing: as if he had been away for so many hours. The message "away" says the same as hello.away

	WHILE HE WAS OFFLINE some came too. They are counted when he comes back. Nobody is angry with somebody who is not here: the money for a fake goes back, but he loses no stars.
	The result is saved in one piece with the fact that it was counted (Profiles, data.left). So a server that dies in between changes nothing: every night counts exactly once.
	hello.away = { hours, coins, sold = { { id, price, new = true } }, back = { id }, empty }      new = this sale has put it into his Guidebook, empty = free places on his shelf now
	It comes when something was sold or came back, and always when he was away for Config.AWAY.hours. In the middle of his first lesson nobody comes, his things wait for him.
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Lines, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines), require(Game.Net)
local S = script.Parent
local Bus, Live, Forge, Profiles, Stock, Progress, Shops = require(S.Bus), require(S.Live), require(S.Forge), require(S.Profiles), require(S.Stock), require(S.Progress), require(S.Shops)
local Shoppers = { rng = Random.new() }

local MOST = 3 -- people at the shelves of one shop
local WANTS = 0.92 -- so many would take a thing if only the price was good. The others do not like it
local NEWS = 300 -- seconds: so long we remember what was sold while he was offline. An old phone needs minutes until it asks
local shops = {} -- [player] = { people = { { figure, uid, at, sure } }, angry = { { item, price, slot, look, at, figure } }, wait = seconds, tired = { [uid] = { price, n } } }
local gone = {} -- [player] = { what hello.away says, until when }
local clock = 0

local function likely(k) -- how likely somebody buys for k x what it looks worth: a line through the points of Config
	local points = Config.SHOPPERS.chance
	if k <= points[1][1] then return points[1][2] end
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		if k <= b[1] then return a[2] + (b[2] - a[2]) * (k - a[1]) / (b[1] - a[1]) end
	end
	return 0
end
local function onSale(player, not_)
	local list = {}
	for uid, item in Stock.items(player) do if item.price and not not_[uid] then table.insert(list, item) end end -- only what stands on the shelf has a price
	return list
end
local function wishes(player, list) -- how many people want these things and can pay for them: { for each }, together
	local out, sum = {}, 0
	for i, item in list do
		out[i] = Shops.level(player) < Config.SHOPPERS.patient and 1 or Config.SHOPPERS.wanted[Catalog.items[item.id].level]
		sum += out[i]
	end
	return out, sum
end
local function name(item) return Catalog.items[item.id].name end
local function proven(player, item) -- now everybody knows that it is a fake
	item.state = "fake"
	if Stock.get(player, item.uid) then Stock.move(player, item.uid, "back") else Stock.add(player, item) end
end

---------------------------------------------------------------- what he does at the shelf -> answer
-- "gone", "no" (does not like it), "expensive", "laugh", or "takes": then the thing and the money have changed hands
local function decide(player, uid, sure)
	local item = Stock.get(player, uid)
	if not item or not item.price then return "gone" end
	local r = Shoppers.rng:NextNumber()
	if not sure and r >= likely(item.price / (Rules.worth(item) * Progress.fair(player, item.id))) then return r < WANTS and "expensive" or "no", item end
	if item.fake and not sure and Shoppers.rng:NextNumber() < Config.SHOPPERS.notice[item.fake.tier] then return "laugh", item end
	Stock.remove(player, uid)
	Stock.earn(player, item.price, "shopper")
	return "takes", item
end
local function refund(player, q) -- the fake is back, and his money goes. The first ones the market pays -> how much it has paid
	local data, free = Profiles.get(player), 0
	Stock.hold(player, "back " .. q.item.uid, nil)
	if data.saved < Config.RESCUE.back then
		data.saved += 1
		free = math.min(q.price, Config.RESCUE.backMost)
	end
	Stock.pay(player, q.price - free, "refund")
	proven(player, q.item)
	Bus.fire("returned", player, q.item, q.price)
	return free
end
local function story(q, free) -- one sentence for the owner
	return "Your " .. name(q.item) .. " was a FAKE!" .. (free < q.price and " You paid " .. Rules.money(q.price - free) .. " back." or " This time the market paid the money back.")
end

---------------------------------------------------------------- one shopper
local function leave(q, key, mood)
	q.figure:say(Lines.say(Shoppers.rng, key), mood)
	q.figure:leave(mood)
end
local function tooMuch(player, shop, item) -- after three of them the owner hears about it, once for each price
	local q = shop.tired[item.uid]
	if not q or q.price ~= item.price then q = { price = item.price, n = 0 }; shop.tired[item.uid] = q end
	q.n += 1
	local good = Rules.round(Rules.worth(item) * Config.PRICE.choices[2])
	if q.n == Config.SHOPPERS.tired and good < item.price then
		Net.send(player, "toast", { text = "Nobody pays " .. Rules.money(item.price) .. " for " .. name(item) .. ". Try " .. Rules.money(good) .. ".", kind = "info", icon = "tag" })
	end
end
local function atShelf(player, shop, q)
	local answer, item = decide(player, q.uid, q.sure)
	if answer == "takes" then
		local price, slot = item.price, item.at
		if item.fake then
			Stock.hold(player, "back " .. item.uid, price) -- he cannot spend it before the angry buyer is back
			table.insert(shop.angry, { item = item, price = price, slot = slot, look = q.figure.look, at = clock + Rules.between(Shoppers.rng, Config.SHOPPERS.back) })
		end
		Net.send(player, "sold", { uid = item.uid, id = item.id, price = price, slot = slot, paid = item.paid })
		Bus.fire("sold", player, item, price, "shopper")
		q.figure:item(item.id)
		leave(q, "love", "love")
	elseif answer == "laugh" then
		proven(player, item)
		Net.send(player, "back", { uid = item.uid, id = item.id, price = 0, text = "A shopper laughed: your " .. name(item) .. " is a FAKE!", flaws = Forge.flaws(item) })
		Bus.fire("laughed", player, item)
		leave(q, "laugh", "happy")
	else
		if answer == "expensive" then tooMuch(player, shop, item) end
		leave(q, answer == "expensive" and "expensive" or "maybe", "normal")
	end
end
local function come(player, shop, item, sure)
	local f = Live.figure(Shops.plot(player), { role = "shopper" })
	f:go("slot" .. item.at)
	table.insert(shop.people, { figure = f, uid = item.uid, sure = sure, at = clock + Config.SHOPPERS.walk + Config.SHOPPERS.look })
end

function Shoppers.step(now)
	local dt = now - clock
	clock = now
	for player, shop in shops do
		for _, q in table.clone(shop.people) do
			if now >= q.at then
				table.remove(shop.people, table.find(shop.people, q))
				atShelf(player, shop, q)
			end
		end
		for _, q in table.clone(shop.angry) do
			if not q.figure and now >= q.at - Config.SHOPPERS.walk then -- the same one as before
				q.figure = Live.figure(Shops.plot(player), { role = "shopper", look = q.look, item = q.item.id })
				q.figure:go("slot" .. q.slot)
			end
			if now >= q.at then
				table.remove(shop.angry, table.find(shop.angry, q))
				local free = refund(player, q)
				Net.send(player, "back", { uid = q.item.uid, id = q.item.id, price = q.price - free, text = story(q, free), flaws = Forge.flaws(q.item) })
				q.figure:item(nil)
				leave(q, "angry", "angry")
			end
		end
		-- the next one. A fuller shelf brings them faster, an empty one nobody
		if player:GetAttribute("Learning") then continue end
		local _, all = wishes(player, onSale(player, {}))
		if all == 0 then continue end
		shop.wait -= dt * Progress.pull(player) * (all <= 1 and all or 1 + Config.SHOPPERS.more * (all - 1))
		if shop.wait <= 0 and #shop.people + #shop.angry < MOST then
			local wanted = {} -- two people never want the same thing
			for _, q in shop.people do wanted[q.uid] = true end
			local list = onSale(player, wanted)
			if list[1] then
				shop.wait = Rules.between(Shoppers.rng, Config.SHOPPERS.every)
				come(player, shop, list[Rules.pick(Shoppers.rng, (wishes(player, list)))])
			end
		end
	end
end

function Shoppers.comeNow(player, uid)
	local shop, item = shops[player], Stock.get(player, uid)
	if shop and item and item.price then come(player, shop, item, true) end
end
function Shoppers.undecided(player) for _, q in shops[player].people do q.sure = nil end end

---------------------------------------------------------------- while he was offline: the same people, only without figures
local function offline(player, data) -- -> what hello.away says, or nil
	if data.tut < Config.LEARNED then return nil end
	local seconds = data.left and math.max(Profiles.time() - data.left, 0) or 0 -- nil = he was never here, or the last server died
	local news = { hours = seconds // 3600, coins = 0, sold = {}, back = {} }
	for _ = 1, math.clamp(seconds // Config.SHOPPERS.away, 0, Config.SHOPPERS.awayMost) do
		local list = onSale(player, {})
		if not list[1] then break end
		local each, all = wishes(player, list)
		if Shoppers.rng:NextNumber() >= all then continue end -- only precious things: today nobody came who can pay for them
		local answer, item = decide(player, list[Rules.pick(Shoppers.rng, each)].uid)
		if answer == "takes" and not item.fake then
			local known = data.found[item.id]
			news.coins += item.price
			Bus.fire("sold", player, item, item.price, "shopper")
			table.insert(news.sold, { id = item.id, price = item.price, new = not known and data.found[item.id] or nil })
		elseif answer == "takes" or answer == "laugh" then
			local price = item.price
			if answer == "takes" then Stock.pay(player, price, "refund") end -- he was angry and has his money already
			proven(player, item)
			table.insert(news.back, item.id)
			Bus.fire(answer == "laugh" and "laughed" or "returned", player, item, price, true)
		end
	end
	news.empty = Shops.info(player).slots - #onSale(player, {})
	return (news.sold[1] or news.back[1] or seconds >= Config.AWAY.hours * 3600) and news or nil
end
function Shoppers.absent(player, hours)
	local data = Profiles.get(player)
	if not data or not shops[player] then return nil end
	data.left = Profiles.time() - hours * 3600
	local news = offline(player, data)
	data.left = nil
	if news then Net.send(player, "away", news) end
	return news
end

function Shoppers.start(now)
	clock = now or 0
	Bus.on("ready", function(player, data)
		if not Shops.plot(player) then return end
		shops[player] = { people = {}, angry = {}, wait = Rules.between(Shoppers.rng, Config.SHOPPERS.every), tired = {} }
		local news = offline(player, data)
		if news then gone[player] = { news, clock + NEWS } end
	end)
	Bus.on("leaving", function(player, data) -- what an angry buyer still wants is settled now
		local shop = shops[player]
		shops[player], gone[player] = nil, nil
		if not shop then return end
		for _, q in shop.people do q.figure:remove() end
		for _, q in shop.angry do
			if q.figure then q.figure:remove() end
			local free = refund(player, q)
			table.insert(data.news, { text = story(q, free), kind = "bad", icon = "angry" })
		end
	end)
	Bus.hello("away", function(player)
		local q = gone[player]
		gone[player] = nil
		return q and clock <= q[2] and q[1] or nil
	end)
end

return Shoppers
