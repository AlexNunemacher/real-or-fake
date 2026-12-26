--[[
	REAL OR FAKE - the voice and the hand of the game: one cream plate with one short sentence, one hand that points at a button, one big arrow in the market.
	The lesson (Tutorial) and the hints (Hints) say what they want, again and again, and only this file shows it. When both want something the lesson goes first.

	Coach.say("lesson" or "hint", { ... }) -> bool      is it on the screen now, the plate or the hand? Nothing jumps when nothing has changed
	    key = "count"             a new key: the clock of the hand begins anew
	    text = "Tap COUNT!"       nothing = only the hand
	    tab = "1 / 3" or "TIP"    the small plate at its upper edge
	    ui = gui, side, ring      where the hand points to, see Arrow.ui. ui can be a function
	    side = "over"             the hand slides over the thing that floats there, no ui: turn it!
	    world = marker, up        the big arrow, see Arrow.world. Only while he walks around
	    think = true              he shall find it himself: the hand waits until he has read it and had time to think. Otherwise it comes soon
	    wait = 5                  or: it comes after so many seconds
	    tap = fn                  he taps on the plate
	Coach.clear("hint")           nothing more to say
	Coach.time(text) -> seconds   so long he needs to read this and to think
	Coach.tap()                   what a finger on the plate does
	Coach.start()
	Coach.parts                   plate, words, tab: for tests

	THE CLOCK of the hand begins when he can see what it is about: at the counter and at the auction the thing has to be there first.
	THE PLACE of the plate is between the two sides of the big screens, and the thing makes room for it (Bench:room). While he walks around it stands where the goal is, and the goal is away meanwhile.
	In a window, and as long as the purple way to the auction lies there (CounterScreen), there is no plate, only the hand.
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local COACH = require(Game:WaitForChild("Config")).COACH
local Folder = script.Parent
local Ui, State, Screens, Bench, Arrow = require(Folder.Ui), require(Folder.State), require(Folder.Screens), require(Folder.Bench), require(Folder.Arrow)
local Hud, Counter, Auction = require(Folder.Hud), require(Folder.CounterScreen), require(Folder.AuctionScreen)
local Coach = { parts = {} }
local parts = Coach.parts
local BLIND = 6 -- seconds: whatever keeps the thing away, after this time the hand comes anyway
local WIDE, HIGH, EDGE = 498, 78, 12 -- units: the plate between the two sides, and how far it is from the lower edge
local STREET = { 520, 74, 14 } -- the same while he walks around
local GLASS, REST = 58, 14 -- the words begin behind the magnifying glass and end before the edge
local HAND, REACH = 78, 99 -- how big the hand is, and how far it reaches from its button (Arrow)
local TABS = { lesson = { 58, 26, 17 }, hint = { 64, 30, 21 } } -- width, height, letters
local OVER = 12 -- so much of the tab lies on the plate, the rest stands out
local says = {} -- [who] = { o = what he wants, born = since when, since = when he could see it, wait = seconds until the hand comes }
local bench -- the one that makes room for the plate now
local calls = true -- the plate with the secret calls is there
local stands -- the sentence that stands there now
local root, plate, glass, words, tab, tabword, tap, thing

---------------------------------------------------------------- what he can see
local function big() -- the big screen that is open: counter or auction
	local screen = Screens.now == "Counter" and Counter or Screens.now == "Auction" and Auction or nil
	return screen and screen.bench and screen or nil
end
local function seen() local screen = big(); return not screen or screen.bench.look ~= nil end
function Coach.time(text)
	local _, n = string.gsub(text or "", "%S+", "")
	return COACH.think + COACH.word * n
end

---------------------------------------------------------------- the plate
local function build()
	root = Ui.layer("Coach", 45, "device")
	plate = Ui.plate(root, { name = "Hint", color = "cream", studs = 0.2, round = 18, ink = 4, pin = { 0.5, 1 }, hide = true })
	glass = Ui.icon(plate, "glass", { at = UDim2.new(0, -8, 0.5, 0), pin = { 0, 0.5 }, box = { 66, 66 }, z = 3 })
	words = Ui.text(plate, { name = "Words", size = 25, color = "ink", ink = false, wrap = true, fit = true, line = 0.92, z = 3 })
	tab = Ui.plate(plate, { name = "Tab", color = "teal", round = 9, ink = 3, studs = 0.4, stud = 14, z = 4 })
	tabword = Ui.text(tab, { z = 5 })
	tap = Ui.make("TextButton", plate, { Name = "Tap", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoButtonColor = false, Selectable = false, ZIndex = 6 })
	thing = Ui.box(root, { name = "Thing" }) -- the place where the thing floats
	parts.plate, parts.words, parts.tab = plate, words, tab
	tap.Activated:Connect(Coach.tap)
end
function Coach.tap()
	local me = says.lesson or says.hint
	if me and me.o.tap then Ui.sound("close"); me.o.tap() end
end
local function place(all) -- where the plate stands: x of its middle, width, height, how far from the lower edge. nil = here is no room for it
	if not Screens.now then return { x = all.X / 2, w = STREET[1], h = STREET[2], under = STREET[3] } end
	local screen = big()
	if not screen or screen == Counter and Counter.parts.auction.gui.Visible then return nil end
	local small = Ui.small -- the two big screens are drawn smaller than this plate
	local free = all.X - (Bench.LEFT + Bench.RIGHT) * small
	local bids = screen == Auction and State.lot ~= nil and State.lot.stage == "bid" -- there lies the highest bid
	return { x = Bench.LEFT * small + free / 2, w = math.min(free - 30, WIDE), h = HIGH, under = bids and 94 * small + 10 or EDGE, bench = screen.bench, calls = screen == Auction and not bids }
end
local function fit(spot, all, x, side) -- where the hand lies over an end of the plate the words make room for it. From the start, so they do not jump when it comes
	local from, to = GLASS, spot.w - REST
	if x and (side == "left" or side == "right") and x.AbsoluteSize.X > 0 then
		local at, size = (x.AbsolutePosition - root.AbsolutePosition) / Ui.scale, x.AbsoluteSize / Ui.scale
		local left, low = spot.x - spot.w / 2, all.Y - spot.under
		if math.abs(at.Y + size.Y / 2 - low + spot.h / 2) < (HAND + spot.h) / 2 then
			if side == "left" then to = math.min(to, at.X - REACH - left - 6) else from = math.max(from, at.X + size.X + REACH - left + 6) end
		end
	end
	glass.Visible = from == GLASS
	words.Position, words.Size = UDim2.fromOffset(from, 6), UDim2.new(0, math.max(to - from, 120), 1, -12)
end

---------------------------------------------------------------- show it
local function paint() -- -> who is on the screen now, nil = nobody
	if not root then return nil end
	local who = says.lesson and "lesson" or says.hint and "hint" or nil
	local me = who and says[who]
	local o = me and me.o or {}
	local all = root.AbsoluteSize / Ui.scale -- beside a camera hole it is a little less than Ui.size
	if all.X < 10 then all = Ui.size end
	local x, side = o.ui, o.side
	if type(x) == "function" then x = x() end
	if side == "over" then
		local screen, small = big(), Ui.small
		local b = screen and screen.bench
		x = b and b.top and thing or nil
		if x then x.Position, x.Size = UDim2.fromOffset((Bench.LEFT + 8) * small, b.top * small), UDim2.new(1, -(Bench.LEFT + Bench.RIGHT + 14) * small, 1, -(b.top + b.low) * small) end
	end
	-- the sentence
	local spot = o.text and place(all) or nil
	plate.Visible = spot ~= nil
	if spot then
		local q = TABS[who]
		plate.Position, plate.Size = UDim2.new(0, spot.x, 1, -spot.under), UDim2.fromOffset(spot.w, spot.h)
		tab.Position, tab.Size, tab.Visible = UDim2.fromOffset(60, OVER - q[2]), UDim2.fromOffset(q[1], q[2]), o.tab ~= nil
		tabword.Text, tabword.TextSize = o.tab or "", q[3]
		tap.Visible = o.tap ~= nil
		fit(spot, all, o.ring or x, side)
		if stands ~= o.text then words.Text = o.text; Ui.pop(plate, 1.07) end
	end
	stands = spot and o.text
	-- everybody makes room for it
	local b = spot and spot.bench
	if bench and bench ~= b then bench:room("coach", nil) end
	bench = b
	if b then b:room("coach", (spot.under + spot.h + TABS[who][2] - OVER + 2) / Ui.small) end
	local free = not (spot and spot.calls)
	if calls ~= free then calls = free; Auction.low(free) end
	Hud.hush(spot ~= nil and not b)
	-- the hand and the arrow
	if me and not me.since and (seen() or os.clock() - me.born > BLIND) then me.since = os.clock() end
	local points = me ~= nil and me.since ~= nil and os.clock() - me.since >= me.wait and x or nil
	Arrow.ui(points, side, o.ring)
	Arrow.world(not Screens.now and o.world or nil, o.up)
	return (spot or points and Ui.seen(points)) and who or nil
end

function Coach.say(who, o)
	local me = says[who]
	if not me or me.o.key ~= o.key then me = { born = os.clock() }; says[who] = me end
	me.o, me.wait = o, o.wait or o.think and Coach.time(o.text) or COACH.act
	return paint() == who
end
function Coach.clear(who)
	if not says[who] then return end
	says[who] = nil
	paint()
end
function Coach.start()
	build()
	Screens.on(paint)
	Ui.resized(paint)
end

return Coach
