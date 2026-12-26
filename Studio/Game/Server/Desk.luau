--[[
	REAL OR FAKE - one talk per player, at his counter or at a stall. This is the only place where things are bought:
	the rules of a talk are in Deal, here coins and things change hands, always in one go.

	Desk.open(player, deal, { over = fn(player, deal), may = fn(player, deal) -> bool, reason }) -> true  or  false, "busy" / "loading"
	    may     asked before every purchase: is the thing still there?
	    over    the talk has ended and everything is paid. It is not called when the talk is only put aside
	Desk.close(player)          puts the talk aside, nothing has happened. Desk.open with the same deal goes on where it was
	Desk.deal(player) -> deal or nil
	Desk.start()   Desk.step(now)
	Wish       deal: one step of the talk, or "aside": put it aside
	Message    deal: all that the player may know, after every step and once more at the end. false = put aside
	Bus        pointed: he has found a mistake or a scratch, at his counter or at a stall
]]
local Net = require(game:GetService("ReplicatedStorage").Game.Net)
local S = script.Parent
local Bus, Profiles, Stock, Models, Shops = require(S.Bus), require(S.Profiles), require(S.Stock), require(S.Models), require(S.Shops)
local Desk = {}

local talks = {} -- [player] = { deal, o }
local clock = 0 -- the time of the last step

local function full(player) return Stock.free(player) < 1 or nil end
local function show(player, deal) Net.send(player, "deal", deal:view()) end

local function finish(player, q)
	local deal, over = q.deal, q.deal.over
	local item, how, from = deal.item, over.how, deal.kind == "stall" and "stall" or "customer"
	talks[player] = nil
	Models.drop(player, deal.key) -- the key stays in the last view: the device has a copy and shows what was wrong
	if how == "bought" or how == "cheap" then
		assert(Stock.pay(player, over.price, from), "Desk: he cannot pay, that was looked at before")
		item.paid, item.from = over.price, from
		Stock.add(player, item)
		over.uid, over.slot = item.uid, Stock.slot(player)
		Bus.fire("bought", player, item, over.price, from)
	elseif how == "sent" then Stock.earn(player, over.coins, "bounty") end
	if how == "sent" or how == "cheap" then Bus.fire("caught", player, item, from) end
	show(player, deal)
	Bus.fire("over", player, deal)
	if q.o.over then q.o.over(player, deal) end
end

function Desk.open(player, deal, o)
	if not Profiles.get(player) then return false, "loading" end
	if talks[player] then return false, "busy" end
	talks[player] = { deal = deal, o = o or {} }
	deal.key, deal.full = Models.give(player, deal.item), full(player)
	deal:go(clock)
	show(player, deal)
	return true
end
function Desk.close(player)
	local q = talks[player]
	if not q then return end
	talks[player] = nil
	Models.drop(player, q.deal.key)
	q.deal:pause(clock)
	Net.send(player, "deal", false)
end
function Desk.deal(player) return talks[player] and talks[player].deal end

function Desk.step(now)
	clock = now
	for player, q in table.clone(talks) do
		if talks[player] ~= q then continue end -- the end of another talk has closed this one
		q.deal:step(now)
		if q.deal.over then finish(player, q)
		elseif q.deal.kind == "counter" and not Shops.near(player) then Desk.close(player) end
	end
end

function Desk.start(now)
	clock = now or 0
	Net.handle("deal", { act = "word", what = "word?", price = "int?" }, function(player, wish)
		local q = talks[player]
		if not q then return false, "late" end
		local deal = q.deal
		if wish.act == "aside" then -- the cross in the window: he wants to do something else first. The seller waits, nothing is lost
			if deal.only then return false, "only" end
			Desk.close(player)
			return true
		end
		-- everything that can say no comes before the step: a no costs no heart and never leaves half a trade.
		-- For an offer his own price counts and not whether the seller would take it. Otherwise "Your back room is full!" would tell the secret lowest price
		local price = wish.act == "offer" and wish.price and math.min(wish.price, deal.ask) or deal:cost(wish.act)
		if price > 0 then
			if Stock.coins(player) < price then return false, Stock.why(player, price) end
			if Stock.free(player) < 1 then return false, "Your back room is full!" end
			if q.o.may then
				local ok, reason = q.o.may(player, deal)
				if not ok then return false, reason end
			end
		end
		local ok, reason = deal:act(wish.act, wish, clock)
		if not ok then return false, reason end
		if deal.over then finish(player, q) else show(player, deal) end
		if wish.act == "wrong" and deal.found[wish.what] then Bus.fire("pointed", player, wish.what) end
		return true
	end)
	Bus.hello("deal", function(player) return talks[player] and talks[player].deal:view() end)
	Bus.on("stock", function(player) -- an angry buyer can fill the back room while he talks
		local q = talks[player]
		if q and q.deal.full ~= full(player) then
			q.deal.full = full(player)
			show(player, q.deal)
		end
	end)
	Bus.on("leaving", function(player)
		local q = talks[player]
		if q then talks[player] = nil; Models.drop(player, q.deal.key) end
	end)
end

return Desk
