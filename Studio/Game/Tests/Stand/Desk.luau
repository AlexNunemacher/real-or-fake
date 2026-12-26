-- stand-in for Desk: one talk per player, trades as the contract says. The time is Desk.now, Desk.step(now) sets it
local Game = game:GetService("ReplicatedStorage").Game
local Net = require(Game.Net)
local Bus, Stock = require(script.Parent.Bus), require(script.Parent.Stock)
local Desk = { now = 1000 }
local talks = {} -- [player] = { deal, o }
local function finish(p, q)
	local deal, over = q.deal, q.deal.over
	local item, from = deal.item, deal.kind == "stall" and "stall" or "customer"
	if talks[p] == q then talks[p] = nil end
	if over.how == "bought" or over.how == "cheap" then
		Stock.pay(p, over.price, from)
		item.paid, item.from = over.price, from
		Stock.add(p, item)
		over.uid, over.slot = item.uid, Stock.slot(p)
		Bus.fire("bought", p, item, over.price, from)
	elseif over.how == "sent" then Stock.earn(p, over.coins, "bounty") end
	if over.how == "sent" or over.how == "cheap" then Bus.fire("caught", p, item, from) end
	Net.send(p, "deal", deal:view())
	Bus.fire("over", p, deal)
	if q.o.over then q.o.over(p, deal) end
end
function Desk.act(p, act, data)
	local q = talks[p]
	if not q then return false, "late" end
	local cost = q.deal:cost(act, data and data.price)
	if cost > 0 then
		if Stock.coins(p) < cost then return false, Stock.why(p, cost) end
		if Stock.free(p) < 1 then return false, "Your back room is full!" end
		if q.o.may then local ok, why = q.o.may(p, q.deal); if not ok then return false, why end end
	end
	local ok, why = q.deal:act(act, data or {}, Desk.now)
	if not ok then return false, why end
	if q.deal.over then finish(p, q) else Net.send(p, "deal", q.deal:view()) end
	if act == "wrong" and q.deal.found[data.what] then Bus.fire("pointed", p, data.what) end
	return true
end
function Desk.start()
	Net.handle("deal", { act = "word", what = "word?", price = "int?" }, function(p, data) return Desk.act(p, data.act, data) end)
	Bus.on("leaving", function(p) talks[p] = nil end)
	Bus.hello("deal", function(p) return talks[p] and talks[p].deal:view() end)
end
function Desk.step(now)
	Desk.now = now
	for p, q in table.clone(talks) do q.deal:step(now); if q.deal.over then finish(p, q) end end
end
function Desk.open(p, deal, o)
	if talks[p] then return false, "busy" end
	talks[p] = { deal = deal, o = o or {} }
	deal:go(Desk.now)
	Net.send(p, "deal", deal:view())
	return true
end
function Desk.deal(p) return talks[p] and talks[p].deal end
function Desk.close(p)
	local q = talks[p]
	if not q then return end
	talks[p] = nil
	q.deal:pause(Desk.now)
	Net.send(p, "deal", false)
end
return Desk
