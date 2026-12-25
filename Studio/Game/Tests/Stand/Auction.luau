-- stand-in for Auction: the small auction begins and ends when the test says so: Auction.practices[1].over(player)
local Auction = { practices = {} }
function Auction.start() end
function Auction.step() end
function Auction.busy() return false end
function Auction.practice(p, lots, bots, over)
	local q = { player = p, lots = lots, bots = bots, over = over }
	table.insert(Auction.practices, q)
	return function() q.stopped = true end
end
return Auction
