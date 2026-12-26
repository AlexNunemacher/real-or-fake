--[[
	REAL OR FAKE - what costs Robux: looks and show. Never coins, things, answers, luck or anything that helps to win. Why: Monetization Plan.md. The list: Config.OFFERS.
	An offer with asset = 0 is not for sale yet: everybody sees it, nobody can buy it.

	Offers.start()   Offers.step(now)
	Offers.has(player, "gold") -> bool            does he have it now? A pass can be a free trial or be paid back, so nobody else may save this answer
	Offers.look(player, "stamp") -> id or nil     what he wears: "stamp" -> "kit" (a star) or "gold", "fx" -> the effect when his item is revealed
	Offers.throw(player) -> bool                  takes one of his throws (Auction)
	Offers.throws(player, 3)                      a present: so many throws more. Whoever gives them says so himself (Daily)
	Offers.first(player) -> bool                  he hosts the next auction
	Offers.begin(here) -> { player, music, lights } or nil      an auction begins, here = { [player] = true } stands at the stage: who is the host? His show is used up now
	Offers.trades(player) -> true, false or nil   false: Roblox does not let him trade paid things. He looks and calls, but he does not bid and sends nothing in. nil: Roblox has not answered yet, so not now
	Wish     offer { act, id, music, lights }
	         open: he looks at the offers    seen: he has seen the card    wear: puts it on or takes it off (id)
	         buy: may he buy it now? (id) Then the device opens the window of Roblox. "host" also keeps his turn for a while, with the music and the lights he wants
	         stop: he has closed that window without buying      host: he has a show already, now he takes his turn with it
	It writes Open and Gold (signs at his shop) into Live.Shops, Host (who is next) into Live.Boards, and Host, HostMusic, HostLights (who is on now) onto workspace.

	EXACTLY ONCE   Roblox tells us what was paid with Offers.receipt, again and again until we say "Processed": with every purchase, and when he joins. The gift and the number
	               of the receipt go into his saved game in one piece, and only when that is saved we say yes. So nothing is lost when a server dies, and nothing comes twice.
	A SHOW THAT WAS BROKEN OFF   While he hosts, his saved game says so (extra.on). When the server closes or dies in the middle of it, he gets the show back on his next visit
	TESTS          Offers.owns(player, asset), Offers.paid(player, asset), Offers.policy(player), Offers.find(id) and Offers.wait(seconds) ask Roblox and can be replaced
]]
local MarketplaceService, Players = game:GetService("MarketplaceService"), game:GetService("Players")
local PolicyService, RunService = game:GetService("PolicyService"), game:GetService("RunService")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Net = require(Game.Config), require(Game.Net)
local S = script.Parent
local Bus, Live, Profiles, Progress, Shops = require(S.Bus), require(S.Live), require(S.Profiles), require(S.Progress), require(S.Shops)
local Offers = { wait = task.wait }

local SHOW = Config.SHOW
local WEEK = 604800
local KEEP = 60 -- so many receipts a saved game remembers. Roblox asks about a new one within seconds, or when he joins again
local PATIENCE = 150 -- seconds: his saved game may still be on its way when the first receipt comes. Longer than Profiles asks for it (120), because Roblox does not ask us again on this visit
local TRIES, AGAIN = 6, 10 -- so often, and after so many seconds, we ask Roblox again when it does not answer
local COUNT = 60 -- seconds: the statistics count the same thing of the same player only once in this time. Roblox takes only so many events from one server

local list, products = {}, {} -- [id] = offer, [asset] = offer
for _, q in Config.OFFERS do
	list[q.id] = q
	if q.kind == "product" and q.asset ~= 0 then products[q.asset] = q end
end
local here = {} -- [player] = { owns = { [id] = true }: passes, trial = { [id] = true }: he only tries it out, try = { stamp = id, fx = id }: so he wears it on this visit, card = id: is shown to him on this visit, trades = true or false, asks, counted }
local line = {} -- who hosts next: { player, music, lights, till = only kept for him until then, he has not paid yet }
local clock = 0
local shut = false -- this server is closing

function Offers.owns(player, asset) return MarketplaceService:UserOwnsGamePassAsync(player.UserId, asset) end -- true during a free trial too
function Offers.paid(player, asset) return MarketplaceService:GetPassOwnershipAsync(player, asset).Owned end -- false during a free trial
function Offers.policy(player)
	local ok, info = pcall(function() return PolicyService:GetPolicyInfoForPlayerAsync(player) end)
	if ok then return info end
	if RunService:IsStudio() then return {} end -- a place that is only a file on a PC gets no answer
	error(info, 0)
end
function Offers.find(id) return Players:GetPlayerByUserId(id) end

---------------------------------------------------------------- what he has
local function extra(player) local data = Profiles.get(player) return data and data.extra end
function Offers.has(player, id)
	local q, me, mine = list[id], here[player], extra(player)
	if not q or not me or not mine then return false end
	if q.kind == "pass" then return me.owns[id] == true end
	return q.once == true and mine[id] == true
end
function Offers.look(player, what)
	local mine, me = extra(player), here[player]
	if not mine or not me then return nil end
	for _, id in { me.try[what] or "", mine.look[what] or "" } do if Offers.has(player, id) then return id end end -- what he tries out goes first
	return nil
end
function Offers.trades(player) return here[player] and here[player].trades end

local function free(player) -- the Gold Card: one show every week
	return Offers.has(player, "gold") and extra(player).week ~= Profiles.time() // WEEK
end
local function turn(player) for i, q in line do if q.player == player then return i, q end end return nil end
local function visible(mine, q) -- nobody sees everything on his first day
	return q.after == nil or q.after == "auction" and mine.nights > 0 or q.after == "sale" and mine.sales > 0
end

local function view(player)
	local mine, me = extra(player), here[player]
	if not mine or not me then return nil end
	local owns, show, hosts = {}, {}, mine.hosts + (free(player) and 1 or 0)
	for _, q in Config.OFFERS do
		local has = Offers.has(player, q.id)
		if has then owns[q.id] = true end
		if has or visible(mine, q) or q.id == "host" and hosts > 0 then table.insert(show, q.id) end -- he may have bought a show in the shop of Roblox
	end
	local n, place = turn(player)
	return { throws = mine.throws, nights = mine.nights, trades = if me.trades == false then false else nil, hosts = hosts, owns = owns, trial = me.trial, show = show, look = { stamp = Offers.look(player, "stamp"), fx = Offers.look(player, "fx") },
		turn = place and not place.till and n or nil, waits = (n or #line + 1) - 1, card = me.card and not Offers.has(player, me.card) and me.card or nil } -- he may have bought it a moment ago
end
local function tell(player) if here[player] then Profiles.tell(player, { extra = view(player) }) end end
local function count(player, id, what) -- for the statistics
	local me, key = here[player], id .. " " .. what
	if me.counted[key] and clock - me.counted[key] < COUNT then return end
	me.counted[key] = clock
	Bus.fire("offer", player, id, what)
end
local function toast(player, text, icon, kind) Net.send(player, "toast", { text = text, kind = kind or "good", icon = icon, long = true }) end
local function signs(player) -- everybody can see these at his shop
	local plot = Shops.plot(player)
	if plot then Live.set(Live.shop(plot), { Open = Offers.has(player, "kit"), Gold = Offers.has(player, "gold") }) end
end

---------------------------------------------------------------- what Roblox knows about him. All of this waits
local function ask(player, fn, ...) -- its answer, or nil when Roblox says nothing
	for i = 1, TRIES do
		if i > 1 then Offers.wait(AGAIN) end
		if not here[player] then return nil end
		local ok, answer = pcall(fn, player, ...)
		if ok then return answer end
	end
	return nil
end
local function puton(player, q, bought) -- he wants to see what he has bought. Without `bought` Roblox only says again what is his: then his own choice stays, also nothing (false)
	if not q.wear then return end
	local me, look = here[player], extra(player).look
	if me.trial[q.id] then me.try[q.wear] = q.id -- like somebody who has bought it, even when he wears something of this kind already. That one comes back when he leaves
	elseif me.try[q.wear] == q.id then me.try[q.wear], look[q.wear] = nil, q.id -- he has tried it, and now he keeps it
	elseif look[q.wear] == nil or bought and not Offers.look(player, q.wear) then look[q.wear] = q.id end
end
local function tries(player, q) -- has he bought this pass, or does he only try it out until he leaves? No answer: it stays as it was
	local ok, paid = pcall(Offers.paid, player, q.asset)
	local me = here[player]
	if me and ok then me.trial[q.id] = paid == false or nil end
end
local function passes(player) -- Roblox remembers its answers for a while, so we may ask often
	local new = false
	for _, q in Config.OFFERS do
		if q.kind == "pass" and q.asset ~= 0 then
			local yes = ask(player, Offers.owns, q.asset)
			local me = here[player]
			if not me then return end
			local had, trial = me.owns[q.id] or false, me.trial[q.id]
			if yes and (not had or trial) then tries(player, q) end
			if here[player] ~= me then return end
			if yes ~= nil and (had ~= yes or me.trial[q.id] ~= trial) then -- no answer: it stays as it was
				me.owns[q.id] = yes or nil
				if not yes then me.trial[q.id] = nil end
				new = true
				if yes then puton(player, q) end
			end
		end
	end
	if new then signs(player); tell(player) end
end
local function again(player) -- has something changed? One question at a time
	local me = here[player]
	if not me or me.asks then return end
	me.asks = true
	passes(player)
	me.asks = nil
end
local function allowed(player) -- may he trade with others? Until Roblox has said yes he may not
	while here[player] do
		local ok, info = pcall(Offers.policy, player)
		local me = here[player]
		if not me then return end
		if ok and type(info) == "table" then
			me.trades = info.IsPaidItemTradingAllowed ~= false
			if not me.trades then tell(player); Bus.fire("barred", player) end -- his screens leave out what he may not do
			return
		end
		Offers.wait(AGAIN)
	end
end
local function arrive(player) -- what is his, and is there a card for him?
	passes(player)
	local me, mine = here[player], extra(player)
	if not me or not mine then return end
	for _, q in Config.OFFERS do
		local from = SHOW.cards[q.id]
		if from and not me.card and q.asset ~= 0 and mine.visits >= from and visible(mine, q) and not mine.seen[q.id] and not Offers.has(player, q.id) then me.card = q.id end
	end
	if me.card then tell(player) end
end

---------------------------------------------------------------- the line of the hosts
local function told() -- everybody, because the next free place stands beside the price, and the board at the stand
	local first
	for _, q in line do if not q.till then first = first or q.player.DisplayName end end
	for player in here do tell(player) end
	Live.text("Host", first)
end
local function sort() -- who has paid goes before who is still paying
	local rest = {}
	for i = #line, 1, -1 do if line[i].till then table.insert(rest, 1, table.remove(line, i)) end end
	table.move(rest, 1, #rest, #line + 1, line)
end
local function away(player) -- he does not wait any more
	local n = turn(player)
	if n then table.remove(line, n) end
	return n ~= nil
end
local function picks(wish) -- the music and the lights he wants. Never take a word of a player as it comes
	local out = {}
	for _, what in { "music", "lights" } do
		out[what] = SHOW[what][1].id
		for _, q in SHOW[what] do if q.id == wish[what] then out[what] = q.id end end
	end
	return out
end
local function sign(show) -- who is on stage now
	workspace:SetAttribute("Host", show and show.player.DisplayName or nil)
	workspace:SetAttribute("HostMusic", show and show.music or nil)
	workspace:SetAttribute("HostLights", show and show.lights or nil)
end
function Offers.first(player)
	for _, q in line do if not q.till then return q.player == player end end
	return false
end
function Offers.begin(at)
	local show
	for _, q in table.clone(line) do
		local mine = extra(q.player)
		local gift = free(q.player)
		if not show and at[q.player] and not q.till then
			away(q.player)
			if gift or mine.hosts > 0 then -- he may have lost his Gold Card since he took his turn
				if gift then mine.week = Profiles.time() // WEEK else mine.hosts -= 1 end
				mine.on = gift and "week" or "hosts"
				show = q
			end
		end
	end
	sign(show) -- nobody: the one whose name stood there during the bell has not come
	told()
	if show then Bus.fire("offer", show.player, "host", "used") end
	return show
end

---------------------------------------------------------------- something was paid
local function give(player, mine, q)
	local twice = q.once and mine[q.id] -- our window does not sell it again, but the shop of Roblox may
	mine.throws += twice and q.again or q.throws or 0
	if q.once then
		mine[q.id] = true
		puton(player, q, true)
		signs(player)
	end
	if q.id == "host" then
		mine.hosts += 1
		local n, place = turn(player)
		if place then
			place.till = nil
			toast(player, n == 1 and "You host the next auction!" or "You are in line: " .. n .. " auctions to go!", q.icon)
			told()
		else toast(player, "You have a show! Go to THROW STUFF! and take your turn.", q.icon) end
	elseif twice then toast(player, "You have the " .. q.name .. " already, so you get " .. q.again .. " throws!", q.icon)
	else toast(player, q.throws and not q.once and q.throws .. " throws for you! Use them when the stamp has come down." or "Yours! " .. q.name .. "!", q.icon) end
	tell(player)
	Bus.fire("offer", player, q.id, "bought")
end
function Offers.receipt(info) -- waits. true = he has it, and that is saved
	local q, player = products[info.ProductId], Offers.find(info.PlayerId)
	if not q or not player then return false end
	for _ = 1, PATIENCE do
		if Profiles.safe(player) or player.Parent == nil then break end
		Offers.wait(1)
	end
	local mine = extra(player)
	if not mine or not here[player] or not Profiles.safe(player) then return false end -- a game that is not saved must not take the gift, he would lose it
	if not mine.paid[info.PurchaseId] then
		local n, oldest = 0, nil
		for id, at in mine.paid do
			n += 1
			if not oldest or at < mine.paid[oldest] then oldest = id end
		end
		if n >= KEEP then mine.paid[oldest] = nil end
		mine.paid[info.PurchaseId] = Profiles.time()
		give(player, mine, q)
	end
	return Profiles.save(player)
end
function Offers.bought(player, q) -- Roblox says: he has bought this pass, or a free trial of it begins. Waits
	passes(player)
	if not Offers.has(player, q.id) then return end
	puton(player, q, true)
	local trial = here[player].trial[q.id]
	toast(player, trial and "The " .. q.name .. " is yours until you leave. Try it!" or "Yours! " .. q.name .. "!", q.icon)
	tell(player)
	Bus.fire("offer", player, q.id, trial and "trial" or "bought")
end
function Offers.gift(player, id) -- the same as if he had bought it. Only for the door for testing: a pass he keeps until he leaves
	local q, me, mine = list[id], here[player], extra(player)
	if not q or not me or not mine then return false end
	if q.kind == "pass" then
		me.owns[id] = true
		puton(player, q, true)
		signs(player)
		tell(player)
	else give(player, mine, q) end
	return true
end
function Offers.throw(player)
	local mine = extra(player)
	if not mine or mine.throws < 1 then return false end
	mine.throws -= 1
	tell(player)
	return true
end
function Offers.throws(player, n)
	local mine = extra(player)
	if not mine then return end
	mine.throws += n
	tell(player)
end

---------------------------------------------------------------- what the player wants
local acts = {}
function acts.open(player) -- the window with the offers is open: does Roblox know something new about him?
	count(player, "list", "open")
	task.spawn(again, player)
	return true
end
function acts.seen(player, mine, me)
	if not me.card then return true end
	Bus.fire("offer", player, me.card, "card")
	mine.seen[me.card] = true
	me.card = nil
	tell(player)
	return true
end
function acts.wear(player, mine, me, wish)
	local q = list[wish.id]
	if not q or not q.wear then return false, "unknown" end
	if not Offers.has(player, q.id) then return false, "You do not have this yet!" end
	local on = Offers.look(player, q.wear) ~= q.id
	if me.trial[q.id] then me.try[q.wear] = on and q.id or nil
	else
		mine.look[q.wear] = on and q.id -- false: he wants to wear nothing
		me.try[q.wear] = nil
		for id in on and {} or me.trial do if list[id].wear == q.wear then me.try[q.wear] = id end end -- he takes his own off: then he sees again what he tries out
	end
	tell(player)
	return true
end
function acts.buy(player, mine, me, wish)
	local q = list[wish.id]
	if not q or not (visible(mine, q) or Offers.has(player, q.id)) then return false, "unknown" end
	if q.asset == 0 then return false, "This comes soon!" end
	if not Profiles.safe(player) then return false, "Your saved game is not here right now. Please join again later." end
	if Offers.has(player, q.id) and not me.trial[q.id] then return false, "You have it already!" end
	if q.id == "host" then
		local n = 0
		for _ in Profiles.all() do n += 1 end
		if mine.hosts > 0 or free(player) then return false, "You have a show already!" end
		if n < SHOW.least then return false, "A show needs " .. SHOW.least .. " players here. Try again later!" end
		local new, _, place = picks(wish), turn(player)
		if not place then -- otherwise he has asked before and keeps his turn, but not for longer
			place = { player = player, till = clock + SHOW.hold }
			table.insert(line, place)
		end
		place.music, place.lights = new.music, new.lights
		told()
	end
	count(player, q.id, "asked")
	return true, q.id == "host" and (turn(player)) or nil
end
function acts.stop(player)
	local _, place = turn(player)
	if place and place.till then away(player); told() end
	return true
end
function acts.host(player, mine, _, wish)
	local _, place = turn(player)
	local new = picks(wish)
	if place and not place.till then -- he waits already and only wants other music
		place.music, place.lights = new.music, new.lights
		return true, (turn(player))
	end
	if mine.hosts < 1 and not free(player) then return false, "You have no show yet!" end
	away(player)
	new.player = player
	table.insert(line, new)
	told()
	return true, (turn(player))
end

---------------------------------------------------------------- begin
function Offers.start(now)
	clock = now or 0
	Progress.trades = Offers.trades
	Bus.on("ready", function(player, data)
		local mine = data.extra
		if not data.left or Profiles.time() - data.left > SHOW.visit then mine.visits += 1 end
		here[player] = { owns = {}, trial = {}, try = {}, counted = {} }
		if mine.on then -- the server he hosted on has closed in the middle of his show
			if mine.on == "week" then mine.week = nil else mine.hosts += 1 end
			mine.on = nil
			table.insert(data.news, { text = "Your last show was broken off. You have it back!", kind = "good", icon = "mic" })
		end
		signs(player)
		task.spawn(allowed, player)
		task.spawn(arrive, player)
	end)
	Bus.on("closing", function() shut = true end)
	Bus.on("leaving", function(player, data)
		if not shut then data.extra.on = nil end -- he goes home himself in the middle of his show
		local plot = Shops.plot(player)
		if plot then Live.set(Live.shop(plot), { Open = false, Gold = false }) end
		here[player] = nil
		if away(player) then told() end
	end)
	Bus.on("night", function(player) -- he was at an auction until the end
		local mine = extra(player)
		if not mine then return end
		mine.nights += 1
		if mine.nights == 1 then
			mine.throws += SHOW.gift
			toast(player, SHOW.gift .. " free throws for you! Throw them when the stamp has come down.", "gift")
		end
		tell(player)
	end)
	Bus.on("sold", function(player, _, _, by)
		local mine = by == "auction" and not player:GetAttribute("Learning") and extra(player) -- the small auction of the lesson does not count
		if not mine then return end
		mine.sales += 1
		if mine.sales == 1 then tell(player) end
	end)
	Bus.on("phase", function(phase)
		if phase == "Shop" then sign(nil)
		elseif phase == "Bell" then
			sort()
			told()
			local first = line[1]
			if first and not first.till then
				sign(first)
				toast(first.player, "You host tonight! Go to the stage before the bell stops!", "mic")
			end
		elseif phase == "Results" then -- the show went on until the end
			for player in here do
				local mine = extra(player)
				if mine then mine.on = nil end
			end
		end
		for player in here do task.spawn(again, player) end
	end)
	Bus.hello("me.extra", view)

	Net.handle("offer", { act = "word", id = "word?", music = "word?", lights = "word?" }, function(player, wish)
		local mine, me = extra(player), here[player]
		if not mine or not me then return false, "loading" end
		if not acts[wish.act] then return false, "unknown" end
		return acts[wish.act](player, mine, me, wish)
	end)

	if not RunService:IsRunning() then return end -- in a test nobody buys anything
	MarketplaceService:BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, function(info)
		local ok, good = xpcall(Offers.receipt, function(e) return debug.traceback(tostring(e), 2) end, info)
		if not ok then warn("Offers.receipt: " .. tostring(good)) end
		return ok and good and Enum.ReceiptDecision.Processed or Enum.ReceiptDecision.NotProcessedYet
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, asset, bought)
		if not bought or not here[player] then return end
		for _, q in Config.OFFERS do if q.kind == "pass" and q.asset == asset and asset ~= 0 then Offers.bought(player, q) end end
	end)
end
function Offers.step(now)
	clock = now
	for i = #line, 1, -1 do
		local q = line[i]
		if q.till and now >= q.till then -- he has not paid in time
			table.remove(line, i)
			told()
		end
	end
end

return Offers
