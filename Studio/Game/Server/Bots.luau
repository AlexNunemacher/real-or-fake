--[[
	REAL OR FAKE - the computer bidders. They fill the auction when only a few players are there, and see to it that nobody gets everything cheap.
	They only do what players can do too: run:call and run:bid of AuctionRun. How often they are right and how much they pay: Config.BOTS.

	Bots.make(rng, count, taken, spots) -> people for AuctionRun
	    taken    names that nobody may have, because players have them: { Ann = true } or { "Ann" }
	    spots    free bid stands: { 3, 5, 8 }. Everybody gets one of them as long as there are some. Without it nobody has a stand, then write person.spot yourself
	Bots.step(run, rng, now)       after every run:step(now)
	Bots.finish(run, rng, now)     all calls and all bids they still want to make, at once. AuctionRun calls it before a stage ends early

	What they think is decided when they see a thing: is it real, and how much is it worth to me. run.lot.bots (lesson, first own fake) decides the first for all of them.
	Somebody who thinks it is fake can still give a few coins for it. That is a bid, so he says REAL from then on, like everybody who bids.
	In the lesson his own fake sells itself: he can only watch, so they bid quickly and nobody has to wait for his answer.
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Rules, Lines = require(Game.Config), require(Game.Rules), require(Game.Lines)
local Live = require(script.Parent.Live)
local Bots = {}

local BOTS, LOT = Config.BOTS, Config.LOT
local THINK = { 3, 12 } -- seconds: so long they look at a thing before they call
local count = 0 -- every computer bidder of this server has his own number
local minds = setmetatable({}, { __mode = "k" }) -- [lot] = what they think about it: { who = { [id] = { word, most, at, called } }, bids = bids they know about, at = time of their next bid }

local function take(rng, list) -- one of them, by chance. It is not in the list any more
	return table.remove(list, math.min(math.floor(rng:NextNumber() * #list) + 1, #list))
end
function Bots.make(rng, n, taken, spots)
	local names, looks, places, out = table.clone(Lines.names), table.clone(Live.looks), table.clone(spots or {}), {}
	while #out < n and #names > 0 do
		local name = take(rng, names)
		if not taken[name] and not table.find(taken, name) then
			count += 1
			table.insert(out, { id = "bot" .. count, name = name, bot = true, look = take(rng, looks), spot = take(rng, places), purse = math.huge, tests = 0 })
		end
	end
	return out
end

local function think(run, rng, now)
	local lot = run.lot
	local mind = minds[lot] or { who = {} }
	minds[lot] = mind
	for _, p in run.people do
		if p.bot and not mind.who[p.id] then
			local fake = lot.item.fake
			local right = rng:NextNumber() < BOTS.right[fake and fake.tier or "real"]
			local word = lot.bots or right == (fake == nil) and "real" or "fake"
			local most = Rules.looks(lot.item) * Rules.between(rng, word == "real" and BOTS.believes or BOTS.doubts) -- scratched things are worth less
			if lot.bots == "fake" then most = 0 end -- a bid would turn his call into REAL
			mind.who[p.id] = { word = word, most = most, at = math.min(now + Rules.between(rng, THINK), run.ends - 1) }
		end
	end
	return mind
end

local function call(run, mind, now) -- everybody whose time has come. Without now: all of them
	for _, p in run.people do
		local me = mind.who[p.id]
		if me and not me.called and (not now or now >= me.at) then
			me.called = true
			run:call(p.id, me.word == "fake")
		end
	end
end
local function bid(run, rng, mind) -- one of those who still want it goes higher. false = nobody does
	local want = {}
	for _, p in run.people do
		local me = mind.who[p.id]
		local small, big = nil, nil
		if me then small, big = run:next(p.id) end -- nil: he has the highest bid already, or nobody can go higher
		if small and small <= me.most then table.insert(want, { p.id, big <= me.most and big or small }) end
	end
	if #want == 0 then return false end
	local q = Rules.one(rng, want)
	return run:bid(q[1], q[2])
end
local function fair(run, now) -- after their bid a child must have time to answer. A late bid makes the time longer, but not every time, and never in the small auction
	local left = run.ends - now
	if left <= LOT.LATE and not run.practice then left += math.min(LOT.LATE, LOT.LATE_MOST - run.lot.late) end
	return left >= LOT.LATE
end

function Bots.step(run, rng, now)
	if run.stage ~= "inspect" and run.stage ~= "bid" then return end
	local lot, mind = run.lot, think(run, rng, now)
	call(run, mind, now)
	if run.stage ~= "bid" then return end
	local alone = run.practice and lot.seller ~= nil -- only computers bid here
	if mind.bids == lot.bids and now >= mind.at and (alone or fair(run, now)) and not bid(run, rng, mind) then mind.at = math.huge end -- nobody wants it for this price
	if mind.bids ~= lot.bids then mind.bids, mind.at = lot.bids, now + Rules.between(rng, alone and BOTS.quick or BOTS.every) end -- the bidding has begun, or somebody has bid: they wait
end
function Bots.finish(run, rng, now)
	if run.stage ~= "inspect" and run.stage ~= "bid" then return end
	local mind = think(run, rng, now)
	call(run, mind)
	while run.stage == "bid" and bid(run, rng, mind) do end
end

return Bots
