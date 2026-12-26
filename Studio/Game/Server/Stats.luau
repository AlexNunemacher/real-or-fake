--[[
	REAL OR FAKE - tells the creator page of Roblox what happens in the game (Creator Hub, Analytics: Economy, Funnels, Custom events), so you can see there
	where the coins come from and where they go, how far new players get, and how well people spot fakes. It changes nothing in the game.
	Roblox counts only in the published game, never in Studio. New numbers appear there after about a day.

	Stats.start()
	    Economy     every coin that comes or goes, with its reason (customer, stall, shopper, auction, tool, upgrade ...)
	    Funnel      the first visit, one step after the other, see FUNNEL. Where do new players go away? Roblox counts a step only the first time, and every step before it as done.
	                So who skips the lesson stands in it as if he had learned: how many that are says Skip
	    Skip        somebody has skipped the lesson. Field: the step he was in (robot, buy, auction)
	    Loaded      his device is ready. The number = seconds since he has joined
	    Gone        he went away before that. The number = seconds he has waited
	    Talk        how a talk ended. Fields: bought, sent, left ... / real, Lazy, Good ... / Common, Rare ...
	    Call        1 = right, 0 = wrong, so the average is the share of right calls. Fields: lot, special or daily / real, Lazy ... / level
	    NeverWrong  somebody has called very often on this visit and was (nearly) never wrong: are there cheats? The number = his calls. Once per visit, see Config.NEVER_WRONG
	    Fooled      so many people believed your fake.        Rank      a new Eye Rank
	    Night       somebody was at an auction. The number = how many real players were there
	    Offer       what costs Robux. Fields: gold, kit, host ... / card (he saw the card), open (he looked at the list), asked (the window of Roblox opened), bought, used
	    Left        somebody goes home. The number = his minutes. Fields: fooled or fine (has he lost coins with a fake in the last 5 minutes?) / the last step of the funnel that he has reached
	    Back        somebody has come back. The number = hours he was away. Field: his shelf as he had left it (empty, some, full)
	    Card        a guess at the Fake of the Day. The number = so many marks are on his card now
	    Hint        he does not need this hint any more. Field: its id (Config.HINTS)
	Stats.step1(player, name)      a step of the funnel is reached (Tutorial)        Stats.skip(player, step)        Stats.hint(player, id)
	Stats.joined(player)   Stats.gone(player)      he is on this server now, his saved game is still on its way. In the game this happens by itself, a test does it
	Roblox takes 120 events a minute and 20 more for every player: 280 on a full server. Counted on 2026-12-26 (Stats_Test): eight quick players send about 100 in their
	busiest minute, eight full Galleries whose owners never rest 150.
]]
local AnalyticsService, Players, RunService = game:GetService("AnalyticsService"), game:GetService("Players"), game:GetService("RunService")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog = require(Game.Config), require(Game.Catalog)
local S = script.Parent
local Bus, Profiles, Stock = require(S.Bus), require(S.Profiles), require(S.Stock)
local Stats = {}
local FUNNEL = { "joined", "ready", "serve", "pointed", "robot", "shelf", "buy", "lot", "auction", "open", "guest1", "guest2", "night" } -- ready = his device is, serve = the first talk, pointed = the first mistake found,
-- robot, buy, auction = these steps of the lesson are done, shelf = his card stands there, lot = the first stamp of the small auction, open = he has closed the window at the end, night = he has seen a real auction to the end
local FIELD = { Enum.AnalyticsCustomFieldKeys.CustomField01.Name, Enum.AnalyticsCustomFieldKeys.CustomField02.Name, Enum.AnalyticsCustomFieldKeys.CustomField03.Name }

local SOFT = 300 -- seconds: who leaves so soon after buying a fake may have left because of it
local waits = {} -- [player] = when he has joined. Only until his device is ready
local last = {} -- [player] = number of the last step in the funnel
local came, fooled = {}, {} -- [player] = when his saved game was there, when he found out that he had bought a fake
local calls = {} -- [player] = { n = so often he has called on this visit, wrong = so often he was wrong, told = the event is sent }

function Stats.send(kind, player, ...) -- a test replaces it. Nothing here may ever stop the game
	if typeof(player) == "Instance" then pcall(AnalyticsService[kind], AnalyticsService, player, ...) end
end
local function event(player, name, value, ...)
	local fields = {}
	for i, v in { ... } do fields[FIELD[i]] = tostring(v) end
	Stats.send("LogCustomEvent", player, name, value, fields)
end
local function kind(item) return item.fake and item.fake.tier or item.odd and "Factory Error" or "real" end

---------------------------------------------------------------- the first visit
function Stats.step1(player, name)
	local n = table.find(FUNNEL, name)
	if n <= (last[player] or 0) then return end
	last[player] = n
	Bus.fire("step1", player, name)
	Stats.send("LogOnboardingFunnelStepEvent", player, n, name)
end
function Stats.skip(player, step) event(player, "Skip", 1, step) end
local function reached(data) -- on the visits before this one, as far as his saved game knows it
	local first = data.first
	return data.extra.nights > 0 and "night" or first.guests > 0 and "guest" .. first.guests or first.open and "open" or data.tut >= Config.LEARNED and "auction"
		or data.tut > 1 and (first.lot > 0 and "lot" or "buy") or data.tut == 1 and "robot" or "joined"
end

function Stats.joined(player)
	waits[player] = os.clock()
	Stats.step1(player, "joined")
end
function Stats.gone(player)
	if waits[player] then event(player, "Gone", math.floor(os.clock() - waits[player])) end
	waits[player] = nil
	if not came[player] then last[player] = nil end -- otherwise "leaving" still needs it
end

---------------------------------------------------------------- and all the others
function Stats.hint(player, id) event(player, "Hint", 1, id) end
local function shelf(data)
	local n = 0
	for _, item in data.items do if item.price then n += 1 end end
	return n == 0 and "empty" or n < Config.SHOP[data.shop].slots and "some" or "full"
end

function Stats.start()
	Bus.on("ready", function(player, data)
		came[player], calls[player] = os.clock(), { n = 0, wrong = 0 }
		last[player] = math.max(last[player] or 0, table.find(FUNNEL, reached(data)))
		if data.left then event(player, "Back", math.max(Profiles.time() - data.left, 0) // 3600, shelf(data)) end
	end)
	Bus.hello("stats", function(player) -- his device is ready. It gets nothing from here
		Stats.step1(player, "ready")
		if waits[player] then event(player, "Loaded", math.floor(os.clock() - waits[player])) end
		waits[player] = nil
	end)
	for _, name in { "serve", "pointed", "open", "night" } do Bus.on(name, function(player) Stats.step1(player, name) end) end
	Bus.on("guest", function(player, n) Stats.step1(player, "guest" .. n) end)

	Bus.on("coins", function(player, by, why)
		Stats.send("LogEconomyEvent", player, by > 0 and Enum.AnalyticsEconomyFlowType.Source or Enum.AnalyticsEconomyFlowType.Sink, "Coins", math.abs(by), Stock.all(player), why or "other")
	end)
	Bus.on("over", function(player, deal) event(player, "Talk", 1, deal.over.how, kind(deal.item), Catalog.items[deal.item.id].level) end)
	Bus.on("called", function(player, right, item, what) event(player, "Call", right and 1 or 0, what, kind(item), Catalog.items[item.id].level) end)
	Bus.on("fooled", function(player, item, count) event(player, "Fooled", count, kind(item), Catalog.items[item.id].level) end)
	Bus.on("rank", function(player, n) event(player, "Rank", n) end)
	Bus.on("night", function(player, players) event(player, "Night", players) end)
	Bus.on("offer", function(player, id, what) event(player, "Offer", 1, id, what) end)
	Bus.on("card", function(player, _, n) event(player, "Card", n) end)

	Bus.on("called", function(player, right)
		local q, limit = calls[player], Config.NEVER_WRONG
		if not q then return end
		q.n, q.wrong = q.n + 1, q.wrong + (right and 0 or 1)
		if q.told or q.n < limit.calls or q.wrong > limit.wrong then return end
		q.told = true
		event(player, "NeverWrong", q.n)
	end)
	Bus.on("bought", function(player, item, _, from) if from == "auction" and item.fake then fooled[player] = os.clock() end end)
	for _, name in { "returned", "laughed" } do Bus.on(name, function(player) fooled[player] = os.clock() end) end -- what he has bought from a customer was a fake
	Bus.on("leaving", function(player)
		local now = os.clock()
		if came[player] then event(player, "Left", math.floor((now - came[player]) / 60), fooled[player] and now - fooled[player] < SOFT and "fooled" or "fine", FUNNEL[last[player]]) end
		came[player], fooled[player], calls[player], last[player] = nil, nil, nil, nil
	end)

	if not RunService:IsRunning() then return end -- in a test nobody joins by himself
	Players.PlayerAdded:Connect(Stats.joined)
	Players.PlayerRemoving:Connect(Stats.gone)
	for _, player in Players:GetPlayers() do Stats.joined(player) end
end

return Stats
