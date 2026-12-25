-- stand-in for Stock: the same functions, without the wishes of the player
local Game = game:GetService("ReplicatedStorage").Game
local Config, Rules, Net = require(Game.Config), require(Game.Rules), require(Game.Net)
local Bus, Profiles = require(script.Parent.Bus), require(script.Parent.Profiles)
local Stock = {}
local held = {}
local function sum(p) local n = 0; for _, x in held[p] or {} do n += x end return n end
function Stock.all(p) return Profiles.get(p).coins end
function Stock.coins(p) return Profiles.get(p).coins - sum(p) end
function Stock.earn(p, n) local d = Profiles.get(p); d.coins += n; Profiles.tell(p, { coins = d.coins }) end
function Stock.pay(p, n) if Stock.coins(p) < n then return false end local d = Profiles.get(p); d.coins -= n; Profiles.tell(p, { coins = d.coins }); return true end
function Stock.fine(p, n) n = math.min(n, Stock.coins(p)); if n > 0 then Stock.pay(p, n) end return n end
function Stock.hold(p, key, n)
	held[p] = held[p] or {}
	if n and Stock.coins(p) + (held[p][key] or 0) < n then return false end
	held[p][key] = n
	return true
end
function Stock.held(p, key) return held[p] and held[p][key] end
function Stock.why(p, n) return Stock.all(p) >= n and "Some of your coins are busy. Try again in a moment!" or "Not enough coins!" end
function Stock.items(p) return Profiles.get(p).items end
function Stock.get(p, uid) return Profiles.get(p).items[uid] end
function Stock.free(p)
	local n = 0
	for _, x in Stock.items(p) do if x.at == "back" or x.at == "auction" then n += 1 end end
	return math.max(Config.SHOP[Profiles.get(p).shop].back - n, 0)
end
local function on(p, slot) for _, x in Stock.items(p) do if x.at == slot then return x end end end
function Stock.slot(p) for i = 1, Config.SHOP[Profiles.get(p).shop].slots do if not on(p, i) then return i end end end
function Stock.add(p, item) item.at, item.price = "back", nil; Profiles.get(p).items[item.uid] = item; Stock.touch(p, item); Bus.fire("stock", p, item, nil, "back"); return item end
function Stock.remove(p, uid)
	local x = Stock.get(p, uid)
	if not x then return nil end
	Profiles.get(p).items[uid] = nil
	Net.send(p, "gone", { uid = uid }); Bus.fire("stock", p, x, x.at, nil)
	return x
end
function Stock.move(p, uid, to, price)
	local x = Stock.get(p, uid)
	if not x then return false, "gone" end
	if type(to) == "number" and on(p, to) then return false, "There is something already!" end
	local from = x.at
	x.at, x.price = to, type(to) == "number" and to < Config.STAND and (price or Rules.worth(x)) or nil
	Stock.touch(p, x); Bus.fire("stock", p, x, from, to)
	return true
end
function Stock.touch(p, x) Net.send(p, "item", Stock.view(x)) end
function Stock.view(x) return { uid = x.uid, id = x.id, at = x.at, price = x.price, paid = x.paid, from = x.from, sticker = x.sticker, state = x.state, worth = Rules.worth(x), wear = x.wear and { kind = x.wear.kind } or nil, trophy = x.trophy, fooled = x.fooled } end
function Stock.start()
	Bus.hello("items", function(p) local out = {}; for uid, x in Stock.items(p) do out[uid] = Stock.view(x) end return out end)
	Bus.on("leaving", function(p) held[p] = nil end)
end
return Stock
