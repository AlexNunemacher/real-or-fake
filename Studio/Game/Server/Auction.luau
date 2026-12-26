--[[
	REAL OR FAKE - the auction with real coins and real things. AuctionRun knows the rules of the show, Bots are the computer bidders. Here both meet the players:
	who sends in what, who stands where, whose turn it is, what the screens get, and what the stamp means for coins and things.

	Auction.start(now)   Auction.step(now)
	Auction.busy() -> bool      the show goes on. The Clock waits for it
	Auction.run                 the show on the stage (AuctionRun), nil until the first bell of the day. Only tests look at it
	Auction.practice(player, { { item =, mine = true, bots = "real" }, ... }, bidders, over, stamped) -> stop
	    a small auction only for him, wherever he stands (Tutorial). mine = his own thing, it comes from outside and ends in his back room, or it is sold.
	    bots = what all computer bidders call. over(player) when it has ended by itself. stop() ends it at once, as if he had left
	    stamped(player, 1): the first of these things has had its stamp, and in the same moment coins and things have changed hands. Whoever stops it before that has changed nothing
	Wishes    send, stand, leave, call, lotTest, bid, line, skip, throw

	THE FIRST OWN FAKE of a player on the big stage (data.first.believed): all computer bidders believe it, when it is Common or Rare and nobody else of flesh and blood takes part.
	He shall see once how it feels. The screen says so after the stamp (lotMe.easy), and the Bus gets no "fooled".
]]
local CollectionService, TextService = game:GetService("CollectionService"), game:GetService("TextService")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Lines, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines), require(Game.Net)
local S = script.Parent
local Bus, Live, Forge, AuctionRun, Bots, Clock = require(S.Bus), require(S.Live), require(S.Forge), require(S.AuctionRun), require(S.Bots), require(S.Clock)
local Profiles, Stock, Sales, Models, Shops, Desk, Extras = require(S.Profiles), require(S.Stock), require(S.Sales), require(S.Models), require(S.Shops), require(S.Desk), require(S.Extras)
local Offers = require(S.Offers)
local Auction = { rng = Random.new() }

local AUCTION, LOT = Config.AUCTION, Config.LOT
local DESK = 9 -- the spot of the host: 1 to 8 are the bid stands, this is the big desk on the stage
local BIDS = "auction" -- the coins of the highest bid are held under this word
local clock = 0
local sent = {} -- players who have sent something in
local luck = {} -- [UserId] = a number by chance, the same the whole day: who takes his thing back and sends it in again must not get a better place
local crowd = {} -- [player] = true: he stands at the stage already, but the bell still rings
local special, before = nil, {} -- the last thing of tonight, and the ids of the last days
local big -- the show on the stage, nil = none today yet
local small = {} -- [player] = his practice auction
--[[
	a show = { run,
		here = { [UserId] = player }: everybody on this server who has played in it          only = player (practice)
		top = player whose bid is held          more = { [UserId] = { coins =, refund =, saves = } }: what we add to his result
		view, count = what the screens know and how often it has changed          told = { [player] = count }          mine = { [player] = his last lotMe }
		news = something is new          over = all lots are done          close = what happens then          key = of the model in his drawer (practice)
		model = on the stage          fall = when the stamp hits the table (big)          stop = ends it at once, stamped = whom to tell after a stamp (practice)
		host = UserId of the player who has bought this evening          thrown = { [UserId] = how many throws at this item } (big) }
]]

local function called(item) return Catalog.items[item.id].name end
local function toast(player, text, kind, icon) Net.send(player, "toast", { text = text, kind = kind or "info", icon = icon or "hammer", long = #text > 45 or nil }) end -- two sentences: they stay longer
local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in a do if not same(v, b[k]) then return false end end
	for k in b do if a[k] == nil then return false end end
	return true
end

---------------------------------------------------------------- what waits for tonight
local function waiting(player) -- his thing that waits for its turn
	for _, item in Stock.items(player) do if item.at == "auction" then return item end end
	return nil
end
local function line() -- who was left out most often comes first, then chance decides
	local list = table.clone(sent)
	table.sort(list, function(a, b)
		local x, y = Profiles.get(a).waited, Profiles.get(b).waited
		if x ~= y then return x > y end
		return luck[a.UserId] < luck[b.UserId]
	end)
	return list
end
local function board() -- everybody may see who, but never what
	local rows = {}
	for i, player in line() do rows[i] = { player.DisplayName } end
	Live.board("Next", rows)
end
local function forget(player) -- nothing of him waits any more
	local i = table.find(sent, player)
	if not i then return end
	table.remove(sent, i)
	Profiles.tell(player, { send = false })
	board()
end
local function off(player, item) -- his thing does not lie on the stage any more. The note of an older sale that is still open stays
	local data = Profiles.get(player)
	if data.auction and data.auction.item == item then data.auction = nil end
end
local function home(player, item) -- his thing comes back from the stage. A thing of the game has no home
	if not player then return end
	off(player, item)
	Stock.add(player, item)
end

---------------------------------------------------------------- the screens
local function part(show, player) -- his own part of the lot
	local id = player.UserId
	local me, more = show.run:mine(id), show.more[id]
	if not me then return false end
	if more and me.coins then me.coins, me.refund, me.saves = me.coins + more.coins, more.refund, more.saves end
	me.key = show.key
	return me
end
local function tell(show) -- whoever does not know the latest news gets it. His own part comes first: the news with the truth in it makes his screen say if he was right
	if show.news then
		show.news = false
		local view = show.run:view()
		if view.said then -- a UserId cannot travel as a key, only as a text
			local said = {}
			for id, word in view.said do said[tostring(id)] = word end
			view.said = said
		end
		if not same(view, show.view) then show.view, show.count = view, show.count + 1 end
	end
	for _, player in show.here do
		local me = part(show, player)
		if not same(me, show.mine[player] or false) then
			show.mine[player] = me
			Net.send(player, "lotMe", me)
		end
	end
	for player in show.only and { [show.only] = true } or Profiles.all() do
		if show.told[player] ~= show.count and (show.only or not player:GetAttribute("Learning")) then
			show.told[player] = show.count
			Net.send(player, "lot", show.view)
		end
	end
end

---------------------------------------------------------------- coins and things
local function hold(show) -- only the coins of the highest bidder are held. Who is outbid has his back at once
	local lot = show.run.lot
	local top = lot and not lot.result and show.here[lot.topId] or nil
	if show.top and show.top ~= top then Stock.hold(show.top, BIDS, nil) end
	show.top = top
end

local function unseen(player, item) table.insert(Profiles.get(player).news, { text = "Your " .. called(item) .. " got no stamp. It is in your back room.", kind = "info", icon = "hammer" }) end -- he is on his way out: he reads it when he comes again
-- the stamp has come down, or somebody has left before it. r = result of AuctionRun, it does not change any more
local function result(show, r)
	hold(show)
	local item, price, isFake = r.item, r.price, r.truth == "fake"
	local seller, buyer = show.here[r.seller], show.here[r.winner]
	local function away(player, text, kind, icon) if player and not show.run:mine(player.UserId) then toast(player, text, kind, icon) end end -- he does not look at the stage any more
	if r.ran == "bidder" then -- nobody has seen the truth: he may send it in again
		item.ran = nil
		home(seller, item)
		away(seller, "The highest bidder has left. Your " .. called(item) .. " is in your back room.")
		return
	elseif r.ran then -- the seller himself. Not once more on this server: otherwise he could save every fake in the last second
		home(seller, item)
		if seller and show == big then unseen(seller, item) end -- in the small auction Tutorial takes the duck away again
		return
	end
	if show == big then
		show.fall = clock + LOT.FALL
		if seller then Bus.fire("stage", seller, item, price ~= nil) end
	end

	item.state = r.truth
	if isFake then
		item.fooled = (item.fooled or 0) + r.fooled
		item.trophy = not buyer or nil -- nobody will ever buy it again
	end
	local bonus, refund, saves = 0, 0, nil -- saves = so often the market will still help him after this one
	if seller and price and not isFake and not item.bonus and (item.from == "customer" or item.from == "stall") then
		bonus = math.max(math.min(price * AUCTION.bonus, Rules.round(Rules.looks(item) * AUCTION.bonusMost) - price), 0)
	end
	if buyer and isFake and Profiles.get(buyer).refunds < AUCTION.refunds then refund, saves = math.min(price, AUCTION.refundMost), AUCTION.refunds - Profiles.get(buyer).refunds - 1 end
	if seller then show.more[r.seller] = { coins = bonus } end
	if buyer then show.more[r.winner] = { coins = refund, refund = refund > 0 and refund or nil, saves = saves } end

	for id, coins in r.coins do Stock.earn(show.here[id], coins, "row") end
	for id, right in r.right do Bus.fire("called", show.here[id], right, item, r.special and "special" or "lot") end
	if seller and isFake and show == big then
		if r.fooled > 0 and not show.run.lot.easy then Bus.fire("fooled", seller, item, r.fooled) end
		local first = Profiles.get(seller).first
		if not first.believed then first.believed = true; Profiles.tell(seller, { first = first }) end -- the next one has to be good enough, however this one went
	end

	local new = buyer and table.clone(item) -- the buyer knows nothing of what the owner before him has measured and written on it
	if new then -- only his copy has used up the doubled price: when the sale does not work she may try again
		new.from, new.paid, new.tested, new.sticker, new.claimed = "auction", price - refund, {}, nil, nil
		new.bonus = new.bonus or bonus > 0 or nil
	end
	local function done(sold, thing) -- thing = what lies in the back room of the buyer now, nil when he is gone
		if sold then
			if Profiles.get(seller) then Bus.fire("sold", seller, item, price, "auction") end
			if thing then Bus.fire("bought", buyer, thing, price, "auction") end
			return
		end
		if Profiles.get(seller) then toast(seller, "The sale did not work. Your " .. called(item) .. " is in your back room.") end
		if Profiles.get(buyer) then toast(buyer, "The sale did not work. You keep your coins!") end
	end
	if seller and buyer then Sales.start(seller, buyer, { item = new, pays = price - refund, gets = price + bonus, refund = refund > 0 }, done)
	else -- only one saved game changes: all in one go
		if buyer then
			if refund > 0 then Profiles.get(buyer).refunds += 1 end
			assert(Stock.pay(buyer, price - refund, "auction"), "Auction: he cannot pay, but his coins were held")
			Stock.add(buyer, new)
		end
		if seller and price then
			off(seller, item)
			Stock.earn(seller, price + bonus, "auction")
		end
		if seller and (isFake or not price) then home(seller, item) end -- a fake that a computer bidder has bought comes back too
		if price then done(true, new) end
	end

	away(buyer, "You bought " .. called(item) .. " for " .. Rules.money(price or 0) .. (isFake and ". It is a FAKE!" or "!"), isFake and "bad" or "good")
	away(seller, price and "Your " .. called(item) .. " was sold for " .. Rules.money(price + bonus) .. "!"
		or r.busted and "Busted! Your " .. called(item) .. " is a trophy now." or "Nobody bought your " .. called(item) .. ". It is in your back room.", price and "good" or "info", price and "coin" or nil)
end

---------------------------------------------------------------- shows
local function person(player) -- how AuctionRun knows him. Everybody has the stand with the number of his shop
	return {
		id = player.UserId, name = player.DisplayName, spot = big and big.host == player.UserId and DESK or Shops.plot(player), purse = math.floor(Stock.coins(player) * AUCTION.half),
		tests = AUCTION.tests + (Extras.has(player, "popcorn") and 1 or 0), gold = Offers.has(player, "gold") or nil,
	}
end
local function open(id, of, people, bring, close)
	local show = { here = {}, more = {}, told = {}, mine = {}, thrown = {}, count = 0, news = true, close = close }
	show.run = AuctionRun.new({ id = id, of = of, people = people, rng = Auction.rng, now = clock, finish = Bots.finish, next = bring, on = function(what, r)
		show.news = true
		if what == "lot" then
			show.more, show.thrown = {}, {}
			for id, player in show.here do if show.run:mine(id) then Desk.close(player) end end -- he may have gone home while he was waiting for his first item. Now the auction window comes in front of the counter, and his customer waits
		elseif what == "stamp" then
			result(show, r)
			if show.stamped and not r.ran then show.stamped(show.only, r.n) end
		elseif what == "over" then show.over = true end
		hold(show)
	end })
	return show
end
local function step(show, now)
	show.run:step(now)
	Bots.step(show.run, Auction.rng, now)
	tell(show)
	if show.over then
		show.over = nil
		show.close()
	end
end

---------------------------------------------------------------- the big one, on the stage
local function map(...)
	local x = workspace:FindFirstChild("Map")
	for _, name in { ... } do x = x and x:FindFirstChild(name) end
	return x
end
local function present(item, n) -- puts it onto the table, nil = the covered thing comes back
	if big.model then big.model:Destroy() end
	big.model, big.fall = nil, nil
	workspace:SetAttribute("Reveal", nil)
	for _, x in CollectionService:GetTagged("MysteryItem") do Models.hide(x, item ~= nil) end
	local spot, room = map("Stage", "Auction stage", "ItemSlot"), Config.ROOM.stage
	if not item or not spot then return end
	big.model = Models.full(item, Models.world("Stage"), spot.CFrame, room[1], room[2], room[3])
	big.model.Name = "Lot"
	big.model:SetAttribute("N", n)
end
local function crew() -- as many computer bidders as tonight needs, on stands that nobody else wants
	local run, names, used, bots, free, players = big.run, {}, {}, {}, {}, 0
	for player in Profiles.all() do names[player.DisplayName] = true end
	for _, p in run.people do
		names[p.name] = true
		if p.bot then table.insert(bots, p) else players += 1 end
		if p.spot then used[p.spot] = true end
	end
	for i = 1, Config.PLOTS do if not used[i] then table.insert(free, i) end end
	local want = math.max(AUCTION.bidders - players, AUCTION.botsLeast)
	while #bots > want do run:leave(table.remove(bots).id) end
	for _, p in bots do p.spot = p.spot or table.remove(free) end
	for _, p in Bots.make(Auction.rng, want - #bots, names, free) do run:join(p) end
end
local function turn() -- the next thing of a player who takes part. It leaves his back room and lies on the stage
	local here = {}
	for _, p in big.run.people do here[p.id] = true end
	for _, player in line() do
		local item, data = waiting(player), Profiles.get(player)
		if item and here[player.UserId] then
			Stock.remove(player, item.uid)
			item.at = nil
			data.auction, data.waited = { item = item }, 0
			forget(player)
			return item, player
		end
	end
	return nil
end
local function gentle(item, seller) -- his first own fake here, and he is alone with the computer: all of them believe it
	local level = Catalog.items[item.id].level
	if not item.fake or level ~= "Common" and level ~= "Rare" or Profiles.get(seller).first.believed then return nil end
	for _, p in big.run.people do if not p.bot and p.id ~= seller.UserId then return nil end end
	return true
end
local function bring(n)
	crew()
	local last, item, seller = n == LOT.COUNT, nil, nil
	if last then item = special else item, seller = turn() end
	item = item or Forge.house(Auction.rng, big.shown)
	big.shown[item.id] = true
	item.ran = game.JobId -- never again on this server, whoever has it: everybody has seen the truth
	present(item, n)
	local easy = seller and gentle(item, seller) or nil
	return {
		item = item, special = last, seller = seller and seller.UserId, line = not seller and Lines.say(Auction.rng, last and "special" or "house") or nil, bots = easy and "real", easy = easy,
		fx = seller and Offers.look(seller, "fx") or nil,
	}
end
local function finish() -- the evening is over: what had no turn goes back
	present(nil)
	for _, player in table.clone(sent) do
		local item, data = waiting(player), Profiles.get(player)
		local came = big.here[player.UserId] ~= nil
		if came then data.waited += 1 end
		Stock.move(player, item.uid, "back")
		forget(player)
		toast(player, "Your " .. called(item) .. (came and " had no turn. Send it again, then you go first!" or " is back. Come to the stage when the bell rings!"))
	end
	local best, players, stays = big.run:results(), 0, {}
	best.day = Clock.day
	for _, p in big.run.people do stays[p.id] = true end
	for _ in big.here do players += 1 end
	for id, player in big.here do
		Net.send(player, "results", best)
		if stays[id] then Bus.fire("night", player, players) end -- whoever has gone home before has not seen it until the end
	end
end
local function seat(player) -- where he stands during the show: at his bid stand, or at the big desk when it is his evening
	local n = Shops.plot(player)
	local spot = (big and big.host == player.UserId or not big and Offers.first(player)) and map("Stage", "Auction stage", "Host desk", "HostSpot") or map("Yard", "Auction yard", "Bid stand " .. n, "BidSpot_" .. n)
	if spot then Shops.put(player, spot.CFrame) end
end
local function join(player)
	local p, run = person(player), big.run
	for _, other in run.people do
		if other.bot and other.spot == p.spot then other.spot = nil end -- the computer bidder looks for another stand
	end
	big.here[p.id] = player
	run:join(p)
	for _, q in run.people do if q.id == p.id then q.tests = p.tests end end -- he may have been here before, and has bought popcorn meanwhile
end
local function phases(phase)
	if phase == "Shop" then
		if big then for player in Profiles.all() do if not player:GetAttribute("Learning") then Net.send(player, "lot", false) end end end
		big, Auction.run, crowd, luck = nil, nil, {}, {}
		local taken = {}
		for _, id in before do taken[id] = true end
		special = Forge.special(Auction.rng, taken)
		table.insert(before, special.id)
		if #before > AUCTION.again then table.remove(before, 1) end
		workspace:SetAttribute("Special", Catalog.items[special.id].level)
	elseif phase == "Auction" then
		big = open("big", LOT.COUNT, {}, bring, finish)
		big.shown = special and { [special.id] = true } or {} -- the game never brings the same kind twice in one evening
		Auction.run = big.run
		local show = Offers.begin(crowd)
		big.host = show and show.player.UserId -- when his connection breaks he comes back as another player object, and it is still his evening
		for player in crowd do -- somebody has gone home again while the bell rang, or talks at a stall: the show begins, he comes too. And the first one in the line of the hosts may be missing, then the next one stands at the big desk now
			Desk.close(player)
			seat(player)
			join(player)
		end
		crowd = {}
	end
end

function Auction.busy() return big ~= nil and big.run.stage ~= "over" end
function Auction.step(now)
	clock = now
	if Auction.busy() then
		step(big, now)
		if big.fall and now >= big.fall then
			big.fall = nil
			workspace:SetAttribute("Reveal", big.run.lot.item.fake and "FAKE" or "REAL")
		end
	elseif big then tell(big) end
	for player, show in table.clone(small) do if small[player] == show then step(show, now) end end
end

---------------------------------------------------------------- the small one of the lesson
function Auction.practice(player, lots, bidders, over, stamped)
	if small[player] then small[player].stop() end -- only one at a time
	local show
	local function clear() -- the thing he looked at
		if show.key then Models.drop(player, show.key) end
		show.key = nil
	end
	local function close()
		clear()
		small[player] = nil
		Net.send(player, "lotMe", false)
		Net.send(player, "lot", false)
	end
	local people = Bots.make(Auction.rng, bidders, { player.DisplayName })
	table.insert(people, 1, person(player))
	show = open("practice", #lots, people, function(n)
		local q = lots[n]
		clear()
		show.key = Models.give(player, q.item)
		return { item = q.item, bots = q.bots, seller = q.mine and player.UserId or nil, line = not q.mine and Lines.say(Auction.rng, "house") or nil }
	end, function()
		close()
		over(player)
	end)
	show.only, show.here[player.UserId], show.stamped = player, player, stamped
	small[player] = show
	function show.stop()
		if small[player] ~= show then return end
		show.run:gone(player.UserId) -- if his thing is on the table it comes back now
		for n, q in lots do if q.mine and n > show.run.n then home(player, q.item) end end
		close()
	end
	return show.stop
end

---------------------------------------------------------------- what the player wants
local function may(fn) -- only for somebody who has learned everything and whose game can be saved
	return function(player, data)
		if not Profiles.get(player) then return false, "loading" end
		if player:GetAttribute("Learning") then return false, "Finish your first day first!" end
		if not Profiles.safe(player) then return false, "Your saved game is not here right now. Please join again later." end
		return fn(player, data)
	end
end
local NO_TRADE, NOT_YET = "Roblox does not let you trade here. But your calls count!", "One moment, please! Try again."
local function trades(player, no) -- Roblox decides who may trade with others. No answer yet: not now
	local yes = Offers.trades(player)
	return yes == true, yes == nil and NOT_YET or no
end
local function playing(fn) -- in the show where he is
	return function(player, data)
		local show = small[player] or big
		if not Profiles.get(player) then return false, "loading" end
		if not show then return false, "late" end
		local ok, answer = fn(show.run, player, data)
		tell(show)
		return ok, answer
	end
end

function Auction.passes(player, text) -- the sentences are our own, but Roblox wants every ready-made one that a player shows to others to go through its filter
	return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync() == text
end

function Auction.start(now)
	clock = now or 0
	Clock.busy = Auction.busy
	Bus.on("phase", phases)
	Bus.on("leaving", function(player)
		forget(player)
		crowd[player] = nil
		if small[player] then small[player].stop() end
		if not big then return end
		if big.here[player.UserId] == player then
			local r = big.run.lot and big.run.lot.result
			if r and r.ran == "bidder" and r.seller == player.UserId then unseen(player, r.item) end -- the server closes: the highest bidder went a moment before him, and nobody can tell him any more
			big.run:gone(player.UserId) -- what lies on the stage comes home, only an open sale stays
			big.here[player.UserId] = nil
		end
		big.told[player], big.mine[player] = nil, nil
	end)
	Bus.hello("me.send", function(player) local item = waiting(player) return item and item.uid end)
	Bus.hello("lot", function(player)
		local show = small[player] or not player:GetAttribute("Learning") and Auction.busy() and big
		return show and show.view or nil
	end)
	Bus.hello("lotMe", function(player)
		local show = small[player] or big
		return show and show.here[player.UserId] == player and part(show, player) or nil
	end)

	Net.handle("send", { uid = "word?" }, may(function(player, data)
		if Clock.phase ~= "Shop" and Clock.phase ~= "Bell" then return false, "Too late for tonight!" end
		local free, why = trades(player, "Roblox does not let you trade here.")
		if data.uid and not free then return false, why end
		if Profiles.get(player).auction then return false, "Your last sale is not finished yet!" end
		local old, new = waiting(player), data.uid and Stock.get(player, data.uid) or nil
		if data.uid and not new then return false, "gone" end
		if new == old then return true end
		if new then
			if new.ran == game.JobId then return false, Lines.seen end
			local ok, why = Stock.move(player, new.uid, "auction")
			if not ok then return false, why end
		end
		if old then Stock.move(player, old.uid, "back") end
		if not new then forget(player) return true end
		if not old then table.insert(sent, player) end
		luck[player.UserId] = luck[player.UserId] or Auction.rng:NextNumber()
		Profiles.tell(player, { send = new.uid })
		board()
		return true
	end))
	Net.handle("stand", {}, may(function(player)
		local run, n = big and big.run, Shops.plot(player)
		if not n then return false, "loading" end
		if Clock.phase == "Shop" then return false, "Wait for the bell!" end
		if Clock.phase ~= "Bell" and not (run and (run.stage == "wait" or run.stage ~= "over" and run.n < run.of)) then return false, "Too late for tonight!" end
		Desk.close(player)
		if run and run.stage == "wait" and not big.host then big.host = Offers.begin({ [player] = true }) and player.UserId or nil end -- nobody was here in time. The first one who comes and has a show hosts
		seat(player)
		if run then
			join(player)
			tell(big)
			if run.lot and not run:mine(player.UserId) then toast(player, "You are in! The next item comes in a moment.", "good") end -- he sees nothing of this one, only the stage
		else crowd[player] = true end
		return true
	end))
	Net.handle("leave", {}, function(player)
		if not Profiles.get(player) then return false, "loading" end
		if small[player] then return false, "Finish your first day first!" end
		crowd[player] = nil
		if big then
			big.run:leave(player.UserId)
			tell(big)
		end
		Shops.go(player, "shop")
		return true
	end)
	Net.handle("call", { fake = "bool" }, playing(function(run, player, data) return run:call(player.UserId, data.fake) end))
	Net.handle("lotTest", { tool = "word" }, playing(function(run, player, data) return run:test(player.UserId, data.tool) end))
	Net.handle("line", { n = "int" }, playing(function(run, player, data)
		local lot, id = run.lot, player.UserId
		if not run.practice and run.stage == "inspect" and lot.seller == id and lot.lines[data.n] and not lot.line then -- in the small one nobody else reads it
			if lot.asked then return false, "late" end
			lot.asked = true
			local ok, good = pcall(Auction.passes, player, lot.lines[data.n])
			lot.asked = nil
			if not ok or not good then return false, "Try another one!" end
			if run.lot ~= lot then return false, "late" end -- the answer of Roblox took too long
		end
		return run:line(id, data.n)
	end))
	Net.handle("skip", { n = "int?", stage = "word?", lead = "bool?" }, playing(function(run, player, data) return run:skip(player.UserId, data.n, data.stage, data.lead) end))
	Net.handle("throw", { what = "word" }, function(player, data) -- roses, confetti and tomatoes, when the stamp has come down
		local run, id = big and big.run, player.UserId
		local r = run and run.stage == "reveal" and run.lot.result
		if not r or r.ran or big.fall or big.here[id] ~= player or not run:mine(id) then return false, "late" end
		if not table.find(Config.SHOW.throws, data.what) then return false, "unknown" end
		if data.what == "tomato" and not r.busted then return false, "Tomatoes are only for busted fakes!" end
		if (big.thrown[id] or 0) >= Config.SHOW.most then return false, "That is enough for this one!" end
		if not Offers.throw(player) then return false, "You have no throws left!" end
		big.thrown[id] = (big.thrown[id] or 0) + 1
		Net.all("throw", { by = id, what = data.what, n = run.n })
		return true
	end)
	Net.handle("bid", { price = "int" }, playing(function(run, player, data)
		if not Profiles.safe(player) then return false, "Your saved game is not here right now. Please join again later." end
		local free, why = trades(player, NO_TRADE)
		if not free and not small[player] then return false, why end
		local old = Stock.held(player, BIDS)
		if not Stock.hold(player, BIDS, data.price) then return false, Stock.why(player, data.price) end
		local ok, answer = run:bid(player.UserId, data.price)
		if not ok then Stock.hold(player, BIDS, old) end
		return ok, answer
	end))
end

return Auction
