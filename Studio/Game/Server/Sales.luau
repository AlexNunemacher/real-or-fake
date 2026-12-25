--[[
	REAL OR FAKE - one player buys a thing of another player. Two saved games have to change, and on the way everything can go wrong: the server dies,
	the store gives no answer, one of them leaves. So first both get a note, then the record of this sale is written, once and for ever, and only what
	stands in the record counts. Who has left gets his part when he comes back (Profiles does it). Step by step: HOW THE GAME CODE WORKS.md, section 7.

	Sales.start(seller, buyer, { item =, pays =, gets =, refund = bool }, done)
	    The thing lies in data.auction.item of the seller, just as he would get it back.  item = the same thing the way the buyer gets it.
	    pays, gets    coins.  refund = the market has paid a part of it, that counts in data.refunds
	    done(sold, item)    when it is decided. false = it did not work: the thing is back, nobody has paid.  item = the thing in the back room of the buyer, nil when he is gone
	Sales.wait        a test can replace it
]]
local HttpService = game:GetService("HttpService")
local S = script.Parent
local Store, Profiles, Stock = require(S.Store), require(S.Profiles), require(S.Stock)
local Sales = { wait = task.wait }

local AGAIN = 10 -- seconds until we ask the store again
local records = Store.open("Sales_v1")

local function save(...) -- all of them at the same moment: whoever leaves from now on takes his note along, and leaving changes nothing. true = everything is written
	local open, good, me = select("#", ...), true, nil
	for _, player in { ... } do
		task.spawn(function()
			good = Profiles.save(player) and good
			open -= 1
			if open == 0 and me then task.spawn(me) end
		end)
	end
	if open > 0 then
		me = coroutine.running()
		coroutine.yield()
	end
	return good
end

function Sales.start(seller, buyer, q, done)
	local id = HttpService:GenerateGUID(false)
	local giver, taker = Profiles.get(seller), Profiles.get(buyer)
	assert(Stock.hold(buyer, id, q.pays), "Sales: he does not have the coins") -- before the notes, so a mistake leaves none behind
	giver.auction.sale, taker.buys[id] = id, q.refund and "refund" or true
	if q.refund then taker.refunds += 1 end

	task.spawn(function()
		local record = { off = true }
		if save(seller, buyer) then
			local ok, answer
			repeat -- no answer: it may be written all the same. So nothing moves until we know
				ok, answer = records:update(id, function(old) return old or { pays = q.pays, gets = q.gets, item = q.item } end)
				if not ok then Sales.wait(AGAIN) end
			until ok
			record = answer
		end
		-- One of them can be gone by now, or gone and here again. Then his saved game knows the end already, and the note is not there any more
		local a, b, thing = Profiles.get(seller), Profiles.get(buyer), nil
		if a and a.auction and a.auction.sale == id then
			local item = a.auction.item
			a.auction = nil
			if record.off then Stock.add(seller, item) else Stock.earn(seller, record.gets, "auction") end
		end
		if b and b.buys[id] then
			b.buys[id] = nil
			Stock.hold(buyer, id, nil)
			if not record.off then
				Stock.pay(buyer, record.pays, "auction")
				thing = Stock.add(buyer, record.item)
			elseif q.refund then b.refunds -= 1 end
		end
		done(not record.off, thing)
		save(seller, buyer)
	end)
end

return Sales
