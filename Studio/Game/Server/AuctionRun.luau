--[[
	REAL OR FAKE - the rules of the show for one auction, the big one on the stage or the small one of the lesson: who takes part, the stages and their times,
	tests, calls, bids, the stamp, rows, leaving and skipping. It knows no coins, no Stock and no players, only people: tables with a purse.
	Auction is built on top of it, Bots are the computer bidders. The rules in words: HOW THE GAME CODE WORKS.md, section 8.

	local run = AuctionRun.new({ id = "big" or "practice", of = 5, people = { person, ... }, rng = rng, now = now, finish = Bots.finish,
		next = function(n) return { item = item, seller = id, sellerName = "Ann", special = true, line = "...", bots = "real", easy = true, fx = "stars" } end, on = function(what, data) end })
	    of        so many lots
	    finish    makes all calls and bids that the computer bidders still want to make. Called before "inspect" ends and before "bid" ends early
	    next      asked right before lot n begins.  seller = id of the person who has sent it in, nil = a thing of the game.  sellerName is only needed for somebody who is not here.
	              line = what the host says about a thing of the game.  bots = "real" or "fake": what all computer bidders call, nil = everybody what he thinks
	              easy = the seller hears after the stamp that they went easy on him: his first own fake (Auction)
	              fx = the effect that everybody sees when the stamp has come down
	    on        "lot" a lot begins   "change" something in view or mine is different   "stamp" the result is there (data = result, see below)   "over" all lots are done, or nobody came.
	              Always exactly one of them, and view and mine are new after each. new itself tells nothing, the first lot begins with the first step
	person = { id = UserId or "bot1", name = "Ann", bot = true, look = "bear_2", spot = 1..8, purse = 450, tests = 2, gold = true }
	    bot, look  only computer bidders      spot  his bid stand, may be changed at any time (nil = none)      tests  so many in every lot      gold  his signs are golden
	    purse      what he may spend in all lots together. The run takes what he pays off it. It also keeps row, rights and gone in this table

	THE SMALL ONE (id = "practice") waits for its only player: every stage lasts LOT.PRACTICE seconds, or until he wants to go on. Only what he has begun himself goes on alone:
	    his first bid leaves LOT.BID seconds, his sentence for his own thing SAID seconds. His own thing sells itself: the bids are over LOT.QUIET seconds after the last one

	run:step(now)
	run.stage         "wait" (nobody is here yet, at most Config.DAY.WAIT seconds), "inspect", "bid", "reveal", "over"        run.ends    when it ends        run.began    when it began
	run.n             number of the lot, 0 before the first one        run.people    who takes part right now, in the order they came. Who comes in "bid" or "reveal" plays from the next lot on
	run.lot           nil in "wait" and "over". Only for Bots and the server, never send it: item, seller, special, bots, easy, top (highest bid), topId, bids (how many), late (seconds that late bids have added), result
	run:join(person)  run:leave(id)  run:gone(id)      gone = he has left the server. Who only leaves the stage: his bid and his call still count, also for his row
	                  Who comes back is the same person as before: purse, tests, call and row stay, only name, look and spot are taken from the new table
	run:call(id, fake) -> true, "real" or "fake"       run:bid(id, price) -> true, price       run:line(id, n) -> true, the sentence
	run:skip(id, n, stage, lead) -> true               he wants to go on. n, stage, lead = what he saw when he pressed: when it is not so any more he meant something else
	run:test(id, "scale") -> true, what the tool shows. The same tool again costs nothing
	                  false, reason:   "late" (not possible any more, or the price is not good any more), "unknown", "again", or a sentence for the player
	run:next(id)      -> small, big: every price from small to big that Rules.round gives is good for him now.   nil: he cannot bid
	run:view()        -> lot, for everybody.  winner, winnerId, price: only when it was sold.  fooled: how many said REAL to a fake, 0 when it was busted.  caught: how many said FAKE to it.
	                     worth: what it is really worth.  said = { [id] = "real" or "fake" }: on its way to a device Roblox makes texts out of UserIds that are keys, there it is said[tostring(id)]
	run:mine(id)      -> lotMe without key, or nil: he does not play in this lot.  won: he had the highest bid (he has it also when it was busted, then he pays nothing).
	                     coins: his row, and + price for the seller, - price for the buyer. The bonus and the refund are not in it, only Auction knows them.  easy: only the seller, and only after
	                     the stamp: before it that would tell him that his thing is a fake
	run:results()     -> results without day. Only real players are in it
	result = { n, item, special, seller,  truth = "real", "fake" or "odd",  busted,  price, winner (both nil: nobody pays),  right = { [id] = bool },  coins = { [id] = coins for his row },  fooled, caught,
	           ran = "seller" or "bidder": he has left the server before the stamp. Then there is no truth and nobody pays, wins or gets anything }
	    right and coins hold only real players who are still on the server. Not in right: who has not called, and the seller. Not in coins: who gets nothing
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Lines = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines)
local Forge = require(script.Parent.Forge)
local AuctionRun = {}
local Run = {}
Run.__index = Run

local LOT, ROW = Config.LOT, Config.AUCTION.row
local SEE = 2 -- seconds: so long everybody can see the result, also when all of them want to go on
local ANSWER = 5 -- seconds: so long somebody can answer when the computer has outbid him at the very end
local SAID = 2 -- seconds: in the small auction the looking ends so long after the player has chosen his sentence
local OWN, TOP = "This is your own item!", "You are the highest bidder!"

---------------------------------------------------------------- who takes part
local function find(list, id)
	for i, p in list do if p.id == id then return p, i end end
	return nil
end
-- what somebody has done in the lot that runs now, nil = he does not play in it
local function part(self, id) return self.lot and find(self.people, id) and self.lot.who[id] or nil end
local function enter(lot, p) lot.who[p.id] = lot.who[p.id] or { bot = p.bot, tests = {}, left = p.tests } end

local function add(self, person)
	local p = find(self.all, person.id)
	if p then p.name, p.look, p.spot, p.gold, p.gone = person.name, person.look, person.spot, person.gold, nil
	else
		p = person
		p.row, p.rights = 0, 0 -- right calls: in a row, and all of tonight
		table.insert(self.all, p)
	end
	if not find(self.people, p.id) then table.insert(self.people, p) end
	if self.stage == "inspect" then enter(self.lot, p) end
end
local function remove(self, id)
	local p, i = find(self.people, id)
	if p then table.remove(self.people, i) end
	return p
end

---------------------------------------------------------------- the stamp
local function count(lot, all) -- how many say REAL, how many FAKE. all = the computer bidders too
	local real, fake = 0, 0
	for _, me in lot.who do
		if me.call == "real" and (all or not me.bot) then real += 1 elseif me.call and (all or not me.bot) then fake += 1 end
	end
	return real, fake
end
local function seenThrough(lot) -- the thing of a player: only players decide, the computer bidders help when it is a tie. Still a tie: it has fooled them
	local real, fake = count(lot, lot.seller == nil)
	if real == fake then real, fake = count(lot, true) end
	return fake > real
end

local function stamp(self) -- now the truth is out, and the result is fixed
	local lot, item = self.lot, self.lot.item
	local truth = item.fake and "fake" or item.odd and "odd" or "real"
	local isFake = truth == "fake"
	local busted = isFake and seenThrough(lot)
	local sold = lot.top ~= nil and not busted
	local real, fake = count(lot, true)
	local r = {
		n = lot.n, item = item, special = lot.special, seller = lot.seller, truth = truth, busted = busted,
		price = sold and lot.top or nil, winner = sold and lot.topId or nil, right = {}, coins = {},
		fooled = isFake and not busted and real or 0, caught = isFake and fake or 0,
	}
	lot.result, lot.stamped = r, self.now
	table.insert(self.done, lot)
	for _, p in self.all do
		local me, own = lot.who[p.id] or {}, p.id == lot.seller
		if me.call then me.right = (me.call == "fake") == isFake end
		p.row = (own or me.right) and p.row + 1 or 0 -- a wrong or a missing call starts again, also for somebody who was not here
		if me.right then p.rights += 1 end
		local gain = p.row > 0 and ROW[math.min(p.row, #ROW)] or 0
		local pays = p.id == r.winner and r.price or 0
		p.purse -= pays
		me.eye = me.right and (lot.special and Config.EYE.special or Config.EYE.call) or 0
		me.coins = gain - pays + (own and r.price or 0)
		me.won = p.id == lot.topId or nil
		if not p.bot and not p.gone then
			r.right[p.id] = me.right
			r.coins[p.id] = gain > 0 and gain or nil
		end
	end
	self.on("stamp", r)
end

---------------------------------------------------------------- one stage after the other
local function go(self, stage, seconds) -- everybody has to press skip again
	self.stage, self.began, self.ends = stage, self.now, self.now + seconds
	for _, me in self.lot.who do me.skip = nil end
end
local function stop(self, ran) -- the seller or the highest bidder has left the server: this lot ends without a stamp
	local lot = self.lot
	lot.result = { n = lot.n, item = lot.item, special = lot.special, seller = lot.seller, right = {}, coins = {}, fooled = 0, caught = 0, ran = ran }
	lot.stamped = self.now
	go(self, "reveal", LOT.REVEAL - LOT.STAMP)
	self.on("stamp", lot.result)
end
local function begin(self) -- the next lot
	local q = self.bring(self.n + 1)
	local seller = q.seller and find(self.all, q.seller)
	local lines, rest = nil, nil -- what the seller can say: three that are different every time, and then all the others. In the small one only the three
	if q.seller then lines, rest = Lines.three(self.rng, "pitch") end
	if lines and not self.practice then table.move(rest, 1, #rest, #lines + 1, lines) end
	self.n += 1
	self.lot = {
		n = self.n, item = q.item, seller = q.seller, sellerName = q.sellerName or seller and seller.name, special = q.special or nil, bots = q.bots, easy = q.easy or nil,
		line = q.line, lines = lines, fx = q.fx, bids = 0, late = 0, who = {},
	}
	for _, p in self.people do enter(self.lot, p) end
	go(self, "inspect", self.practice and LOT.PRACTICE or LOT.INSPECT)
	self.on("lot")
end
local function close(self)
	self.lot, self.stage, self.ends = nil, "over", self.now
	self.on("over")
end
local function agreed(self) -- does everybody who plays in this lot want to go on? While they look and bid the seller has nothing to press, all of them only wait for his sentence. And who leads the bids can wait
	local pressed, lot, stage = false, self.lot, self.stage
	for _, p in self.people do
		local me = lot.who[p.id]
		if me and not p.bot then
			if me.skip then pressed = true
			elseif stage == "reveal" then return false
			elseif p.id == lot.seller then
				if stage == "inspect" and not lot.line then return false end
			elseif stage == "inspect" or p.id ~= lot.topId then return false end
		end
	end
	return pressed
end

local steps = {}
function steps.wait(self, now)
	for _, p in self.people do if not p.bot then begin(self) return end end
	if now >= self.ends then close(self) end
end
function steps.inspect(self, now)
	if now < self.ends and not agreed(self) then return end
	self.finish(self, self.rng, now)
	go(self, "bid", not self.practice and LOT.BID or self.lot.seller and LOT.QUIET or LOT.PRACTICE)
	self.on("change")
end
function steps.bid(self, now)
	if now < self.ends then
		if not agreed(self) then return end
		self.finish(self, self.rng, now)
		if not agreed(self) then -- the computer has outbid somebody who has not pressed skip
			self.ends = math.max(self.ends, now + ANSWER)
			self.on("change")
			return
		end
	elseif self.practice and self.lot.seller then self.finish(self, self.rng, now) end -- after a very late step of the server they may still want to bid. Without a bid his fake would have fooled nobody
	go(self, "reveal", self.practice and LOT.STAMP + LOT.PRACTICE or LOT.REVEAL)
	self.on("change")
end
function steps.reveal(self, now)
	if not self.lot.result then
		if now >= self.began + LOT.STAMP then stamp(self) end
	elseif now >= self.lot.stamped + SEE and (now >= self.ends or agreed(self)) then
		if self.n < self.of then begin(self) else close(self) end
	end
end
function steps.over() end

---------------------------------------------------------------- for everybody
function AuctionRun.new(o)
	local self = setmetatable({
		id = o.id, practice = o.id == "practice", of = o.of, rng = o.rng, now = o.now, finish = o.finish, bring = o.next, on = o.on,
		n = 0, stage = "wait", began = o.now, ends = o.now + Config.DAY.WAIT,
		people = {}, -- who takes part right now
		all = {}, -- everybody who has been here tonight
		done = {}, -- the lots with a stamp
	}, Run)
	for _, person in o.people do add(self, person) end
	return self
end

function Run:step(now)
	self.now = now
	steps[self.stage](self, now)
end
function Run:join(person)
	add(self, person)
	self.on("change")
end
function Run:leave(id) if remove(self, id) then self.on("change") end end
function Run:gone(id)
	local was, p, lot = remove(self, id), find(self.all, id), self.lot
	if p then p.gone = true end
	if lot and not lot.result and (lot.seller == id or lot.topId == id) then stop(self, lot.seller == id and "seller" or "bidder")
	elseif was then self.on("change") end
end

function Run:call(id, fake)
	local me, lot = part(self, id), self.lot
	if not me or lot.result then return false, "late" end
	if lot.seller == id then return false, OWN end
	if fake and lot.topId == id then return false, TOP end
	local word = fake and "fake" or "real"
	if me.call ~= word then
		me.call = word
		self.on("change")
	end
	return true, word
end
function Run:test(id, tool)
	local me, what = part(self, id), Config.FINDS[tool]
	if not me or self.stage == "reveal" then return false, "late" end
	if not what then return false, "unknown" end
	if self.lot.seller == id then return false, OWN end
	if not me.tests[what] then
		if me.left < 1 then return false, "No more tests for this item!" end
		me.left -= 1
		me.tests[what] = true
		self.on("change")
	end
	return true, (Forge.read(self.lot.item, what)) -- only what it shows, not if it is wrong
end
function Run:line(id, n)
	local lot = self.lot
	if not part(self, id) or self.stage ~= "inspect" then return false, "late" end
	if lot.seller ~= id then return false, "This is not your item!" end
	if not lot.lines[n] then return false, "unknown" end
	if lot.line then return false, "again" end
	lot.line = lot.lines[n]
	if self.practice then self.ends = math.min(self.ends, self.now + SAID) end
	self.on("change")
	return true, lot.line
end
function Run:skip(id, n, stage, lead)
	local me = part(self, id)
	if not me or n and n ~= self.n or stage and stage ~= self.stage or lead and self.lot.topId ~= id then return false, "late" end
	if self.stage == "inspect" and not me.call and self.lot.seller ~= id then return false, "Say REAL or FAKE first!" end
	me.skip = true -- the next step looks if all have pressed
	return true
end

function Run:next(id)
	local me, lot, p = part(self, id), self.lot, find(self.people, id)
	if not me or self.stage ~= "bid" or me.skip or lot.seller == id or lot.topId == id then return nil end
	local small, big = Rules.nextBids(lot.item.id, lot.top)
	if not small or small > p.purse then return nil end
	if big > p.purse then big = p.purse // Rules.step(p.purse) * Rules.step(p.purse) end -- the highest price that he has the coins for
	return small, big
end
function Run:bid(id, price)
	local me, lot, p = part(self, id), self.lot, find(self.people, id)
	if not me or self.stage ~= "bid" then return false, "late" end
	if lot.seller == id then return false, OWN end
	if lot.topId == id then return false, TOP end
	if me.skip then return false, "You are out for this item!" end
	local small, big = Rules.nextBids(lot.item.id, lot.top)
	if not small or price < small or price > big or Rules.round(price) ~= price then return false, "late" end
	if price > p.purse then return false, "That is more than you can spend!" end
	if self.practice then
		if lot.seller then self.ends = self.now + LOT.QUIET
		elseif not p.bot then self.ends = math.min(self.ends, self.now + LOT.BID) end
	elseif self.ends - self.now <= LOT.LATE then
		local more = math.min(LOT.LATE, LOT.LATE_MOST - lot.late)
		lot.late += more
		self.ends += more
	end
	local before = lot.topId and lot.who[lot.topId]
	if before then before.skip = nil end -- he wanted to go on because he was the highest. Now he may answer
	lot.top, lot.topId = price, id
	lot.bids += 1
	me.call = "real" -- who bids believes in it
	self.on("change")
	return true, price
end

---------------------------------------------------------------- what people may know
function Run:view()
	local lot = self.lot
	local out = { run = self.id, n = self.n, of = self.of, stage = self.stage, ends = self.ends, people = {}, calls = 0, callers = 0 }
	for _, p in self.all do
		local here, me = find(self.people, p.id), lot and lot.who[p.id]
		if here and (me or not lot) or me and me.call then -- who has gone away after his call still counts, but nobody stands at his place
			table.insert(out.people, { id = p.id, name = p.name, look = p.look, spot = here and p.spot or nil, gold = p.gold })
			if me and p.id ~= lot.seller then out.callers += 1 end
			if me and me.call then out.calls += 1 end
		end
	end
	if not lot then return out end
	local item, r = lot.item, lot.result
	out.id, out.level, out.special = item.id, Catalog.items[item.id].level, lot.special
	out.seller, out.sellerId, out.line = lot.sellerName, lot.seller, lot.line
	out.top, out.topId, out.bids = lot.top, lot.topId, lot.bids
	out.topName = lot.topId and find(self.all, lot.topId).name
	out.small, out.big = Rules.nextBids(item.id, lot.top)
	if not r then return out end -- everything below is a secret until the stamp
	if r.ran then out.ran = r.ran return out end
	out.truth, out.tier, out.flaws = r.truth, item.fake and item.fake.tier, Forge.flaws(item)
	out.busted, out.fooled, out.caught, out.price, out.winnerId, out.worth = r.busted, r.fooled, r.caught, r.price, r.winner, Rules.value(item)
	out.winner, out.fx = r.winner and out.topName, lot.fx
	out.said = {}
	for id, me in lot.who do out.said[id] = me.call end
	return out
end
function Run:mine(id)
	local me, lot, p = part(self, id), self.lot, find(self.people, id)
	if not me then return nil end
	local own = lot.seller == id
	return {
		run = self.id, n = lot.n, call = me.call, tests = Forge.tests(lot.item, me.tests), left = me.left, purse = p.purse,
		lead = lot.topId == id or nil, skip = me.skip, row = p.row, next = ROW[math.min(p.row + 1, #ROW)], mine = own or nil, lines = own and lot.lines or nil,
		right = me.right, eye = me.eye, coins = me.coins, won = me.won, -- these four come with the stamp
		easy = own and lot.result and not lot.result.ran and lot.easy or nil,
	}
end

function Run:results()
	local out, best = {}, 1 -- best = price as part of the worth. 1 = no bargain at all
	local function try(what, n, new) -- whoever is just as good as the best one has won too
		local was = out[what]
		new.n = n
		if n > (was and was.n or 0) then out[what] = new
		elseif was and n == was.n then was.also = was.also or {}; table.insert(was.also, { by = new.by, id = new.id }) end
	end
	for _, p in self.all do if not p.bot then try("eyes", p.rights, { name = p.name, by = p.id }) end end
	for _, lot in self.done do
		local r = lot.result
		if lot.seller then try("bluff", r.fooled, { name = lot.sellerName, by = lot.seller, id = lot.item.id }) end
		local buyer = r.winner and find(self.all, r.winner)
		if not buyer or buyer.bot or r.truth == "fake" then continue end
		local worth, was = Rules.value(lot.item), out.bargain
		local q = { by = buyer.id, id = lot.item.id, price = r.price, worth = worth }
		if r.price / worth < best then
			best, q.name = r.price / worth, buyer.name
			out.bargain = q
		elseif was and r.price / worth == best and was.by ~= q.by then -- the first price is the same part of the worth for every thing, so this happens
			was.also = was.also or {}
			local has = false
			for _, x in was.also do has = has or x.by == q.by end
			if not has then table.insert(was.also, q) end -- everybody once, also with two of them
		end
	end
	return out
end

return AuctionRun
