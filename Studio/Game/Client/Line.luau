--[[
	REAL OR FAKE - who comes first. Whatever appears on the screen by itself asks here: never two things in the same moment, the important one first, and nothing covers the stamp.
	What answers a press of the player (a window he opens, "Not enough coins!") never asks. It comes at once.

	Line.turn(kind, { still = fn, life = seconds }) -> bool     waits until it is its turn. true: show it now. false: too late, throw it away (life is over, or still() says that it is not true any more)
	Line.free(kind) -> bool         may something of this kind come right now? For whoever does not wait in the line but looks again and again (Hints)
	Line.stays(kind) -> bool        it is on the screen already: may it stay? false: something more important wants to come, take it away
	Line.took(kind, seconds)        it is on the screen for so long. Everything less important waits. 0 = it has gone
	Line.hold(seconds)              nothing at all comes for so long: a stamp is about to fall, and no message may tell what it will show. 0 = go on
	Line.quiet() -> bool            is it such a moment?
	Line.start()

	THE ORDER   now       a hint that is now or never (the bell, your call, your bid): waits only for the stamp
	            rank      a new Eye Rank and the other big moments: at the auction after the last thing, and never over a window
	            window    windows that open by themselves (Open, Back, Results): only when no other screen is open. They stay until the player closes them
	            hint      all other hints
	            news      messages of the server, one after the other. They also come while he looks into a window that he has opened himself
	            late      news that wait until all others have gone ("New in your Guidebook")
	            card      the card of an offer for Robux
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local LOT = require(Game:WaitForChild("Config")).LOT
local State, Screens, Hud = require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Hud)
local Line = {}
local ORDER = { now = 1, rank = 2, window = 3, hint = 4, news = 5, late = 6, card = 7 }
local OWN = { Open = true, Back = true, Results = true } -- the windows that open by themselves. He has not asked for them, so nothing lies on top of them
local GAP = 1.2 -- seconds between two things
local LIFE = 600 -- seconds: nobody waits longer than this
local held = 0 -- until then nothing comes
local truth = {} -- the last thing on the stage whose truth we know: its key, and since when
local waits, count = {}, 0 -- { kind, n = who came first }
local stands = {} -- [kind] = until then it is on the screen
local last = -math.huge -- when the last thing came, or such a window was closed
local stop

---------------------------------------------------------------- the stamp has the stage for itself
local function keyOf(lot) return (lot.run or "") .. (lot.n or 0) end
function Line.hold(seconds) held = os.clock() + seconds end
function Line.quiet()
	if os.clock() < held then return true end
	local lot = State.lot
	if not State.lotMe or not lot or lot.stage ~= "reveal" then return false end
	return truth.key ~= keyOf(lot) or os.clock() < truth.at + LOT.FALL + LOT.REST -- the news comes together with the truth, when the stamp only begins to fall
end

---------------------------------------------------------------- is there room for it?
local function playing() return State.lotMe ~= nil and State.lot ~= nil and State.lot.stage ~= "over" end -- he stands at the auction, and there is more to come
local function place(kind)
	if kind == "now" then return true end
	if kind == "news" or kind == "late" then return not OWN[Screens.now] end
	if kind == "hint" then return Screens.now == nil or Screens.busy() end -- busy: a talk or the auction, there most of them belong. Never over a window
	if kind == "rank" then return not playing() and (Screens.now == nil or Screens.busy()) end
	return Screens.now == nil and not playing() and not Hud.waits() -- window, card. Hud.waits: he has his place at the auction, and his first item would tear the window away
end
local function ahead(kind, me) -- something more important is there, or it could come right now
	for k, till in stands do if ORDER[k] < ORDER[kind] and os.clock() < till then return true end end
	for _, q in waits do
		if q ~= me and (ORDER[q.kind] < ORDER[kind] or me and q.kind == kind and q.n < me.n) and place(q.kind) then return true end
	end
	return false
end
local function clear(kind) -- nothing stands in the way, and there was a little rest. Messages lie at the top, so they may be there together with others of their kind and with a big moment
	for k, till in stands do
		if not (k == "news" and (kind == "news" or kind == "rank")) and os.clock() < till + (k == "news" and 0 or GAP) then return false end
	end
	return os.clock() >= last + GAP
end
local function may(kind, me)
	if Line.quiet() or not place(kind) or ahead(kind, me) then return false end
	return kind == "now" or clear(kind)
end

---------------------------------------------------------------- for everybody
function Line.free(kind) return may(kind) end
function Line.stays(kind) return not Line.quiet() and place(kind) and not ahead(kind) end
function Line.took(kind, seconds)
	local now = os.clock()
	stands[kind] = seconds > 0 and math.max(stands[kind] or 0, now + seconds) or math.min(stands[kind] or 0, now) -- a short message does not end the time of the long one above it
end
function Line.turn(kind, o)
	local still, till = o and o.still, os.clock() + (o and o.life or LIFE)
	count += 1
	local me = { kind = kind, n = count }
	table.insert(waits, me)
	local fine, yes = pcall(function()
		while not still or still() do
			if may(kind, me) then return true end
			if os.clock() >= till then return false end
			task.wait(0.1)
		end
		return false
	end)
	table.remove(waits, table.find(waits, me))
	if not fine then error(yes, 0) end
	if yes then last = math.max(last, os.clock()) end
	return yes
end
function Line.start()
	if stop then return end
	stop = State.on("lot", function(lot)
		if lot and (lot.truth or lot.ran) and truth.key ~= keyOf(lot) then truth = { key = keyOf(lot), at = os.clock() } end
	end)
	local was
	Screens.on(function(name)
		if OWN[was] and name ~= was then last = os.clock() end
		was = name
	end)
end

return Line
