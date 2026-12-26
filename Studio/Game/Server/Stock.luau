--[[
	REAL OR FAKE - coins and items. This is the only place in the whole game that changes them, everybody else asks here.
	A wrong call (half a coin, a thing without a uid, the same thing twice) stops with an error before anything has changed.

	COINS    Stock.all(player) -> n                       all his coins: this is what he sees
	         Stock.coins(player) -> n                     the free ones, without what is held
	         Stock.earn(player, 50, "shopper")            the word says what for. After every change the Bus gets  coins (player, 50, "shopper")
	         Stock.pay(player, 50, "tool") -> bool        false = not enough free coins, nothing has happened
	         Stock.fine(player, 50, "refund") -> n        takes as much of it as there is. n = so much it was
	         Stock.hold(player, "auction", 50) -> bool    keeps coins aside: they are still his, but he cannot spend them. The same key again = new amount, nil = free again
	         Stock.held(player, "auction") -> n or nil
	         Stock.why(player, 50) -> text                why he cannot pay this, a sentence for him
	ITEMS    Stock.items(player) -> { [uid] = item }      only to look at
	         Stock.get(player, uid) -> item or nil
	         Stock.free(player) -> n                      free places in the back room, 0 = full
	         Stock.slot(player) -> n or nil               the first empty place on his shelf
	         Stock.add(player, item) -> item              into the back room, also when it is full: who sells him something looks at Stock.free first
	         Stock.remove(player, uid) -> item or nil     it is gone. item.at and item.price still say where it was
	         Stock.move(player, uid, to, price)           -> true  or  false, reason
	             to = "back", "auction", a place on the shelf (1, 2 ... up to 16) or a show stand (101, 102 ... up to 104). It knows what may stand where.
	             The price is for the shelf. Without one the thing keeps its price or gets the normal one
	         Stock.touch(player, item)                    you have changed something inside it: his screens get the new view
	         Stock.view(item) -> table                    what the owner may know. Never the truth
	WISHES   shelve, unshelve, price, sticker, scrap, claim

	Somebody who is not here (not loaded yet, or gone) has no coins and no things. Giving him something is an error, because it would be lost.
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
local Bus, Forge, Profiles = require(script.Parent.Bus), require(script.Parent.Forge), require(script.Parent.Profiles)
local Stock = {}

local MOST = 1e12 -- more coins than this at once can only be a mistake
local WAITS = "It waits for the auction."
local held = {} -- [player] = { [key] = coins }. Only for this visit, it is never saved

---------------------------------------------------------------- coins
local function check(n) -- one wrong number, and his saved game would be broken for ever
	assert(type(n) == "number" and n >= 0 and n <= MOST and n % 1 == 0, "Stock: coins are whole numbers from 0 on, not " .. tostring(n))
end
local function change(player, by, why)
	if by == 0 then return end
	local data = Profiles.get(player)
	data.coins += by
	Profiles.tell(player, { coins = data.coins })
	Bus.fire("coins", player, by, why)
end

function Stock.all(player)
	local data = Profiles.get(player)
	return data and data.coins or 0
end
function Stock.coins(player)
	local n = Stock.all(player)
	for _, part in held[player] or {} do n -= part end
	return n
end
function Stock.earn(player, n, why)
	check(n)
	assert(Profiles.get(player), "Stock.earn: he is not here, the coins would be lost")
	change(player, n, why)
end
function Stock.pay(player, n, why)
	check(n)
	if not Profiles.get(player) or n > Stock.coins(player) then return false end
	change(player, -n, why)
	return true
end
function Stock.fine(player, n, why)
	check(n)
	n = math.min(n, Stock.coins(player))
	change(player, -n, why)
	return n
end
function Stock.hold(player, key, n)
	assert(type(key) == "string", "Stock.hold: a word has to say what the coins are for")
	if n ~= nil then check(n) end
	if not Profiles.get(player) then return n == nil end -- he is gone, and with him everything that was held
	local mine = held[player] or {}
	if n and n > Stock.coins(player) + (mine[key] or 0) then return false end
	mine[key] = n
	held[player] = mine
	return true
end
function Stock.held(player, key) return held[player] and held[player][key] end
function Stock.why(player, n) return Stock.all(player) >= n and "Some of your coins are busy. Try again in a moment!" or "Not enough coins!" end

---------------------------------------------------------------- places
local function onShelf(at) return type(at) == "number" and at < Config.STAND end -- only what stands there is for sale
local function shop(player) return Config.SHOP[Profiles.get(player).shop] end
local function standing(player, slot) -- what stands there now
	for _, item in Stock.items(player) do
		if item.at == slot then return item end
	end
	return nil
end

function Stock.items(player)
	local data = Profiles.get(player)
	return data and data.items or {}
end
function Stock.get(player, uid) return Stock.items(player)[uid] end
function Stock.free(player)
	if not Profiles.get(player) then return 0 end
	local n = shop(player).back
	for _, item in Stock.items(player) do
		if item.at == "back" or item.at == "auction" then n -= 1 end -- what waits for the auction may come back and needs its place
	end
	return math.max(n, 0)
end
function Stock.slot(player)
	if not Profiles.get(player) then return nil end
	for i = 1, shop(player).slots do
		if not standing(player, i) then return i end
	end
	return nil
end

local function whyNot(player, item, to) -- why this thing may not go there. nil = it may
	if to == "back" then return nil end -- also when it is full: what comes back always finds a place
	if to == "auction" then -- people bid at most 2 x V there, and a Factory Error is worth much more
		return item.trophy and "A trophy is not for sale!" or item.state == "odd" and "Too precious for the auction. Put it on your shelf!" or nil
	end
	if item.at == "auction" then return WAITS end
	local q = shop(player)
	if to % 1 ~= 0 or not (to >= 1 and to <= q.slots or to > Config.STAND and to <= Config.STAND + q.stands) then return "unknown" end
	if onShelf(to) and item.trophy then return "A trophy can only go on a show stand!" end
	if onShelf(to) and item.state == "fake" then return "A proven fake cannot go on the shelf!" end
	local other = standing(player, to)
	return other and other ~= item and "There is something already!" or nil
end

---------------------------------------------------------------- prices on the shelf
local function fair(item, price) -- a price that looks like a price, and lies between 50% and 140% of what the thing looks worth. ItemScreen counts the same way
	local least, most = Rules.worth(item) * Config.PRICE.least, Rules.worth(item) * Config.PRICE.most
	price = Rules.round(math.clamp(price, least, most))
	if price < least then return price + Rules.step(price) end -- rounding must not leave the limits
	if price > most then return price - Rules.step(price) end
	return price
end
local function tag(player, item, price) -- a new price for something that stands on the shelf
	price = fair(item, price)
	if price == item.price then return end
	item.price = price
	Stock.touch(player, item)
	Bus.fire("price", player, item)
end

---------------------------------------------------------------- items
function Stock.view(item)
	return {
		uid = item.uid, id = item.id, at = item.at, price = item.price, paid = item.paid, from = item.from, sticker = item.sticker, state = item.state,
		worth = Rules.worth(item), wear = item.wear and { kind = item.wear.kind } or nil, tests = Forge.tests(item, item.tested),
		flaws = (item.state == "fake" or item.state == "odd") and Forge.flaws(item) or nil,
		trophy = item.trophy, fooled = item.fooled, claimed = item.claimed, ran = item.ran == game.JobId or nil, -- ran: it was on the stage of this server already
	}
end
function Stock.touch(player, item)
	assert(Stock.get(player, item.uid) == item, "Stock.touch: this thing is not his: " .. tostring(item.uid))
	Net.send(player, "item", Stock.view(item))
end

function Stock.add(player, item)
	local data = Profiles.get(player)
	assert(data, "Stock.add: he is not here, the thing would be lost")
	assert(type(item.uid) == "string" and item.uid ~= "", "Stock.add: a thing without a uid")
	assert(Catalog.items[item.id], "Stock.add: nobody knows this thing: " .. tostring(item.id))
	for _, other in Profiles.all() do assert(not other.items[item.uid], "Stock.add: somebody has this thing already: " .. item.uid) end
	item.at, item.price = "back", nil
	data.items[item.uid] = item
	Stock.touch(player, item)
	Bus.fire("stock", player, item, nil, "back")
	return item
end
function Stock.remove(player, uid)
	local item = Stock.get(player, uid)
	if not item then return nil end
	Stock.items(player)[uid] = nil
	Net.send(player, "gone", { uid = uid })
	Bus.fire("stock", player, item, item.at, nil)
	return item
end
function Stock.move(player, uid, to, price)
	assert(to == "back" or to == "auction" or type(to) == "number", "Stock.move: there is no such place: " .. tostring(to))
	if price ~= nil then check(price) end
	local item = Stock.get(player, uid)
	if not item then return false, "gone" end
	local reason = whyNot(player, item, to)
	if reason then return false, reason end
	local from = item.at
	if from == to then -- it is there already, only the price can be new
		if price and onShelf(to) then tag(player, item, price) end
		return true
	end
	item.at = to
	item.price = onShelf(to) and fair(item, price or item.price or Rules.worth(item)) or nil
	Stock.touch(player, item)
	Bus.fire("stock", player, item, from, to)
	return true
end

---------------------------------------------------------------- what the player wants
-- every wish is about one of his things. fn(player, item, data) only runs when it is really his and does not wait for the auction (always = true: also then)
local function his(fn, always)
	return function(player, data)
		if not Profiles.get(player) then return false, "loading" end
		local item = Stock.get(player, data.uid)
		if not item then return false, "gone" end
		if item.at == "auction" and not always then return false, WAITS end
		return fn(player, item, data)
	end
end

function Stock.start()
	local function forget(player) held[player] = nil end
	Bus.on("ready", forget)
	Bus.on("leaving", forget)
	Bus.hello("me.coins", Stock.all)
	Bus.hello("items", function(player)
		local out = {}
		for uid, item in Stock.items(player) do out[uid] = Stock.view(item) end
		return out
	end)

	Net.handle("shelve", { uid = "word", slot = "int?", price = "int?" }, his(function(player, item, data)
		local slot = data.slot or onShelf(item.at) and item.at or Stock.slot(player) -- he pressed twice: it stays where it is
		if not slot then return false, "Your shelf is full!" end
		return Stock.move(player, item.uid, slot, data.price)
	end))
	Net.handle("unshelve", { uid = "word" }, his(function(player, item)
		if item.at ~= "back" and Stock.free(player) == 0 then return false, "Your back room is full!" end
		return Stock.move(player, item.uid, "back")
	end))
	Net.handle("price", { uid = "word", price = "int" }, his(function(player, item, data)
		if not onShelf(item.at) then return false, "It is not on your shelf!" end
		tag(player, item, data.price)
		return true
	end))
	Net.handle("sticker", { uid = "word", mark = "word" }, his(function(player, item, data)
		if data.mark ~= "REAL" and data.mark ~= "FAKE" and data.mark ~= "" then return false, "unknown" end
		item.sticker = data.mark ~= "" and data.mark or nil
		Stock.touch(player, item)
		return true
	end, true))
	Net.handle("scrap", { uid = "word" }, his(function(player, item)
		Stock.remove(player, item.uid)
		Stock.earn(player, Rules.round(Rules.price(item.id) * Config.FAKE_WORTH), "scrap") -- the same for a real one, or it would tell him the truth
		return true
	end))
	Net.handle("claim", { uid = "word", what = "word" }, his(function(player, item, data)
		if not table.find(Config.SEEN, data.what) then return false, "unknown" end -- item.fake has other words in it too, for example "tier"
		if item.claimed or item.state == "fake" or item.state == "odd" then return false, "again" end
		local answer = item.odd == data.what and "odd" or item.fake and item.fake[data.what] and "fake" or "fine"
		item.claimed = true
		if answer ~= "fine" then item.state = answer end
		Stock.touch(player, item)
		if answer ~= "odd" then Stock.fine(player, Rules.round(Rules.price(item.id) * Config.ODD.fee), "expert") end
		if onShelf(item.at) and answer == "fake" then Stock.move(player, item.uid, "back") end -- a proven fake is not for sale any more
		if onShelf(item.at) and answer == "odd" then tag(player, item, Rules.worth(item)) end -- or the next shopper gets the treasure for the old price
		Bus.fire("claimed", player, item, answer)
		return true, answer
	end))
end

return Stock
