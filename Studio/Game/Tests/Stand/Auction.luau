-- stand-in for Auction: the small auction goes on when the test says so: local q = Auction.practices[1]; q.stamped(player, 1); q.over(player)
local Auction = { practices = {} }
function Auction.start() end
function Auction.step() end
function Auction.busy() return false end
function Auction.practice(p, lots, bots, over, stamped)
	local q = { player = p, lots = lots, bots = bots, over = over, stamped = stamped or function() end }
	table.insert(Auction.practices, q)
	return function() q.stopped = true end
end
return Auction
